-- Draws docs/game.svg for the README: a moment of a real game, played by Game/Bot.lua, in the window's
-- own colours. From the repository's root: lua tools/drawing.lua

package.path = "./?.lua;" .. package.path
local Addon = require("tools.load")()
local Maze, COLORS, CELL = Addon.Maze, Addon.WindowView.COLORS, Addon.WindowView.CELL

local parts = {}
local function add(text, ...)
    parts[#parts + 1] = text:format(...)
end

local function hex(color)
    local rgb = COLORS[color]
    return ("#%02x%02x%02x"):format(rgb[1] * 255, rgb[2] * 255, rgb[3] * 255)
end

local function disc(x, y, size, color, alpha)
    local place = '<circle cx="%.1f" cy="%.1f" r="%.1f" fill="%s" fill-opacity="%.2f"/>'
    add(place, (x - 0.5) * CELL, (y - 0.5) * CELL, size * CELL / 2, hex(color), alpha or 1)
end

local view = Addon.View.New({})
function view:Draw(game)
    parts = {}
    local width, height = Maze.WIDTH * CELL, Maze.HEIGHT * CELL
    add('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 -30 %d %d" font-family="sans-serif">', width, height + 30)
    add('<rect y="-30" width="%d" height="%d" fill="%s"/>', width, height + 30, hex("background"))
    local status = ("Score %d    Lives %d    Level %d"):format(game.score, game.lives, game.level)
    add('<text x="6" y="-10" fill="#ffffff" font-size="14" xml:space="preserve">%s</text>', status)
    for cell = 1, Maze.WIDTH * Maze.HEIGHT do
        local x, y = Maze.Position(cell)
        local kind = Maze.Kind(cell)
        local rect = '<rect x="%d" y="%d" width="%d" height="%d" fill="%s" shape-rendering="crispEdges"/>'
        if kind == "#" then add(rect, (x - 1) * CELL, (y - 1) * CELL, CELL, CELL, hex("wall")) end
        if kind == "-" then add(rect, (x - 1) * CELL, (y - 0.5) * CELL - 2, CELL, 4, hex("door")) end
        if game.potions[cell] == "." then disc(x, y, 0.2, "potion") end
        if game.potions[cell] == "o" then disc(x, y, 0.6, "big") end
    end
    local function figure(actor, color, alpha)
        local x, y = game:Where(actor)
        disc(x, y, 0.9, color, alpha)
        disc(x + Maze.DX[actor.dir] * 0.22, y + Maze.DY[actor.dir] * 0.22, 0.25, "background")
    end
    if game.shield > 0 then
        local x, y = game:Where(game.player)
        disc(x, y, 1.5, "shield", 0.45)
    end
    figure(game.player, "murloc")
    for _, hunter in ipairs(game.hunters) do
        local state = hunter.machine.name
        local spirit = state == "spirit"
        figure(hunter, state == "fleeing" and state or spirit and state or hunter.kind.key, spirit and 0.35 or 1)
    end
    add("</svg>")
end

---Whether this is a moment worth drawing: the shield up, one hunter slain and others fleeing.
local function pretty(game)
    local fleeing, spirits = 0, 0
    for _, hunter in ipairs(game.hunters) do
        if hunter.machine.name == "fleeing" then fleeing = fleeing + 1 end
        if hunter.machine.name == "spirit" then spirits = spirits + 1 end
    end
    return game.shield > 2 and fleeing >= 2 and spirits == 1
end

---Plays a whole game, up to such a moment.
---@param seed number
---@return boolean found
local function play(seed)
    math.randomseed(seed)
    local controller = Addon.Controller.New(
        view,
        { name = "Murgulp", bestScores = { normal = 0 }, records = {} },
        math.random,
        "normal"
    )
    controller:Open()
    local game = controller.game
    while game:State() ~= "over" and game.level == 1 do
        game:Turn(Addon.Bot.Steer(game) or Maze.LEFT)
        controller:Tick(0.05)
        if pretty(game) then return true end
    end
    return false
end

local seed = 1
while not play(seed) do
    seed = seed + 1
    assert(seed < 500, "no such moment in 500 games")
end
local file = assert(io.open("docs/game.svg", "wb"))
file:write(table.concat(parts, "\n"), "\n")
file:close()
