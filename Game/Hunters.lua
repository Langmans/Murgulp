local _, ns = ...

-- The four adventurers who hunt the murloc. What they share is one state machine; what differs is where
-- each one is heading (target), in HunterKinds.

---@type Addon
local Addon = ns
---@type AddonMaze
local Maze = Addon.Maze

-- Within this many cells of the murloc the mage backs off.
local MAGE_RANGE = 6

-- On Hard one in so many fleeing hunters uses its spell against the shield, some tenths of a second after it
-- began to flee, for so many seconds.
local ESCAPE_ONE_IN, ESCAPE_LEAST, ESCAPE_SPREAD, ESCAPE_TIME = 3, 2, 6, 3

---The cell so many steps ahead of the murloc, walls or not.
---@param game AddonGame
---@param steps number
---@return number x
---@return number y
local function Ahead(game, steps)
    local x, y = Maze.Position(game.player.cell)
    local dir = game.player.dir
    return x + Maze.DX[dir] * steps, y + Maze.DY[dir] * steps
end

---@type AddonHunterKind[]
Addon.HunterKinds = {
    {
        key = "warrior", -- charges straight at the murloc; Shield Wall
        escape = "hunts",
        cornerX = 18,
        cornerY = 2,
        wait = 0,
        ---@param game AddonGame
        ---@return number, number
        target = function(game)
            return Maze.Position(game.player.cell)
        end,
    },
    {
        key = "rogue", -- ambushes from ahead; Vanish
        escape = "hunts",
        cornerX = 2,
        cornerY = 2,
        wait = 1,
        ---@param game AddonGame
        ---@return number, number
        target = function(game)
            return Ahead(game, 4)
        end,
    },
    {
        key = "hunter", -- comes from the other side than the warrior; Deterrence
        escape = "flees",
        cornerX = 18,
        cornerY = 20,
        wait = 4,
        ---@param game AddonGame
        ---@return number, number
        target = function(game)
            local x, y = Ahead(game, 2)
            local warriorX, warriorY = Maze.Position(game.hunters[1].cell)
            return 2 * x - warriorX, 2 * y - warriorY
        end,
    },
    {
        key = "mage", -- keeps at range; Ice Block
        escape = "stands",
        cornerX = 2,
        cornerY = 20,
        wait = 7,
        ---@param game AddonGame
        ---@param hunter AddonHunter
        ---@return number, number
        target = function(game, hunter)
            local x, y = Maze.Position(game.player.cell)
            local mageX, mageY = Maze.Position(hunter.cell)
            if (x - mageX) ^ 2 + (y - mageY) ^ 2 > MAGE_RANGE ^ 2 then return x, y end
            return hunter.kind.cornerX, hunter.kind.cornerY
        end,
    },
}

---The way out of a cell that is nearest to a target, never straight back.
---@param hunter AddonHunter
---@param x number
---@param y number
---@return number dir
local function Toward(hunter, x, y)
    local back = Maze.Opposite(hunter.dir)
    local best, bestDistance = back, math.huge
    for dir = 1, 4 do
        local next = Maze.Next(hunter.cell, dir)
        if dir ~= back and next and Maze.IsOpen(next) then
            local nextX, nextY = Maze.Position(next)
            local distance = (nextX - x) ^ 2 + (nextY - y) ^ 2
            if distance < bestDistance then
                best, bestDistance = dir, distance
            end
        end
    end
    return best
end

---The way out of a cell that is one step nearer, on a map of steps.
---@param cell number
---@param steps table<number, number>
---@return number? dir nil when it is there
local function Downhill(cell, steps)
    for dir = 1, 4 do
        local next = Maze.Next(cell, dir)
        if next and steps[next] and steps[next] < steps[cell] then return dir end
    end
end

---Any way out of a cell but straight back, each as likely as the others.
---@param hunter AddonHunter
---@return number dir
local function Anywhere(hunter)
    local back = Maze.Opposite(hunter.dir)
    local pick, ways = back, 0
    for dir = 1, 4 do
        if dir ~= back and Maze.IsOpen(Maze.Next(hunter.cell, dir)) then
            ways = ways + 1
            if hunter.game:Random(ways) == 1 then pick = dir end
        end
    end
    return pick
end

---Where a hunter goes when it hunts, or rests from that.
---@param hunter AddonHunter
---@return number dir
---@return boolean isAfter whether it is after the murloc now
local function Hunt(hunter)
    local kind, game = hunter.kind, hunter.game
    if game.vanish > 0 then return Anywhere(hunter), false end
    if game:IsScattering() and game:Charge(hunter) == 0 then
        return Toward(hunter, kind.cornerX, kind.cornerY), false
    end
    return Toward(hunter, kind.target(game, hunter)), true
end

---The states of a hunter. steer says where it goes at a cell; without one it stands still.
---@type table<string, AddonHunterState>
Addon.HunterStates = {
    -- Waits in the house for its turn.
    home = {
        update = function(hunter, _, time)
            if time >= hunter.wait then hunter.machine:Go("leaving") end
        end,
    },
    leaving = {
        update = function(hunter)
            if hunter.cell ~= Maze.EXIT or hunter.next then return end
            hunter.machine:Go(hunter.game.shield > 0 and not hunter.slain and "fleeing" or "hunting")
        end,
        steer = function(hunter)
            return Downhill(hunter.cell, Maze.toExit)
        end,
    },
    hunting = {
        leave = function(hunter)
            hunter.casting = 0
        end,
        steer = function(hunter)
            local dir, isAfter = Hunt(hunter)
            if isAfter and Addon.Spells.Try(hunter, dir) then dir = Hunt(hunter) end
            return dir
        end,
    },
    -- From a murloc with Divine Shield.
    fleeing = {
        enter = function(hunter)
            local game = hunter.game
            hunter.escapeAt = nil
            if game.rules.escapes and not hunter.escaped and game:Random(ESCAPE_ONE_IN) == 1 then
                hunter.escapeAt = (ESCAPE_LEAST + game:Random(ESCAPE_SPREAD)) / 10
            end
        end,
        update = function(hunter, _, time)
            if hunter.escapeAt and time >= hunter.escapeAt then hunter.machine:Go("escape") end
        end,
        steer = Anywhere,
    },
    -- Its own spell: for a while the shield does nothing to it, nor it to the murloc.
    escape = {
        enter = function(hunter)
            hunter.escaped = true
            hunter.game:Tell("escape", hunter.number)
        end,
        update = function(hunter, _, time)
            if time >= ESCAPE_TIME then hunter.machine:Go("fleeing") end
        end,
        steer = function(hunter)
            return (hunter.kind.escape == "hunts" and Hunt or Anywhere)(hunter)
        end,
    },
    -- Slain: the spirit runs home, and comes out again at once.
    spirit = {
        enter = function(hunter)
            hunter.slain, hunter.wait = true, 0
        end,
        update = function(hunter)
            if hunter.cell == Maze.HOME and not hunter.next then hunter.machine:Go("home") end
        end,
        steer = function(hunter)
            return Downhill(hunter.cell, Maze.toHome)
        end,
    },
}
