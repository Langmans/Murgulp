local _, ns = ...

-- The powers: now and then one lies where the coins are gone, for a few seconds. Who takes it has it at once.
-- Each has a key, by which a view knows how it looks and sounds.

---@type Addon
local Addon = ns
---@type AddonMaze
local Maze = Addon.Maze

local Powers = {} --[[@as AddonPowers]]
Addon.Powers = Powers

-- After so many coins the next one comes, by chance up to SPREAD more; it lies there for LIES seconds, at least
-- AWAY cells from the murloc, and is worth POINTS.
local EVERY, SPREAD, LIES, AWAY, POINTS = 35, 25, 10, 5, 100
-- How far a blast reaches, in cells along the paths of a maze without walls.
local REACH = 8

-- haste: the murloc is faster. freeze: the hunters stand still, and break when touched. blast: sends home who
-- is near. vanish: the hunters do not know where to go. ward: takes one hit.
---@type AddonPowerKind[]
Powers.ORDER = { "haste", "freeze", "blast", "vanish", "ward" }

-- Seconds.
---@type table<AddonPowerKind, number>
local LASTS = { haste = 6, freeze = 4, vanish = 6 }

---Cells from one to the other, if the maze had no walls.
---@param from number a cell
---@param to number
---@return number
local function Distance(from, to)
    local x, y = Maze.Position(from)
    local toX, toY = Maze.Position(to)
    return math.abs(x - toX) + math.abs(y - toY)
end

---@param game AddonGame
local function Plan(game)
    game.powerAt = game.left - EVERY - game:Random(SPREAD)
end

---A place without its coin and away from the murloc, each as likely as the others.
---@param game AddonGame
---@return number? cell nil when there is none
local function Place(game)
    local pick, places = nil, 0
    for cell = 1, Maze.WIDTH * Maze.HEIGHT do
        local kind = Maze.Kind(cell)
        if (kind == "." or kind == "o") and not game.potions[cell] and Distance(cell, game.player.cell) >= AWAY then
            places = places + 1
            if game:Random(places) == 1 then pick = cell end
        end
    end
    return pick
end

---None lies there, and none works.
---@param game AddonGame
function Powers.Clear(game)
    game.power, game.ward, game.took = nil, false, nil
    game.haste, game.freeze, game.vanish = 0, 0, 0
end

---A level begins.
---@param game AddonGame
function Powers.Start(game)
    Powers.Clear(game)
    Plan(game)
end

---A coin was taken: one appears when it is time.
---@param game AddonGame
function Powers.Count(game)
    if game.power or game.left > game.powerAt then return end
    local cell = Place(game)
    if not cell then return end
    local kind = Powers.ORDER[game:Random(#Powers.ORDER)]
    game.power = { kind = kind, time = LIES, cell = cell, progress = 0, dir = Maze.LEFT }
    Plan(game)
    game:Tell("power", cell)
end

---@param game AddonGame
---@param kind AddonPowerKind
local function Take(game, kind)
    game.power, game.took, game.tookTime = nil, kind, 0
    game:AddScore(POINTS)
    -- Who is caught without a shield counts from the first.
    if game.shield <= 0 then game.slain = 0 end
    for number, other in ipairs(Powers.ORDER) do
        if other == kind then game:Tell("take", number) end
    end
    if LASTS[kind] then
        game[kind] = LASTS[kind]
    elseif kind == "ward" then
        game.ward = true
    else
        for _, hunter in ipairs(game.hunters) do
            local state = hunter.machine.name
            local isOut = state == "hunting" or state == "fleeing" or state == "escape"
            if isOut and Distance(hunter.cell, game.player.cell) <= REACH then game:Slay(hunter) end
        end
    end
end

---The time of all that lasts, and whether the murloc is where one lies.
---@param game AddonGame
---@param dt number
function Powers.Update(game, dt)
    for kind in pairs(LASTS) do
        game[kind] = math.max(game[kind] - dt, 0)
    end
    if game.took then game.tookTime = game.tookTime + dt end
    local power = game.power
    if not power then return end
    power.time = power.time - dt
    if power.cell == game.player.cell then
        Take(game, power.kind)
    elseif power.time <= 0 then
        game.power = nil
        game:Tell("powerGone")
    end
end
