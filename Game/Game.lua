local _, ns = ...

-- The game itself (the model): the murloc, the hunters, the potions, the score and the lives. It knows
-- nothing of World of Warcraft and nothing of how it looks. What happens it tells a listener; a view
-- reads the rest from its fields. Places and speeds are in cells, times in seconds.

---@type Addon
local Addon = ns
---@type AddonMaze
local Maze = Addon.Maze

-- The game moves in steps of this length whatever the frame rate, and after a hitch it catches up with
-- at most MAX_CATCH_UP.
local STEP, MAX_CATCH_UP = 1 / 60, 0.25

local LIVES, EXTRA_LIFE_AT = 3, 10000
local POTION, BIG_POTION, SLAY = 10, 50, 200
-- Closer than this, a hunter and the murloc have met.
local TOUCH = 0.7
-- In turns the hunters rest in their corners and hunt; after the last one they hunt on.
local PHASES = { 7, 20, 7, 20, 5, 20, 5 }

local SPEED = { player = 6, hunting = 5.4, leaving = 3, fleeing = 3.4, spirit = 11 }
local SPEED_PER_LEVEL, SPEED_LEVELS, TUNNEL = 0.04, 6, 0.6
local SHIELD, SHIELD_PER_LEVEL, SHIELD_LEAST = 8, 0.75, 3

local Game = { Maze = Maze } --[[@as AddonGame]]
Game.__index = Game
Addon.Game = Game

---@type table<string, AddonState>
local STATES = {
    ready = {
        ---@param game AddonGame
        enter = function(game)
            game:PlaceAll()
        end,
        ---@param game AddonGame
        ---@param _ number
        ---@param time number
        update = function(game, _, time)
            if time >= 2 then game.machine:Go("playing") end
        end,
    },
    playing = {
        ---@param game AddonGame
        ---@param dt number
        update = function(game, dt)
            game:Play(dt)
        end,
    },
    dying = {
        ---@param game AddonGame
        enter = function(game)
            game.lives = game.lives - 1
            game:Tell("death")
        end,
        ---@param game AddonGame
        ---@param _ number
        ---@param time number
        update = function(game, _, time)
            if time >= 1.5 then game.machine:Go(game.lives > 0 and "ready" or "over") end
        end,
    },
    cleared = {
        ---@param game AddonGame
        enter = function(game)
            game:Tell("cleared")
        end,
        ---@param game AddonGame
        ---@param _ number
        ---@param time number
        update = function(game, _, time)
            if time >= 2 then game:StartLevel(game.level + 1) end
        end,
    },
    over = {
        ---@param game AddonGame
        enter = function(game)
            game:Tell("over")
        end,
    },
}

---A new game, at its first level.
---@param listener fun(game: AddonGame, event: AddonGameEvent, cell?: number)
---@param random fun(n: number): number a whole number from 1 to n
---@return AddonGame
function Game.New(listener, random)
    local game = setmetatable({
        listener = listener,
        random = random,
        score = 0,
        lives = LIVES,
        paused = false,
        behind = 0,
        potions = {},
        player = {},
        hunters = {},
    }, Game) --[[@as AddonGame]]
    game.machine = Addon.StateMachine.New(game, STATES)
    for i, kind in ipairs(Addon.HunterKinds) do
        local hunter = { game = game, kind = kind } --[[@as AddonHunter]]
        hunter.machine = Addon.StateMachine.New(hunter, Addon.HunterStates --[[@as table<string, AddonState>]])
        game.hunters[i] = hunter
    end
    game:StartLevel(1)
    return game
end

---@param event AddonGameEvent
---@param cell? number of a potion
function Game:Tell(event, cell)
    self.listener(self, event, cell)
end

---@return string
function Game:State()
    return self.machine.name
end

---@param level number
function Game:StartLevel(level)
    self.level, self.left = level, 0
    for cell = 1, Maze.WIDTH * Maze.HEIGHT do
        local kind = Maze.Kind(cell)
        self.potions[cell] = (kind == "." or kind == "o") and kind or nil
        if self.potions[cell] then self.left = self.left + 1 end
    end
    self:Tell("level")
    self.machine:Go("ready")
end

---@param actor AddonActor
---@param cell number
local function Place(actor, cell)
    actor.cell, actor.next, actor.progress, actor.dir = cell, nil, 0, Maze.LEFT
end

---Everyone where a round starts: the warrior outside, the others in the house.
function Game:PlaceAll()
    Place(self.player, Maze.START)
    self.player.wanted = nil
    self.shield, self.slain = 0, 0
    self.phase, self.phaseTime = 1, 0
    for i, hunter in ipairs(self.hunters) do
        Place(hunter, i == 1 and Maze.EXIT or Maze.HOME + i - 3)
        hunter.wait, hunter.slain = hunter.kind.wait, false
        hunter.machine:Go(i == 1 and "hunting" or "home")
    end
end

---Whether the hunters rest in their corners rather than hunt.
---@return boolean
function Game:IsScattering()
    return PHASES[self.phase] ~= nil and self.phase % 2 == 1
end

---@return number seconds
function Game:ShieldTime()
    return math.max(SHIELD - SHIELD_PER_LEVEL * (self.level - 1), SHIELD_LEAST)
end

---@param hunter AddonHunter
---@return number
function Game:HunterSpeed(hunter)
    local state = hunter.machine.name
    -- One that has just begun to flee or to wait still finishes its step.
    local speed = SPEED[state] or SPEED.leaving
    if state == "hunting" then speed = speed * (1 + SPEED_PER_LEVEL * math.min(self.level - 1, SPEED_LEVELS)) end
    if state ~= "spirit" and Maze.Kind(hunter.cell) == " " then speed = speed * TUNNEL end
    return speed
end

---Where someone is, between two cells too. Half way out of the tunnel it comes in at the other side.
---@param actor AddonActor
---@return number x
---@return number y
function Game:Where(actor)
    local x, y = Maze.Position(actor.cell)
    if not actor.next then return x, y end
    x, y = x + Maze.DX[actor.dir] * actor.progress, y + Maze.DY[actor.dir] * actor.progress
    return (x - 0.5) % Maze.WIDTH + 0.5, y
end

---Turns someone round where it is.
---@param actor AddonActor
local function TurnRound(actor)
    actor.dir = Maze.Opposite(actor.dir)
    if actor.next then
        actor.cell, actor.next, actor.progress = actor.next, actor.cell, 1 - actor.progress
    end
end

---Where the player wants the murloc to go: at once when that is back, else at the first cell it can.
---@param dir number
function Game:Turn(dir)
    local player = self.player
    player.wanted = dir
    if player.next and dir == Maze.Opposite(player.dir) then TurnRound(player) end
end

---@param points number
function Game:AddScore(points)
    if self.score < EXTRA_LIFE_AT and self.score + points >= EXTRA_LIFE_AT then
        self.lives = self.lives + 1
        self:Tell("extraLife")
    end
    self.score = self.score + points
end

---The way the murloc takes at a cell: the one asked for, else straight on.
---@param player AddonPlayer
---@return number? dir nil at a wall
local function SteerPlayer(player)
    local wanted = player.wanted
    if not wanted then return end
    if Maze.IsOpen(Maze.Next(player.cell, wanted)) then return wanted end
    if Maze.IsOpen(Maze.Next(player.cell, player.dir)) then return player.dir end
end

---Moves someone on, asking the way at every cell.
---@generic T: AddonActor
---@param actor T
---@param distance number
---@param steer fun(actor: T): number?
local function Move(actor, distance, steer)
    while distance > 0 do
        if not actor.next then
            local dir = steer(actor)
            if not dir then return end
            actor.dir, actor.next, actor.progress = dir, Maze.Next(actor.cell, dir), 0
        end
        local step = math.min(distance, 1 - actor.progress)
        actor.progress, distance = actor.progress + step, distance - step
        if actor.progress >= 1 then
            actor.cell, actor.next, actor.progress = actor.next, nil, 0
        end
    end
end

---The murloc drinks what is in its cell.
function Game:Drink()
    local cell = self.player.cell
    local potion = self.potions[cell]
    if not potion then return end
    self.potions[cell], self.left = nil, self.left - 1
    self:Tell("potion", cell)
    self:AddScore(potion == "o" and BIG_POTION or POTION)
    if potion == "o" then self:StartShield() end
    if self.left == 0 then self.machine:Go("cleared") end
end

function Game:StartShield()
    self.shield, self.slain = self:ShieldTime(), 0
    for _, hunter in ipairs(self.hunters) do
        hunter.slain = hunter.machine.name == "spirit"
        if hunter.machine.name == "hunting" then
            TurnRound(hunter)
            hunter.machine:Go("fleeing")
        end
    end
    self:Tell("shield")
end

function Game:EndShield()
    self.shield = 0
    for _, hunter in ipairs(self.hunters) do
        if hunter.machine.name == "fleeing" then hunter.machine:Go("hunting") end
    end
    self:Tell("shieldEnd")
end

---Counts down the shield, or else the turns of resting and hunting, which wait for it.
---@param dt number
function Game:UpdateTimers(dt)
    if self.shield > 0 then
        self.shield = self.shield - dt
        if self.shield <= 0 then self:EndShield() end
        return
    end
    self.phaseTime = self.phaseTime + dt
    local length = PHASES[self.phase]
    if not length or self.phaseTime < length then return end
    self.phase, self.phaseTime = self.phase + 1, 0
    for _, hunter in ipairs(self.hunters) do
        if hunter.machine.name == "hunting" then TurnRound(hunter) end
    end
end

---What happens when a hunter and the murloc meet.
---@param hunter AddonHunter
function Game:Meet(hunter)
    local x, y = self:Where(self.player)
    local hunterX, hunterY = self:Where(hunter)
    local across = math.abs(x - hunterX)
    -- Through the tunnel may be nearer.
    across = math.min(across, Maze.WIDTH - across)
    if across + math.abs(y - hunterY) >= TOUCH then return end
    if hunter.machine.name == "hunting" then
        self.machine:Go("dying")
    elseif hunter.machine.name == "fleeing" then
        self.slain = self.slain + 1
        self:AddScore(SLAY * 2 ^ (self.slain - 1))
        hunter.machine:Go("spirit")
        self:Tell("slay")
    end
end

---One step of play.
---@param dt number
function Game:Play(dt)
    self:UpdateTimers(dt)
    Move(self.player, SPEED.player * dt, SteerPlayer)
    self:Drink()
    for _, hunter in ipairs(self.hunters) do
        if self:State() ~= "playing" then return end
        hunter.machine:Update(dt)
        local steer = Addon.HunterStates[hunter.machine.name].steer
        if steer then Move(hunter, self:HunterSpeed(hunter) * dt, steer) end
        self:Meet(hunter)
    end
end

---Moves the game on by the time that passed.
---@param elapsed number
function Game:Advance(elapsed)
    if self.paused then return end
    self.behind = math.min(self.behind + elapsed, MAX_CATCH_UP)
    while self.behind >= STEP do
        self.behind = self.behind - STEP
        self.machine:Update(STEP)
    end
end
