local _, ns = ...

-- Plays the game by itself, not very well: to the nearest potion or power, round the hunters that hunt. For the
-- demo and for the tools.

---@type Addon
local Addon = ns
---@type AddonMaze
local Maze = Addon.Maze

-- A hunter that hunts within this many cells is to be kept away from.
local DANGER = 2.5

local Bot = {} --[[@as AddonBot]]
Addon.Bot = Bot

-- The search, used again every time: the cells in the order they were reached, and the first step that
-- leads to each (0: where it began).
---@type number[]
local queue = {}
---@type table<number, number>
local first = {}

---Whether a cell has a trap, or is on or right beside a hunter that hunts.
---@param game AddonGame
---@param cell number
---@return boolean
local function IsDangerous(game, cell)
    if game.trap and game.trap.cell == cell then return true end
    local x, y = Maze.Position(cell)
    for _, hunter in ipairs(game.hunters) do
        local hunterX, hunterY = game:Where(hunter)
        if hunter.machine.name == "hunting" and math.abs(x - hunterX) + math.abs(y - hunterY) < DANGER then
            return true
        end
    end
    return false
end

---Where to go now.
---@param game AddonGame
---@return number? dir nil without a safe way to a potion or a power
function Bot.Steer(game)
    for cell in pairs(first) do
        first[cell] = nil
    end
    local start = game.player.next or game.player.cell
    first[start], queue[1] = 0, start
    local at, last = 1, 1
    while at <= last do
        local cell = queue[at]
        at = at + 1
        local isWanted = game.potions[cell] or game.power and game.power.cell == cell
        if isWanted and first[cell] ~= 0 then return first[cell] end
        for dir = 1, 4 do
            local next = Maze.Next(cell, dir)
            if
                next
                and Maze.IsOpen(next)
                and not first[next]
                and not game:IsIce(next)
                and not IsDangerous(game, next)
            then
                first[next] = first[cell] == 0 and dir or first[cell]
                last = last + 1
                queue[last] = next
            end
        end
    end
end
