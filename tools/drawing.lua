-- Draws docs/game.svg for the README: a moment of a real game, played by Game/Bot.lua, in the window's
-- own colours. Its icons come from a folder of them as .tga files, the stone of its board from a folder
-- with <number>.png, both by ImageMagick. From the repository's root: lua tools/drawing.lua <icons> <stone>
-- With "cow" in their place it draws docs/cow.svg, of the pictures in Art/.

package.path = "./?.lua;" .. package.path
local Addon = require("tools.load")()
local isCow = arg[1] == "cow"
Addon.NAME = "Murgulp"
Addon.db = { profile = { foes = "adventurers", theme = arg[1], board = "church" } }
local Maze, COLORS, CELL = Addon.Maze, Addon.WindowView.COLORS, Addon.WindowView.CELL

local Window, folder = Addon.WindowView, assert(arg[1], "the folder of the icons?")
local stoneFolder = isCow or assert(arg[2], "the folder of the stone?")
local STONE, REPEAT = Addon.Boards.STONES.blackfathom, Addon.Boards.REPEAT

-- A coin; the game's own is not among the icons.
local COIN = '<circle cx="%.1f" cy="%.1f" r="4" fill="#f4c542" stroke="#8a5a14" stroke-width="1.5"/>'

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

-- Each icon once in the picture, and then used by its name.
local used = {}

local function icon(name, x, y, size, alpha, mirrored)
    used[name] = true
    local half = size * CELL / 2
    add(
        '<use href="#%s" transform="translate(%.1f %.1f) scale(%.3f %.3f)" opacity="%.2f"/>',
        name,
        (x - 0.5) * CELL,
        (y - 0.5) * CELL,
        mirrored and -half or half,
        half,
        alpha or 1
    )
end

---The icons used, as webp in the picture itself.
local function symbols()
    local names = {}
    for name in pairs(used) do
        names[#names + 1] = name
    end
    table.sort(names)
    local texts = { '<defs><clipPath id="round"><circle r="1"/></clipPath>' }
    for _, name in ipairs(names) do
        local command = 'magick "%s/%s.tga" %s -resize 56x56 -quality 85 inline:webp:-'
        local own, crop = Addon.Themes.Picture(name), "-gravity center -crop 84%x84%+0+0 +repage"
        local pipe = assert(
            io.popen(
                own and command:format("Art", own:match("[^\\]+$"), "")
                    or command:format(folder, Window.ICONS[name], crop)
            )
        )
        local data = pipe:read("*a"):gsub("%s", "")
        pipe:close()
        assert(data:find("^data:image/webp;base64,"), "no icon " .. name)
        local image = '<g id="%s" clip-path="url(#round)"><image x="-1" y="-1" width="2" height="2" href="%s"/></g>'
        texts[#texts + 1] = image:format(name, data)
    end
    for part, id in pairs({ wall = STONE.wall, floor = STONE.floor }) do
        local size = REPEAT * CELL
        local tall = isCow and size * Addon.Boards.TALL.church[part == "wall" and 1 or 2] or size
        local command = 'magick "%s/%d.png" -resize 128x128 -modulate %d -quality 80 inline:webp:-'
        command = isCow and ('magick "Art/church-%s.tga" -resize 128x256! -quality 80 inline:webp:-'):format(part)
            or command:format(stoneFolder, id, part == "wall" and 85 or 32)
        local pipe = assert(io.popen(command))
        local data = pipe:read("*a"):gsub("%s", "")
        pipe:close()
        assert(data:find("^data:image/webp;base64,"), "no stone " .. part)
        local pattern = '<pattern id="%s" width="%d" height="%d" patternUnits="userSpaceOnUse">'
            .. '<image width="%d" height="%d" href="%s"/></pattern>'
        texts[#texts + 1] = pattern:format(part, size, tall, size, tall, data)
    end
    texts[#texts + 1] = "</defs>"
    return table.concat(texts, "\n")
end

local function isWall(x, y)
    return x >= 1 and x <= Maze.WIDTH and y >= 1 and y <= Maze.HEIGHT and Maze.Kind(Maze.Index(x, y)) == "#"
end

---The light and the shadow of a wall, as UI/Boards.lua has them.
local function edges(x, y)
    local left, top = (x - 1) * CELL, (y - 1) * CELL
    local strip = '<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="%s" fill-opacity="%.2f"/>'
    if not isWall(x, y - 1) then add(strip, left, top, CELL, 1.5, "#fff", 0.35) end
    if not isWall(x - 1, y) then add(strip, left, top, 1.5, CELL, "#fff", 0.35) end
    if not isWall(x + 1, y) then add(strip, left + CELL - 2, top, 2, CELL, "#000", 0.6) end
    if isWall(x, y + 1) then return end
    add(strip, left, top + CELL - 2, CELL, 2, "#000", 0.6)
    if y < Maze.HEIGHT then add(strip, left, top + CELL, CELL, CELL / 4, "#000", 0.5) end
end

---A moment of a game, in parts.
local function draw(game)
    local width, height = Maze.WIDTH * CELL, Maze.HEIGHT * CELL
    add('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 -30 %d %d" font-family="sans-serif">', width, height + 30)
    add('<rect y="-30" width="%d" height="%d" fill="%s"/>', width, height + 30, hex("background"))
    local status = ("Score %d    Lives %d    Level %d"):format(game.score, game.lives, game.level)
    add('<text x="6" y="-10" fill="#ffffff" font-size="14" xml:space="preserve">%s</text>', status)
    add('<rect width="%d" height="%d" fill="url(#floor)"/>', width, height)
    for cell = 1, Maze.WIDTH * Maze.HEIGHT do
        local x, y = Maze.Position(cell)
        local kind = Maze.Kind(cell)
        local rect = '<rect x="%d" y="%d" width="%d" height="%d" fill="%s" shape-rendering="crispEdges"/>'
        if kind == "#" then add(rect, (x - 1) * CELL, (y - 1) * CELL, CELL, CELL, "url(#wall)") end
        if kind == "#" then edges(x, y) end
        if kind == "-" then add(rect, (x - 1) * CELL, (y - 0.5) * CELL - 2, CELL, 4, hex("door")) end
        if game.potions[cell] == "." then add(COIN, (x - 0.5) * CELL, (y - 0.5) * CELL) end
        if game.potions[cell] == "o" then icon("big", x, y, 0.95) end
    end
    local function figure(actor, color, name, alpha)
        local x, y = game:Where(actor)
        disc(x, y, Window.RING_SIZE, color, alpha)
        icon(name, x, y, Window.ICON_SIZE, alpha, actor == game.player and actor.dir == Maze.LEFT)
    end
    if game.shield > 0 then
        local x, y = game:Where(game.player)
        disc(x, y, 1.7, "shield", 0.45)
    end
    if game.power then
        local x, y = game:Where(game.power)
        disc(x, y, Window.RING_SIZE * 0.85, game.power.kind)
        icon(game.power.kind, x, y, Window.ICON_SIZE * 0.85)
    end
    figure(game.player, "murloc", isCow and game.shield > 0 and "king" or "murloc")
    for _, hunter in ipairs(game.hunters) do
        local state = hunter.machine.name
        local spirit = state == "spirit"
        local fleeing = state == "fleeing"
        local face = fleeing and state or Addon.Voices.faces[hunter.number]
        figure(hunter, (spirit or fleeing) and state or hunter.kind.key, face, spirit and 0.35 or 1)
        local class, race = Window.Badges(hunter, face, Addon.Voices.faces[hunter.number])
        for side, badge in pairs({ [1] = class, [-1] = race }) do
            local x, y = game:Where(hunter)
            x, y = x + side * Window.BADGE_AWAY, y - Window.BADGE_AWAY
            disc(x, y, Window.BADGE_RING, hunter.kind.key, spirit and 0.35 or 1)
            icon(badge, x, y, Window.BADGE_SIZE, spirit and 0.35 or 1)
        end
        local x, y = game:Where(hunter)
        x, y = x + Window.BADGE_AWAY, y + Window.BADGE_AWAY
        disc(x, y, Window.BADGE_RING, "background", spirit and 0.35 or 1)
        local level =
            '<text x="%.1f" y="%.1f" fill="#ffffff" font-size="11" text-anchor="middle" opacity="%.2f">%d</text>'
        add(level, (x - 0.5) * CELL, (y - 0.5) * CELL + 4, spirit and 0.35 or 1, hunter.level)
    end
    add("</svg>")
end

---Whether this is a moment worth drawing: the shield up, one hunter slain and others fleeing; and a power there, on the
---second level, when one hunter is ahead of the others. For the cow none, as only her own pictures are at hand.
local function pretty(game)
    if isCow == (game.power ~= nil) or game.trap or not isCow and game.level < 2 then return false end
    local fleeing, spirits = 0, 0
    for i, hunter in ipairs(game.hunters) do
        local other, power = game.hunters[i % 4 + 1], game.power
        if Maze.Distance(hunter.cell, other.cell) < 4 then return false end
        if power and Maze.Distance(hunter.cell, power.cell) < 4 then return false end
    end
    for _, hunter in ipairs(game.hunters) do
        if hunter.machine.name == "fleeing" then fleeing = fleeing + 1 end
        if hunter.machine.name == "spirit" then
            spirits = spirits + 1
            local x, y = game:Where(hunter)
            local murlocX, murlocY = game:Where(game.player)
            if math.abs(x - murlocX) + math.abs(y - murlocY) < 4 then return false end
        end
    end
    return game.shield > 2 and fleeing >= 1 and fleeing + spirits < #game.hunters and spirits == 1
end

---Plays a whole game, up to such a moment.
---@param seed number
---@return boolean found
local function play(seed)
    math.randomseed(seed)
    local controller = Addon.Controller.New(
        Addon.View.New({}),
        { name = "Murgulp", bestScores = { normal = 0 }, records = {} },
        math.random,
        "normal"
    )
    controller:Open()
    local game = controller.game
    while game:State() ~= "over" and game.level <= 2 do
        game:Turn(Addon.Bot.Steer(game) or Maze.LEFT)
        controller:Tick(0.05)
        if pretty(game) then
            draw(game)
            return true
        end
    end
    return false
end

-- A human warrior, an orc rogue, a dwarf hunter and a gnome mage.
local CAST = { 1, 1, 2, 2, 3, 1, 4, 2 }
local drawn = 0
Addon.Voices.Cast(function()
    drawn = drawn + 1
    return isCow and 1 or CAST[drawn]
end)

local seed = 1
while not play(seed) do
    seed = seed + 1
    assert(seed < 500, "no such moment in 500 games")
end
local file = assert(io.open(isCow and "docs/cow.svg" or "docs/game.svg", "wb"))
file:write(table.remove(parts, 1), "\n", symbols(), "\n", table.concat(parts, "\n"), "\n")
file:close()
