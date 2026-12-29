local _, ns = ...

-- The walls and the floor of the maze: of stone from the game's own dungeons, or plain. Drawn when the
-- window is made and when the player chooses another; nothing in it moves.

---@type Addon
local Addon = ns
---@type AddonMaze
local Maze = Addon.Maze

local WHITE = "Interface\\Buttons\\WHITE8X8"
-- In cells: after how many the stone repeats, and how far a wall's shadow falls.
local REPEAT, SHADOW = 5, 0.25
-- How light the stone is. The floor is dark, so everything on it stands out.
local WALL_LIGHT, FLOOR_LIGHT = 0.85, 0.32
-- In pixels: the lit and the dark edges of a wall, and the door of the house.
local LIT, DARK, DOOR = 1.5, 2, 4

local Boards = {
    REPEAT = REPEAT,
    ORDER = { "blackfathom", "sunkentemple", "stranglethorn", "wailingcaverns", "plain" },
    -- The game's own files, by number.
    ---@type table<string, AddonStone>
    STONES = {
        blackfathom = { wall = 126995, floor = 188997 },
        sunkentemple = { wall = 128956, floor = 128924 },
        stranglethorn = { wall = 188817, floor = 188819 },
        wailingcaverns = { wall = 129653, floor = 189003 },
    },
    -- Painted ones, in Art/, as light as they are drawn, and how many times taller than wide they are.
    PAINTED = { "church", "field" },
    ---@type table<string, number[]>
    TALL = { church = { 2, 2 }, field = { 1.259, 2 } },
} --[[@as AddonBoards]]
Addon.Boards = Boards

---@param x number
---@param y number
---@return boolean
local function IsWall(x, y)
    return x >= 1 and x <= Maze.WIDTH and y >= 1 and y <= Maze.HEIGHT and Maze.Kind(Maze.Index(x, y)) == "#"
end

---Draws the walls with nothing on one side, a strip for as many side by side as there are.
---@param dx number the side: -1 left, 1 right
---@param dy number -1 above, 1 below; 0,0 for all walls
---@param Strip fun(x: number, y: number, length: number) from this cell to the right, or down for a left or right side
local function EachStrip(dx, dy, Strip)
    local isDown = dx ~= 0
    local lines, last = Maze.HEIGHT, Maze.WIDTH
    if isDown then
        lines, last = last, lines
    end
    for line = 1, lines do
        local from ---@type number?
        for at = 1, last + 1 do
            local x, y = at, line
            if isDown then
                x, y = line, at
            end
            if IsWall(x, y) and (dx == 0 and dy == 0 or not IsWall(x + dx, y + dy)) then
                from = from or at
            elseif from then
                Strip(isDown and line or from, isDown and from or line, at - from)
                from = nil
            end
        end
    end
end

---A part of the board, in pixels from its top left corner.
---@param level number above what has a lower one
---@param x number
---@param y number
---@param width number
---@param height number
---@param stone? number|string a file, in line with the same stone next to it; else one colour
---@param tall? number how many times taller than wide that is
---@return Texture
local function Part(level, x, y, width, height, stone, tall)
    ---@type Texture
    local part = Boards.pool:Acquire()
    part:SetDrawLayer("BORDER", level)
    part:SetPoint("TOPLEFT", x, -y)
    part:SetSize(width, height)
    if stone then
        local size = REPEAT * Addon.WindowView.CELL
        part:SetTexture(stone, "REPEAT", "REPEAT")
        local down = size * (tall or 1)
        part:SetTexCoord(x / size, (x + width) / size, y / down, (y + height) / down)
    else
        part:SetTexture(WHITE)
        part:SetTexCoord(0, 1, 0, 1)
    end
    part:Show()
    return part
end

---The light on the edges of the walls and the shadow under them.
---@param cell number the size of one
local function DrawEdges(cell)
    EachStrip(0, 1, function(x, y, length)
        local left, bottom = (x - 1) * cell, y * cell
        if y < Maze.HEIGHT then Part(1, left, bottom, length * cell, SHADOW * cell):SetVertexColor(0, 0, 0, 0.5) end
        Part(3, left, bottom - DARK, length * cell, DARK):SetVertexColor(0, 0, 0, 0.6)
    end)
    EachStrip(1, 0, function(x, y, length)
        Part(3, x * cell - DARK, (y - 1) * cell, DARK, length * cell):SetVertexColor(0, 0, 0, 0.6)
    end)
    EachStrip(0, -1, function(x, y, length)
        Part(3, (x - 1) * cell, (y - 1) * cell, length * cell, LIT):SetVertexColor(1, 1, 1, 0.35)
    end)
    EachStrip(-1, 0, function(x, y, length)
        Part(3, (x - 1) * cell, (y - 1) * cell, LIT, length * cell):SetVertexColor(1, 1, 1, 0.35)
    end)
end

---Draws the board the player chose, in the place of the one there was.
---@param parent Frame
function Boards.Draw(parent)
    local COLORS, cell = Addon.WindowView.COLORS, Addon.WindowView.CELL
    local board = Addon.db.profile.board
    local stone, tall = Boards.STONES[board], Boards.TALL[board]
    local wallLight, floorLight = WALL_LIGHT, FLOOR_LIGHT
    if tall then
        local Path = Addon.Themes.Path
        stone, wallLight, floorLight = { wall = Path(board .. "-wall"), floor = Path(board .. "-floor") }, 1, 1
    end
    Boards.pool = Boards.pool or CreateTexturePool(parent, "BORDER")
    Boards.pool:ReleaseAll()
    if stone then
        local floor = Part(0, 0, 0, Maze.WIDTH * cell, Maze.HEIGHT * cell, stone.floor, tall and tall[2])
        floor:SetVertexColor(floorLight, floorLight, floorLight, 1)
        DrawEdges(cell)
    end
    EachStrip(0, 0, function(x, y, length)
        local wall =
            Part(2, (x - 1) * cell, (y - 1) * cell, length * cell, cell, stone and stone.wall, tall and tall[1])
        if stone then
            wall:SetVertexColor(wallLight, wallLight, wallLight, 1)
        else
            wall:SetVertexColor(COLORS.wall[1], COLORS.wall[2], COLORS.wall[3], 1)
        end
    end)
    for index = 1, Maze.WIDTH * Maze.HEIGHT do
        if Maze.Kind(index) == "-" then
            local x, y = Maze.Position(index)
            Part(2, (x - 1) * cell, (y - 0.5) * cell - DOOR / 2, cell, DOOR):SetVertexColor(
                COLORS.door[1],
                COLORS.door[2],
                COLORS.door[3],
                1
            )
        end
    end
end
