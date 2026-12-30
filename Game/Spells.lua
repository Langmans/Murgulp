local _, ns = ...

-- The small spells of the hunters, from their second level on: Charge, Sprint, Frost Trap and Blink. Each is
-- used at a cell, as soon as it is ready and of use there, by one that hunts the murloc.

---@type Addon
local Addon = ns
---@type AddonMaze
local Maze = Addon.Maze

-- The hunter's level they come with; how long one takes to come back, how much less with every level after it, and
-- the least; and how long after a round begins.
local LEARNT_AT, AGAIN, SOONER, LEAST_AGAIN, FIRST = 2, 14, 2, 8, 5
-- In cells, along the paths of a maze without walls unless it says otherwise. The warrior charges at a murloc he sees
-- from so near to so far, the rogue and the hunter want theirs to be so far away, and the mage lands so far from it.
local CHARGE_NEAR, CHARGE_FAR, FAR, LANDS_AWAY = 3, 8, 5, 6
local BLINK = 3
-- How long a trap lies there, and what it does to the murloc's speed for how long.
local TRAP_LIES, SLOW, SLOW_LASTS = 10, 0.7, 1.5

local Spells = { SLOW = SLOW } --[[@as AddonSpells]]
Addon.Spells = Spells

---@param hunter AddonHunter
---@param dir number the way it is about to go
---@return boolean
local function Sees(hunter, dir)
    local player = hunter.game.player
    ---@type number?
    local cell = hunter.cell
    for steps = 1, CHARGE_FAR do
        cell = Maze.Next(cell --[[@as number]], dir)
        if not Maze.IsOpen(cell) then return false end
        if cell == player.cell then return steps >= CHARGE_NEAR end
    end
    return false
end

---@param hunter AddonHunter
---@return boolean
local function IsFar(hunter)
    return Maze.Distance(hunter.cell, hunter.game.player.cell) >= FAR
end

---The cell a mage blinks to.
---@param mage AddonHunter
---@param dir number
---@return number? cell nil when there is a wall before it, the murloc is close to it, or it is in the tunnel, whose other
---end is close too
local function Landing(mage, dir)
    ---@type number?
    local cell = mage.cell
    for _ = 1, BLINK do
        cell = Maze.Next(cell --[[@as number]], dir)
        if not Maze.IsOpen(cell) then return end
    end
    if
        Maze.Kind(cell --[[@as number]]) == " "
    then
        return
    end
    return Maze.Distance(cell --[[@as number]], mage.game.player.cell) >= LANDS_AWAY and cell or nil
end

-- Per kind of hunter: use, which does it and says whether it could; for how long it works or is to be seen; and what
-- it does to the hunter's speed meanwhile.
---@type table<string, AddonSpell>
local SPELLS = {
    -- Charge
    warrior = { use = Sees, lasts = 0.8, speed = 1.4 },
    -- Sprint
    rogue = { use = IsFar, lasts = 1.5, speed = 1.25 },
    -- Frost Trap
    hunter = {
        use = function(hunter)
            local game = hunter.game
            if game.trap or not IsFar(hunter) then return false end
            game.trap = { cell = hunter.cell, time = TRAP_LIES, progress = 0, dir = Maze.LEFT }
            return true
        end,
        lasts = 1,
        speed = 1,
    },
    -- Blink
    mage = {
        use = function(mage, dir)
            local cell = Landing(mage, dir)
            if not cell then return false end
            mage.cell, mage.dir = cell, dir
            return true
        end,
        lasts = 1,
        speed = 1,
    },
}

---Lets a hunter use its spell, if it has one that is ready and of use here.
---@param hunter AddonHunter at a cell
---@param dir number the way it is about to go
---@return boolean used it may be elsewhere now
function Spells.Try(hunter, dir)
    local game, spell = hunter.game, SPELLS[hunter.kind.key]
    if not game.rules.spells or hunter.level < LEARNT_AT or hunter.ready > 0 then return false end
    if not spell.use(hunter, dir) then return false end
    hunter.ready = math.max(AGAIN - SOONER * (hunter.level - LEARNT_AT), LEAST_AGAIN)
    hunter.casting = spell.lasts
    game:Tell("spell", hunter.number)
    return true
end

---What its spell does to a hunter's speed now.
---@param hunter AddonHunter
---@return number
function Spells.Speed(hunter)
    return hunter.casting > 0 and SPELLS[hunter.kind.key].speed or 1
end

---None works, and none is ready yet.
---@param game AddonGame
function Spells.Clear(game)
    game.trap, game.slowed = nil, 0
    for _, hunter in ipairs(game.hunters) do
        hunter.casting, hunter.ready = 0, FIRST
    end
end

---The time of all of them, and whether the murloc is in the trap. Divine Shield breaks it without harm.
---@param game AddonGame
---@param dt number
function Spells.Update(game, dt)
    game.slowed = math.max(game.slowed - dt, 0)
    for _, hunter in ipairs(game.hunters) do
        hunter.casting, hunter.ready = math.max(hunter.casting - dt, 0), math.max(hunter.ready - dt, 0)
    end
    local trap = game.trap
    if not trap then return end
    trap.time = trap.time - dt
    if trap.cell == game.player.cell then
        game.trap = nil
        if game.shield > 0 then return end
        game.slowed = SLOW_LASTS
        game:Tell("trapped")
    elseif trap.time <= 0 then
        game.trap = nil
    end
end
