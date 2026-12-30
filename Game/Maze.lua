local _, ns = ...

-- The maze: its map, and what is worked out from it once at load. A cell is one number, counted row by
-- row from the top left, so that walking through the maze makes no tables.
--
--   #  wall          .  potion           o  the big potion, of Divine Shield
--   =  the house     -  its door         @  where the murloc starts      space  open, nothing there

---@type Addon
local Addon = ns

local MAP = {
    "###################",
    "#o...#.......#...o#",
    "#.##.#.##.##.#.##.#",
    "#.#.....#.#.....#.#",
    "#.#.###.#.#.###.#.#",
    "#.....#.....#.....#",
    "###.#.#.###.#.#.###",
    "###.#.........#.###",
    "###.#.###-###.#.###",
    "     .#=====#.     ",
    "###.#.#######.#.###",
    "###.#.........#.###",
    "###.###.###.###.###",
    "#........#........#",
    "#.##.###.#.###.##.#",
    "#o.#.....@.....#.o#",
    "##.#.#.#####.#.#.##",
    "#....#...#...#....#",
    "#.######.#.######.#",
    "#.................#",
    "###################",
}

local Maze = { WIDTH = #MAP[1], HEIGHT = #MAP, count = { potion = 0, big = 0 } } --[[@as AddonMaze]]
Addon.Maze = Maze

-- In this order a hunter picks between two ways that are equally good.
Maze.UP, Maze.LEFT, Maze.DOWN, Maze.RIGHT = 1, 2, 3, 4
Maze.DX = { 0, -1, 0, 1 }
Maze.DY = { -1, 0, 1, 0 }

---@type string[]
local kinds = {}
-- Per direction, the cell beside each cell.
---@type table<number, number>[]
local beside = { {}, {}, {}, {} }

---@param x number
---@param y number
---@return number cell
function Maze.Index(x, y)
    return (y - 1) * Maze.WIDTH + x
end

---@param cell number
---@return number x
---@return number y
function Maze.Position(cell)
    return (cell - 1) % Maze.WIDTH + 1, math.floor((cell - 1) / Maze.WIDTH) + 1
end

---@param cell number
---@return string kind its character on the map
function Maze.Kind(cell)
    return kinds[cell]
end

---Cells from one to the other, if the maze had no walls.
---@param from number a cell
---@param to number
---@return number
function Maze.Distance(from, to)
    local x, y = Maze.Position(from)
    local toX, toY = Maze.Position(to)
    return math.abs(x - toX) + math.abs(y - toY)
end

---The cell beside one; past the left and right edge it goes on at the other side.
---@param cell number
---@param dir number
---@return number? cell nothing above the top row and below the bottom one
function Maze.Next(cell, dir)
    return beside[dir][cell]
end

---@param dir number
---@return number
function Maze.Opposite(dir)
    return (dir + 1) % 4 + 1
end

---Whether the murloc, and a hunter outside the house, can be there.
---@param cell number
---@return boolean
function Maze.IsOpen(cell)
    local kind = kinds[cell]
    return kind ~= "#" and kind ~= "-" and kind ~= "="
end

for y, row in ipairs(MAP) do
    for x = 1, Maze.WIDTH do
        local cell, kind = Maze.Index(x, y), row:sub(x, x)
        kinds[cell] = kind
        if kind == "." then Maze.count.potion = Maze.count.potion + 1 end
        if kind == "o" then Maze.count.big = Maze.count.big + 1 end
        if kind == "@" then Maze.START = cell end
        if kind == "-" then
            Maze.EXIT, Maze.HOME = Maze.Index(x, y - 1), Maze.Index(x, y + 1)
        end
        for dir = 1, 4 do
            local toY = y + Maze.DY[dir]
            if toY >= 1 and toY <= Maze.HEIGHT then
                beside[dir][cell] = Maze.Index((x + Maze.DX[dir] - 1) % Maze.WIDTH + 1, toY)
            end
        end
    end
end

---How many steps each cell is from one of them, through the house and its door too.
---@param from number
---@return table<number, number>
local function Distances(from)
    local steps, queue, first = { [from] = 0 }, { from }, 1
    while queue[first] do
        local cell = queue[first]
        first = first + 1
        for dir = 1, 4 do
            local next = beside[dir][cell]
            if next and kinds[next] ~= "#" and not steps[next] then
                steps[next] = steps[cell] + 1
                queue[#queue + 1] = next
            end
        end
    end
    return steps
end

Maze.toExit = Distances(Maze.EXIT)
Maze.toHome = Distances(Maze.HOME)
