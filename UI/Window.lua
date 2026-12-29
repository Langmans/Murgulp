local _, ns = ...

-- The view in the game client: a window with the maze, everyone in it as a simple coloured disc with an
-- eye that looks where it goes. Made when it is first shown.

---@type Addon
local Addon = ns
local L = Addon.L
---@type AddonMaze
local Maze = Addon.Maze

local CELL, MARGIN, TOP, BOTTOM = 22, 14, 54, 30
local WHITE = "Interface\\Buttons\\WHITE8X8"
local DISC = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
-- The shield and the fleeing hunters blink when this many seconds are left.
local WARNING = 2

-- Red, green, blue. The hunters have their class's colour.
---@type table<string, number[]>
local COLORS = {
    background = { 0.02, 0.05, 0.08 },
    wall = { 0.08, 0.30, 0.38 },
    door = { 0.75, 0.55, 0.30 },
    potion = { 0.90, 0.15, 0.15 },
    big = { 1.00, 0.85, 0.30 },
    murloc = { 0.35, 0.80, 0.45 },
    shield = { 1.00, 0.90, 0.40 },
    fleeing = { 0.25, 0.35, 1.00 },
    warning = { 1.00, 1.00, 1.00 },
    spirit = { 0.70, 0.80, 0.90 },
    warrior = { 0.78, 0.61, 0.43 },
    rogue = { 1.00, 0.96, 0.41 },
    hunter = { 0.67, 0.83, 0.45 },
    mage = { 0.25, 0.78, 0.92 },
}

local WindowView = Addon.View.New({}) --[[@as AddonWindowView]]
Addon.WindowView = WindowView
WindowView.COLORS, WindowView.CELL = COLORS, CELL

---@param texture Texture
---@param color string a key of COLORS
---@param alpha? number
local function Paint(texture, color, alpha)
    local rgb = COLORS[color]
    texture:SetVertexColor(rgb[1], rgb[2], rgb[3], alpha or 1)
end

---Puts a texture's middle on a place in the maze.
---@param texture Texture
---@param x number in cells
---@param y number
local function PutAt(texture, x, y)
    texture:SetPoint("CENTER", WindowView.board, "TOPLEFT", (x - 0.5) * CELL, (0.5 - y) * CELL)
end

---@param layer DrawLayer
---@param level number
---@param size number
---@param color string
---@return Texture
local function Disc(layer, level, size, color)
    local disc = WindowView.board:CreateTexture(nil, layer, nil, level)
    disc:SetTexture(WHITE)
    disc:SetMask(DISC)
    disc:SetSize(size, size)
    Paint(disc, color)
    return disc
end

---@param color string
---@return AddonFigure
local function Figure(color)
    return { body = Disc("OVERLAY", 1, CELL * 0.9, color), eye = Disc("OVERLAY", 2, CELL * 0.25, "background") }
end

---The walls: a block per row of wall cells side by side, and the door of the house.
local function DrawWalls()
    for y = 1, Maze.HEIGHT do
        local from ---@type number?
        for x = 1, Maze.WIDTH + 1 do
            local kind = x <= Maze.WIDTH and Maze.Kind(Maze.Index(x, y)) or ""
            if kind == "#" then
                from = from or x
            elseif from then
                local wall = WindowView.board:CreateTexture(nil, "BORDER")
                wall:SetTexture(WHITE)
                Paint(wall, "wall")
                wall:SetPoint("TOPLEFT", (from - 1) * CELL, (1 - y) * CELL)
                wall:SetSize((x - from) * CELL, CELL)
                from = nil
            end
            if kind == "-" then
                local door = WindowView.board:CreateTexture(nil, "BORDER")
                door:SetTexture(WHITE)
                Paint(door, "door")
                door:SetSize(CELL, 4)
                PutAt(door, x, y)
            end
        end
    end
end

---@param parent Frame
---@param template string
---@param point FramePoint
---@param x number
---@param y number
---@return FontString
local function Text(parent, template, point, x, y)
    local text = parent:CreateFontString(nil, "OVERLAY", template)
    text:SetPoint(point, parent, point, x, y)
    return text
end

---The window and everything in it that stays.
---@param controller AddonController
function WindowView:Build(controller)
    local frame = CreateFrame("Frame", Addon.Global("Window"), UIParent)
    self.frame = frame
    frame:SetSize(Maze.WIDTH * CELL + 2 * MARGIN, Maze.HEIGHT * CELL + TOP + BOTTOM)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:Hide()

    local background = frame:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetTexture(WHITE)
    Paint(background, "background", 0.95)

    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)

    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT")
    close:SetScript("OnClick", function()
        controller:Close()
    end)

    -- What the game does not use goes on to the player's own key bindings. In combat the client refuses
    -- to be told, and then the window is about to go.
    frame:EnableKeyboard(true)
    frame:SetScript("OnKeyDown", function(_, key)
        if InCombatLockdown() then return end
        -- With Shift, Ctrl or Alt it is a binding of the player's own.
        frame:SetPropagateKeyboardInput(IsModifierKeyDown() or not controller:Key(key))
    end)
    frame:SetScript("OnUpdate", function(_, elapsed)
        controller:Tick(elapsed)
    end)

    self.board = CreateFrame("Frame", nil, frame)
    self.board:SetPoint("TOPLEFT", MARGIN, -TOP)
    self.board:SetSize(Maze.WIDTH * CELL, Maze.HEIGHT * CELL)
    DrawWalls()

    self.title = Text(frame, "GameFontNormalLarge", "TOPLEFT", MARGIN, -8)
    Text(frame, "GameFontDisableSmall", "BOTTOM", 0, 10):SetText(L.KEYS)
    self.score = Text(frame, "GameFontHighlight", "TOPLEFT", MARGIN, -32)
    self.best = Text(frame, "GameFontHighlight", "TOPLEFT", MARGIN + 110, -32)
    self.lives = Text(frame, "GameFontHighlight", "TOPLEFT", MARGIN + 220, -32)
    self.level = Text(frame, "GameFontHighlight", "TOPLEFT", MARGIN + 320, -32)

    -- A layer of its own, so the message is above everyone in the maze.
    local front = CreateFrame("Frame", nil, self.board)
    front:SetAllPoints()
    self.message = Text(front, "GameFontNormalHuge", "CENTER", 0, -CELL)

    self.drops = CreateTexturePool(self.board, "ARTWORK")
    self.bigs = CreateTexturePool(self.board, "ARTWORK")
    ---@type table<number, Texture>
    self.potions = {}
    self.shield = Disc("OVERLAY", 0, CELL * 1.5, "shield")
    self.murloc = Figure("murloc")
    ---@type AddonFigure[]
    self.hunters = {}
    for i, kind in ipairs(Addon.HunterKinds) do
        self.hunters[i] = Figure(kind.key)
    end
end

---@param shown boolean
---@param controller AddonController
function WindowView:SetShown(shown, controller)
    if not self.frame then self:Build(controller) end
    self.frame:SetShown(shown)
end

---@param game AddonGame
---@param kind? "demo"|"watch"
function WindowView:ShowLevel(game, kind)
    local text = kind == "demo" and L.DEMO or L[game.difficulty]
    if kind == "watch" then text = L.WATCHING:format(game.name, text) end
    self.title:SetText(Addon.NAME .. " - " .. text)
    self.drops:ReleaseAll()
    self.bigs:ReleaseAll()
    for cell, kind in pairs(game.potions) do
        local big = kind == "o"
        local pool = big and self.bigs or self.drops
        ---@type Texture, boolean
        local potion, isNew = pool:Acquire()
        if isNew then
            local size = big and CELL * 0.6 or CELL * 0.2
            potion:SetTexture(WHITE)
            potion:SetMask(DISC)
            potion:SetSize(size, size)
            Paint(potion, big and "big" or "potion")
        end
        PutAt(potion, Maze.Position(cell))
        potion:Show()
        self.potions[cell] = potion
    end
end

---@param cell number
function WindowView:TakePotion(cell)
    local pool = Maze.Kind(cell) == "o" and self.bigs or self.drops
    pool:Release(self.potions[cell])
    self.potions[cell] = nil
end

---@param figure AddonFigure
---@param game AddonGame
---@param actor AddonActor
---@param color string
---@param alpha? number
local function DrawFigure(figure, game, actor, color, alpha)
    local x, y = game:Where(actor)
    PutAt(figure.body, x, y)
    PutAt(figure.eye, x + Maze.DX[actor.dir] * 0.22, y + Maze.DY[actor.dir] * 0.22)
    Paint(figure.body, color, alpha)
end

---@param game AddonGame
---@param best number
function WindowView:Draw(game, best)
    -- On and off by turns, for what is about to end.
    local blink = game.shield < WARNING and math.floor(game.shield * 6) % 2 == 0
    DrawFigure(self.murloc, game, game.player, "murloc")
    -- Slain, it shrinks away.
    local dying = game:State() == "dying" and math.max(1 - game.machine.time, 0.05) or 1
    self.murloc.body:SetSize(CELL * 0.9 * dying, CELL * 0.9 * dying)
    self.murloc.eye:SetShown(dying == 1)
    self.shield:SetShown(game.shield > 0 and not blink)
    PutAt(self.shield, game:Where(game.player))
    Paint(self.shield, "shield", 0.45)
    for i, hunter in ipairs(game.hunters) do
        local state = hunter.machine.name
        if state == "fleeing" then
            DrawFigure(self.hunters[i], game, hunter, blink and "warning" or "fleeing")
        elseif state == "spirit" then
            DrawFigure(self.hunters[i], game, hunter, "spirit", 0.35)
        else
            DrawFigure(self.hunters[i], game, hunter, hunter.kind.key)
        end
    end
    self.score:SetFormattedText(L.SCORE, game.score)
    self.best:SetFormattedText(L.BEST, best)
    self.lives:SetFormattedText(L.LIVES, game.lives)
    self.level:SetFormattedText(L.LEVEL, game.level)
    self.message:SetText(self.Message(game))
end
