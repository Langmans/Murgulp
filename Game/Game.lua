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

-- The speeds of a level (Levels.lua) are shares of FULL_SPEED; these two are the same on every one.
local FULL_SPEED, LEAVING_SPEED, SPIRIT_SPEED = 7.5, 3, 11
-- What a charge adds to a hunter's share, and once more with half of its potions left.
local CHARGE_SPEED = 0.05
-- And each level it gained, up to so many.
local LEVEL_SPEED, FASTER_LEVELS = 0.01, 4
-- What haste does to the murloc's speed.
local HASTE = 1.3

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
        ---@param number number of the hunter who did it
        enter = function(game, number)
            game.lives = game.lives - 1
            game:Tell("death", number)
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

-- The game's chance: a number that each draw turns into the next one (Lehmer's way), the same in every
-- client. Below 2^53 at every moment, so nothing is rounded.
local CHANCE, CHANCE_FACTOR = 2147483647, 16807

---Where the chance of a game begins. A name has its own, so a recorded game is worth nothing under
---someone else's.
---@param name string
---@param salt number
---@return number 1 up to CHANCE - 1
local function Seed(name, salt)
    local seed = salt
    for i = 1, #name do
        seed = (seed * 31 + name:byte(i)) % CHANCE
    end
    return seed % (CHANCE - 1) + 1
end

---A new game, at its first level. The same difficulty, name, salt and turns make the same game.
---@param listener fun(game: AddonGame, event: AddonGameEvent, which?: number)
---@param difficulty AddonDifficulty
---@param name string the player's
---@param salt number a whole number, another for every game
---@return AddonGame
function Game.New(listener, difficulty, name, salt)
    local game = setmetatable({
        listener = listener,
        difficulty = difficulty,
        name = name,
        salt = salt,
        chance = Seed(name, salt),
        steps = 0,
        turns = {},
        score = 0,
        lives = LIVES,
        paused = false,
        behind = 0,
        potions = {},
        player = {},
        hunters = {},
    }, Game) --[[@as AddonGame]]
    game.player.game = game
    game.machine = Addon.StateMachine.New(game, STATES)
    for i, kind in ipairs(Addon.HunterKinds) do
        local hunter = { game = game, kind = kind, number = i } --[[@as AddonHunter]]
        hunter.machine = Addon.StateMachine.New(hunter, Addon.HunterStates --[[@as table<string, AddonState>]])
        game.hunters[i] = hunter
    end
    game:StartLevel(1)
    return game
end

---@param event AddonGameEvent
---@param which? number the cell of a potion or a power, the number of the power that was taken, or that of the hunter
function Game:Tell(event, which)
    self.listener(self, event, which)
end

---@param n number
---@return number a whole number from 1 to n
function Game:Random(n)
    self.chance = self.chance * CHANCE_FACTOR % CHANCE
    return self.chance % n + 1
end

---@return string
function Game:State()
    return self.machine.name
end

---@param level number
function Game:StartLevel(level)
    self.level, self.left = level, 0
    self.rules = Addon.Levels.Rules(level, self.difficulty)
    for cell = 1, Maze.WIDTH * Maze.HEIGHT do
        local kind = Maze.Kind(cell)
        self.potions[cell] = (kind == "." or kind == "o") and kind or nil
        if self.potions[cell] then self.left = self.left + 1 end
    end
    self.leveled = level > 1 and self:Random(#self.hunters) or nil
    for i, hunter in ipairs(self.hunters) do
        hunter.escaped = false
        hunter.level = level == 1 and self.rules.hunters or hunter.level + (i == self.leveled and 1 or 0)
    end
    Addon.Powers.Start(self)
    self:Tell("level")
    if self.leveled then self:Tell("levelUp", self.leveled) end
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
    Addon.Powers.Clear(self)
    for i, hunter in ipairs(self.hunters) do
        Place(hunter, i == 1 and Maze.EXIT or Maze.HOME + i - 3)
        hunter.wait, hunter.slain = hunter.kind.wait, false
        hunter.machine:Go(i == 1 and "hunting" or "home")
    end
    Addon.Spells.Clear(self)
end

---Whether the hunters rest in their corners rather than hunt.
---@return boolean
function Game:IsScattering()
    return self.rules.phases[self.phase] ~= nil and self.phase % 2 == 1
end

---@return number seconds
function Game:ShieldTime()
    return self.rules.shield
end

---How hard a hunter charges: with few potions left the warrior does, and rests no more. After a death
---it waits for the last one to leave the house.
---@param hunter AddonHunter
---@return number 0 for not, 1 or 2
function Game:Charge(hunter)
    local charge = self.rules.charge
    if hunter ~= self.hunters[1] or self.left > charge then return 0 end
    if self.hunters[#self.hunters].machine.name == "home" then return 0 end
    return self.left > charge / 2 and 1 or 2
end

---Slower on its way through potions and out of a trap, faster under the shield and with haste.
---@return number
function Game:PlayerSpeed()
    local stage, player = self.rules.stage, self.player
    local full = self.haste > 0 and FULL_SPEED * HASTE or FULL_SPEED
    if self.slowed > 0 then full = full * Addon.Spells.SLOW end
    if self.potions[player.next or player.cell] then
        return full * (self.shield > 0 and stage.shieldedDrinking or stage.drinking)
    end
    return full * (self.shield > 0 and stage.shielded or stage.murloc)
end

---@param hunter AddonHunter
---@return number
function Game:HunterSpeed(hunter)
    local state = hunter.machine.name
    local stage = self.rules.stage
    if state == "spirit" then return SPIRIT_SPEED end
    if self.freeze > 0 then return 0 end
    local escape = state == "escape" and hunter.kind.escape
    if escape == "stands" then return 0 end
    if Maze.Kind(hunter.cell) == " " then return FULL_SPEED * stage.tunnel end
    if state == "hunting" or escape == "hunts" then
        local gained = math.min(hunter.level - self.rules.hunters, FASTER_LEVELS)
        local share = self.rules.hunting + LEVEL_SPEED * gained
        return FULL_SPEED * (share + CHARGE_SPEED * self:Charge(hunter)) * Addon.Spells.Speed(hunter)
    end
    if state == "fleeing" or escape == "flees" then return FULL_SPEED * stage.fleeing end
    return LEAVING_SPEED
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
    if dir == player.wanted then return end
    local turns = self.turns
    turns[#turns + 1], turns[#turns + 2] = self.steps, dir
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

---Whether a mage in its Ice Block is in the way: the cell it is in, and the one it was going to.
---@param cell? number
---@return boolean
function Game:IsIce(cell)
    for _, hunter in ipairs(self.hunters) do
        if hunter.machine.name == "escape" and hunter.kind.escape == "stands" then
            if cell == hunter.cell or cell == hunter.next then return true end
        end
    end
    return false
end

---The way the murloc takes at a cell: the one asked for, else straight on.
---@param player AddonPlayer
---@return number? dir nil at a wall
local function SteerPlayer(player)
    local wanted, game = player.wanted, player.game
    if not wanted then return end
    local next = Maze.Next(player.cell, wanted)
    if Maze.IsOpen(next) and not game:IsIce(next) then return wanted end
    next = Maze.Next(player.cell, player.dir)
    if Maze.IsOpen(next) and not game:IsIce(next) then return player.dir end
end

---Turns the murloc round between two cells when ice came where it goes. Where it comes from may be ice too, as
---the mage was behind it: then it goes on.
function Game:Bump()
    local player = self.player
    if player.next and self:IsIce(player.next) and not self:IsIce(player.cell) then TurnRound(player) end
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
    if self.left == 0 then
        self.machine:Go("cleared")
    else
        Addon.Powers.Count(self)
    end
end

---Divine Shield, and the hunters turn round and flee. On the levels without shield time they only turn.
function Game:StartShield()
    self.shield, self.slain = self:ShieldTime(), 0
    if self.shield > 0 then self.slowed = 0 end
    for _, hunter in ipairs(self.hunters) do
        hunter.slain = hunter.machine.name == "spirit"
        if hunter.machine.name == "hunting" then
            TurnRound(hunter)
            if self.shield > 0 then hunter.machine:Go("fleeing") end
        end
    end
    if self.shield > 0 then self:Tell("shield") end
end

function Game:EndShield()
    self.shield = 0
    for _, hunter in ipairs(self.hunters) do
        local state = hunter.machine.name
        if state == "fleeing" or state == "escape" then hunter.machine:Go("hunting") end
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
    local length = self.rules.phases[self.phase]
    if not length or self.phaseTime < length then return end
    self.phase, self.phaseTime = self.phase + 1, 0
    for _, hunter in ipairs(self.hunters) do
        if hunter.machine.name == "hunting" then TurnRound(hunter) end
    end
end

---Slays a hunter, whose spirit runs home. Each in one go is worth twice as much as the one before it.
---@param hunter AddonHunter
function Game:Slay(hunter)
    self.slain = self.slain + 1
    self:AddScore(SLAY * 2 ^ (self.slain - 1))
    hunter.machine:Go("spirit")
    self:Tell("slay", hunter.number)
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
    local state = hunter.machine.name
    if state == "fleeing" or state == "hunting" and self.freeze > 0 then
        self:Slay(hunter)
    elseif state == "hunting" and self.ward then
        self.ward = false
        hunter.machine:Go("spirit")
        self:Tell("ward", hunter.number)
    elseif state == "hunting" then
        self.machine:Go("dying", hunter.number)
    end
end

---One step of play.
---@param dt number
function Game:Play(dt)
    self:UpdateTimers(dt)
    self:Bump()
    Move(self.player, self:PlayerSpeed() * dt, SteerPlayer)
    self:Drink()
    Addon.Powers.Update(self, dt)
    Addon.Spells.Update(self, dt)
    for _, hunter in ipairs(self.hunters) do
        if self:State() ~= "playing" then return end
        hunter.machine:Update(dt)
        local steer = Addon.HunterStates[hunter.machine.name].steer
        if steer then Move(hunter, self:HunterSpeed(hunter) * dt, steer) end
        self:Meet(hunter)
    end
end

---Whether a recorded game is at its last step.
---@return boolean
function Game:IsDone()
    return self.last ~= nil and self.steps >= self.last
end

---One step of the game; a recorded one takes its turns first.
function Game:Step()
    local script = self.script
    while script and script[self.at] == self.steps do
        self:Turn(script[self.at + 1])
        self.at = self.at + 2
    end
    self.steps = self.steps + 1
    self.machine:Update(STEP)
end

---Moves the game on by the time that passed.
---@param elapsed number
function Game:Advance(elapsed)
    if self.paused then return end
    self.behind = math.min(self.behind + elapsed, MAX_CATCH_UP)
    while self.behind >= STEP and not self:IsDone() do
        self.behind = self.behind - STEP
        self:Step()
    end
end
