local _, ns = ...

-- The view in the game client: a window with the maze, and everyone in it as an icon of the game in a
-- coloured ring, or as a plain coloured disc with an eye that looks where it goes, as the player likes.
-- Made when it is first shown.

---@type Addon
local Addon = ns
local L = Addon.L
---@type AddonMaze
local Maze = Addon.Maze

local CELL, MARGIN, TOP, BOTTOM = 22, 14, 54, 30
local WHITE = "Interface\\Buttons\\WHITE8X8"
-- The one of the bags and the vendors, and the older picture for a client without it.
local COIN, OLD_COIN = "coin-gold", "Interface\\MoneyFrame\\UI-GoldIcon"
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
    escape = { 1.00, 0.50, 0.10 },
    trap = { 0.20, 0.45, 0.90 },
    haste = { 1.00, 0.85, 0.15 },
    freeze = { 0.45, 0.85, 1.00 },
    blast = { 1.00, 0.35, 0.10 },
    vanish = { 0.65, 0.40, 0.95 },
    ward = { 0.95, 0.95, 0.80 },
    warrior = { 0.78, 0.61, 0.43 },
    rogue = { 1.00, 0.96, 0.41 },
    hunter = { 0.67, 0.83, 0.45 },
    mage = { 0.25, 0.78, 0.92 },
}

-- The figures' icons: a hunter has the face of its race or the icon of its class.
---@type table<string, string>
local ICONS = {
    murloc = "INV_Misc_Head_Murloc_01",
    fleeing = "Spell_Nature_Polymorph",
    big = "Spell_Holy_DivineIntervention", -- of Divine Shield
    haste = "Ability_Rogue_Sprint",
    freeze = "Spell_Frost_FrostNova",
    blast = "Spell_Fire_SelfDestruct", -- of Goblin Sapper Charge
    vanish = "Ability_Vanish",
    ward = "Spell_Holy_PowerWordShield",
    warrior = "ClassIcon_Warrior",
    rogue = "ClassIcon_Rogue",
    hunter = "ClassIcon_Hunter",
    mage = "ClassIcon_Mage",
    human1 = "Achievement_Character_Human_Male",
    human2 = "Achievement_Character_Human_Female",
    orc1 = "Achievement_Character_Orc_Male",
    orc2 = "Achievement_Character_Orc_Female",
    dwarf1 = "Achievement_Character_Dwarf_Male",
    dwarf2 = "Achievement_Character_Dwarf_Female",
    nightElf1 = "Achievement_Character_Nightelf_Male",
    nightElf2 = "Achievement_Character_Nightelf_Female",
    undead1 = "Achievement_Character_Undead_Male",
    undead2 = "Achievement_Character_Undead_Female",
    tauren1 = "Achievement_Character_Tauren_Male",
    tauren2 = "Achievement_Character_Tauren_Female",
    gnome1 = "Achievement_Character_Gnome_Male",
    gnome2 = "Achievement_Character_Gnome_Female",
    troll1 = "Achievement_Character_Troll_Male",
    troll2 = "Achievement_Character_Troll_Female",
    -- The spells against the shield.
    warriorEscape = "Ability_Warrior_ShieldWall",
    rogueEscape = "Ability_Vanish",
    hunterEscape = "Ability_Whirlwind", -- of Deterrence
    mageEscape = "Spell_Frost_Frost", -- of Ice Block
    -- The small ones.
    warriorSpell = "Ability_Warrior_Charge",
    rogueSpell = "Ability_Rogue_Sprint",
    hunterSpell = "Spell_Frost_FreezingBreath", -- of Frost Trap
    mageSpell = "Spell_Arcane_Blink",
    ogre = "Achievement_Reputation_Ogre",
    gnoll = "INV_Misc_Head_Gnoll_01",
    centaur = "INV_Misc_Head_Centaur_01",
    kobold = "INV_Misc_Head_Kobold_01",
    -- Only as atlases, by the names of Blizzard's GetRaceAtlas; the art itself is listed with -c60.
    skyborne1 = "raceicon128-skyborne-male",
    skyborne2 = "raceicon128-skyborne-female",
}
---@type table<string, true>
local IS_ATLAS = { skyborne1 = true, skyborne2 = true }
-- How much there is to see of a rogue in Vanish, and of a murloc that nobody can find.
local VANISHED, HIDDEN = 0.2, 0.4
-- An icon's own border stays out of sight.
local INSET = 0.08
-- In cells: a figure with its ring, the icon in it, and a plain disc.
local RING_SIZE, ICON_SIZE, DISC_SIZE = 1.3, 1.12, 0.9
local COIN_SIZE = 0.45
-- A small icon at a corner of a hunter, its ring, and how far they are from the hunter's middle.
local BADGE_SIZE, BADGE_RING, BADGE_AWAY = 0.6, 0.74, 0.5

local WindowView = Addon.View.New({}) --[[@as AddonWindowView]]
Addon.WindowView = WindowView
WindowView.COLORS, WindowView.CELL = COLORS, CELL
WindowView.ICONS, WindowView.RING_SIZE, WindowView.ICON_SIZE = ICONS, RING_SIZE, ICON_SIZE
WindowView.COIN_SIZE = COIN_SIZE
WindowView.BADGE_SIZE, WindowView.BADGE_RING, WindowView.BADGE_AWAY = BADGE_SIZE, BADGE_RING, BADGE_AWAY

---@param texture Texture
---@param color string a key of COLORS
---@param alpha? number
local function Paint(texture, color, alpha)
    local rgb = COLORS[color]
    texture:SetVertexColor(rgb[1], rgb[2], rgb[3], alpha or 1)
end

---Puts the middle of a texture or a text on a place in the maze.
---@param region Texture|FontString
---@param x number in cells
---@param y number
local function PutAt(region, x, y)
    region:SetPoint("CENTER", WindowView.board, "TOPLEFT", (x - 0.5) * CELL, (0.5 - y) * CELL)
end

---Cuts a texture round, for good. By a mask of its own: with SetMask the client refuses SetTexCoord.
---@param texture Texture
local function Round(texture)
    local mask = WindowView.board:CreateMaskTexture()
    mask:SetTexture(DISC, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(texture)
    texture:AddMaskTexture(mask)
end

---@param layer DrawLayer
---@param level number
---@param size number
---@param color string
---@return Texture
local function Disc(layer, level, size, color)
    local disc = WindowView.board:CreateTexture(nil, layer, nil, level)
    disc:SetTexture(WHITE)
    Round(disc)
    disc:SetSize(size, size)
    Paint(disc, color)
    return disc
end

---The atlas of a face, as this client spells it.
---@param name string a key of ICONS
---@return string? atlas nil when the client has none
local function AtlasName(name)
    local atlas = ICONS[name]
    if C_Texture.GetAtlasInfo(atlas) then return atlas end
    if C_Texture.GetAtlasInfo(atlas .. "-c60") then return atlas .. "-c60" end
end

---Puts an icon of the game in a round texture.
---@param texture Texture
---@param name string a key of ICONS
---@param mirrored? boolean
local function SetIcon(texture, name, mirrored)
    local own = Addon.Themes.Picture(name)
    if own then
        texture:SetTexture(own)
        texture:SetTexCoord(mirrored and 1 or 0, mirrored and 0 or 1, 0, 1)
        return
    end
    if IS_ATLAS[name] then
        texture:SetAtlas(AtlasName(name) --[[@as string]])
        return
    end
    texture:SetTexture("Interface\\Icons\\" .. ICONS[name])
    local left, right = INSET, 1 - INSET
    if mirrored then
        left, right = right, left
    end
    texture:SetTexCoord(left, right, INSET, 1 - INSET)
end

---@param name string a key of ICONS
---@param color? string a key of COLORS, the name without one
---@return AddonFigure
local function Figure(name, color)
    local figure = {
        body = Disc("OVERLAY", 1, CELL, color or name),
        icon = Disc("OVERLAY", 2, CELL * ICON_SIZE, "warning"),
        eye = Disc("OVERLAY", 3, CELL * 0.25, "background"),
        shows = name,
        mirrored = false,
    }
    SetIcon(figure.icon, name)
    return figure
end

---@return boolean
local function HasIcons()
    return Addon.db.profile.look ~= "discs"
end

---The icon of a hunter, in the look the player chose.
---@param hunter AddonHunter
---@return string name a key of ICONS
local function Face(hunter)
    local face = Addon.Voices.faces[hunter.number]
    local wantsClass = Addon.db.profile.look ~= "races" or IS_ATLAS[face] and not AtlasName(face)
    if Addon.Voices.hasClasses and wantsClass then return hunter.kind.key end
    return face
end

---Who a hunter is, small beside an icon that does not say so: the class at the top right, and the face at the
---top left of the sheep it is when it flees, or of its spell.
---@param hunter AddonHunter
---@param icon string the one it has now
---@param face string what it looks like when it hunts
---@return string? class a key of ICONS
---@return string? race
function WindowView.Badges(hunter, icon, face)
    if not HasIcons() then return end
    local class = hunter.kind.key
    return Addon.Voices.hasClasses and icon ~= class and class or nil, icon ~= face and face ~= class and face or nil
end

---@param color string
---@return AddonBadge
local function Badge(color)
    return {
        ring = Disc("OVERLAY", 4, CELL * BADGE_RING, color),
        icon = Disc("OVERLAY", 5, CELL * BADGE_SIZE, "warning"),
    }
end

---@param badge AddonBadge
---@param name? string a key of ICONS
---@param x number in cells
---@param y number
---@param alpha? number
local function DrawBadge(badge, name, x, y, alpha)
    badge.ring:SetShown(name ~= nil)
    badge.icon:SetShown(name ~= nil)
    if not name then return end
    if name ~= badge.shows then
        badge.shows = name
        SetIcon(badge.icon, name)
    end
    PutAt(badge.ring, x, y)
    PutAt(badge.icon, x, y)
    badge.ring:SetAlpha(alpha or 1)
    badge.icon:SetAlpha(alpha or 1)
end

---The hunter's own level at its bottom right, in gold as the level begins with which it went up; not with plain discs.
---@param figure AddonHunterFigure
---@param game AddonGame
---@param hunter AddonHunter
---@param x number in cells
---@param y number
---@param alpha? number
local function DrawLevel(figure, game, hunter, x, y, alpha)
    local hasIcons = HasIcons()
    figure.levelRing:SetShown(hasIcons)
    figure.level:SetShown(hasIcons)
    if not hasIcons then return end
    PutAt(figure.levelRing, x, y)
    PutAt(figure.level, x, y)
    figure.levelRing:SetAlpha(alpha or 1)
    figure.level:SetAlpha(alpha or 1)
    figure.level:SetFormattedText("%d", hunter.level)
    local isNew = game.leveled == hunter.number and game:State() == "ready"
    local rgb = COLORS[isNew and "big" or "warning"]
    figure.level:SetTextColor(rgb[1], rgb[2], rgb[3])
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
    -- Also when the whole interface is hidden (Alt-Z); the next frame drawn takes the keys again.
    frame:SetScript("OnHide", function()
        self:HoldKeys(false)
    end)

    self.board = CreateFrame("Frame", nil, frame)
    self.board:SetPoint("TOPLEFT", MARGIN, -TOP)
    self.board:SetSize(Maze.WIDTH * CELL, Maze.HEIGHT * CELL)
    Addon.Boards.Draw(self.board)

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
    self.shield = Disc("OVERLAY", 0, CELL * 1.7, "shield")
    self.murloc, self.power, self.trap = Figure("murloc"), Figure("haste"), Figure("hunterSpell", "trap")
    ---@type AddonHunterFigure[]
    self.hunters = {}
    for i, kind in ipairs(Addon.HunterKinds) do
        local hunter = Figure(kind.key) --[[@as AddonHunterFigure]]
        hunter.class, hunter.race, hunter.spell = Badge(kind.key), Badge(kind.key), Badge("escape")
        hunter.levelRing = Disc("OVERLAY", 4, CELL * BADGE_RING, "background")
        hunter.level = self.board:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
        hunter.level:SetDrawLayer("OVERLAY", 6)
        self.hunters[i] = hunter
    end
end

---Takes the keys the game is played with off the character, or gives them back. To keep them from going on
---(OnKeyDown) does not always stop the character. Not in combat, when the client allows neither; the window
---goes just before that.
---@param held boolean
function WindowView:HoldKeys(held)
    if held == self.held then return end
    self.held = held
    if not held then
        ClearOverrideBindings(self.frame)
        return
    end
    for key in pairs(Addon.Controller.DIRECTIONS) do
        SetOverrideBinding(self.frame, true, key, "")
    end
    SetOverrideBinding(self.frame, true, "P", "")
    SetOverrideBinding(self.frame, true, "TAB", "")
end

---@param shown boolean
---@param controller AddonController
function WindowView:SetShown(shown, controller)
    if not self.frame then self:Build(controller) end
    self.frame:SetShown(shown)
end

---A big potion, in the look the player chose.
---@param potion Texture
local function ShowBig(potion)
    local hasIcons = HasIcons()
    local size = CELL * (hasIcons and 0.95 or 0.6)
    potion:SetSize(size, size)
    Paint(potion, hasIcons and "warning" or "big")
    if hasIcons then
        SetIcon(potion, "big")
    else
        potion:SetTexture(WHITE)
    end
end

---A small one: a gold coin, or a plain disc.
---@param potion Texture
local function ShowSmall(potion)
    local hasIcons = HasIcons()
    local size = CELL * (hasIcons and COIN_SIZE or 0.2)
    potion:SetSize(size, size)
    Paint(potion, hasIcons and "warning" or "potion")
    if hasIcons and C_Texture.GetAtlasInfo(COIN) then
        potion:SetAtlas(COIN)
    else
        potion:SetTexture(hasIcons and OLD_COIN or WHITE)
        potion:SetTexCoord(0, 1, 0, 1)
    end
end

---The player chose another look or board, or is someone else.
function WindowView:ApplyLook()
    if not self.frame then return end
    Addon.Voices.Recast()
    -- The same names can be other pictures now.
    self.murloc.shows = nil
    for _, hunter in ipairs(self.hunters) do
        hunter.shows, hunter.class.shows, hunter.race.shows = nil, nil, nil
    end
    Addon.Boards.Draw(self.board)
    for cell, potion in pairs(self.potions) do
        local Show = Maze.Kind(cell) == "o" and ShowBig or ShowSmall
        Show(potion)
    end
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
            potion:SetTexture(WHITE)
            Round(potion)
        end
        local Show = big and ShowBig or ShowSmall
        Show(potion)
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

---@param event AddonGameEvent
---@param which? number
function WindowView:OnEvent(event, which)
    if event == "level" then Addon.Voices.Cast(Addon.Random) end
    Addon.Voices.Play(event, which)
end

---@param figure AddonFigure
---@param game AddonGame
---@param actor AddonActor
---@param color string of the disc, or of the ring around the icon
---@param icon string a key of ICONS
---@param size number 1 for its whole size
---@param alpha? number
local function DrawFigure(figure, game, actor, color, icon, size, alpha)
    local hasIcons = HasIcons()
    local x, y = game:Where(actor)
    PutAt(figure.body, x, y)
    Paint(figure.body, color, alpha)
    local bodySize = CELL * size * (hasIcons and RING_SIZE or DISC_SIZE)
    figure.body:SetSize(bodySize, bodySize)
    figure.icon:SetShown(hasIcons)
    figure.eye:SetShown(not hasIcons and size == 1)
    if not hasIcons then
        PutAt(figure.eye, x + Maze.DX[actor.dir] * 0.22, y + Maze.DY[actor.dir] * 0.22)
        return
    end
    PutAt(figure.icon, x, y)
    figure.icon:SetSize(CELL * size * ICON_SIZE, CELL * size * ICON_SIZE)
    figure.icon:SetAlpha(alpha or 1)
    figure.icon:SetDesaturated(alpha ~= nil)
    -- The murloc's icon looks right; up and down it stays as it was. The others have no left or right.
    local mirrored = figure.mirrored
    if figure == WindowView.murloc and Maze.DX[actor.dir] ~= 0 then mirrored = actor.dir == Maze.LEFT end
    if icon ~= figure.shows or mirrored ~= figure.mirrored then
        figure.shows, figure.mirrored = icon, mirrored
        SetIcon(figure.icon, icon, mirrored)
    end
end

---The power or the trap that lies in the maze, which blinks before it goes.
---@param figure AddonFigure
---@param game AddonGame
---@param thing? AddonPower|AddonTrap
---@param color? string
---@param icon? string
local function DrawLying(figure, game, thing, color, icon)
    local isShown = thing ~= nil and (thing.time > WARNING or math.floor(thing.time * 6) % 2 == 1)
    figure.body:SetShown(isShown)
    figure.icon:SetShown(isShown)
    figure.eye:Hide()
    if thing and color and icon and isShown then DrawFigure(figure, game, thing, color, icon, 0.85) end
end

---@param game AddonGame
---@param best number
function WindowView:Draw(game, best)
    -- While it is paused or over, the player can walk on.
    self:HoldKeys(not game.paused and game:State() ~= "over")
    -- On and off by turns, for what is about to end.
    local blink = game.shield < WARNING and math.floor(game.shield * 6) % 2 == 0
    -- Slain, it shrinks away.
    local dying = game:State() == "dying" and math.max(1 - game.machine.time, 0.05) or 1
    -- The cow is a king as long as the shield works.
    local player = game.shield > 0 and Addon.Themes.Get() and "king" or "murloc"
    local ring = game.slowed > 0 and "freeze" or game.haste > 0 and "haste" or "murloc"
    DrawFigure(self.murloc, game, game.player, ring, player, dying, game.vanish > 0 and HIDDEN or nil)
    self.shield:SetShown(game.shield > 0 and not blink or game.shield <= 0 and game.ward)
    PutAt(self.shield, game:Where(game.player))
    Paint(self.shield, game.shield > 0 and "shield" or "ward", 0.45)
    local power = game.power
    DrawLying(self.power, game, power, power and power.kind, power and power.kind)
    DrawLying(self.trap, game, game.trap, "trap", "hunterSpell")
    for i, hunter in ipairs(game.hunters) do
        local state = hunter.machine.name
        local figure, face, color, alpha = self.hunters[i], Face(hunter), hunter.kind.key, nil
        local icon = face
        if state == "fleeing" then
            icon, color = "fleeing", blink and "warning" or "fleeing"
        elseif state == "spirit" then
            color, alpha = "spirit", 0.35
        elseif state == "escape" then
            icon, color = hunter.kind.key .. "Escape", "escape"
            alpha = hunter.kind.key == "rogue" and VANISHED or nil
        end
        if game.freeze > 0 and state ~= "spirit" then color = "freeze" end
        DrawFigure(figure, game, hunter, color, icon, 1, alpha)
        local x, y = game:Where(hunter)
        local class, race = WindowView.Badges(hunter, icon, face)
        DrawBadge(figure.class, class, x + BADGE_AWAY, y - BADGE_AWAY, alpha)
        DrawBadge(figure.race, race, x - BADGE_AWAY, y - BADGE_AWAY, alpha)
        local spell = hunter.casting > 0 and HasIcons() and hunter.kind.key .. "Spell" or nil
        DrawBadge(figure.spell, spell, x - BADGE_AWAY, y + BADGE_AWAY)
        DrawLevel(figure, game, hunter, x + BADGE_AWAY, y + BADGE_AWAY, alpha)
    end
    self.score:SetFormattedText(L.SCORE, game.score)
    self.best:SetFormattedText(L.BEST, best)
    self.lives:SetFormattedText(L.LIVES, game.lives)
    self.level:SetFormattedText(L.LEVEL, game.level)
    self.message:SetText(self.Message(game))
    Addon.Voices.Watch(game)
end
