--@debug@
local _, ns = ...

-- Tests that run in the game, through WoWUnit (an addon of its own: install it to run them). They
-- check what only the real client can say and the busted specs' test client assumes: that the calls
-- exist and what they return. tests/ingame_spec.lua runs the same tests on the test client.

local Unit = WoWUnit
if not Unit then return end

---@type Addon
local Addon = ns
local AreEqual, Exists = Unit.AreEqual, Unit.Exists
local Tests = Unit(Addon.NAME, "PLAYER_LOGIN")

-- A failed check ends its test, and Exists does not say of what. So names are looked up as a list, and
-- a test compares all that are missing with "" at once.

---Adds the globals the client does not have to the missing ones.
---@param missing string[]
---@param names string[] with dots for what is in a table: C_Timer.After
local function LookUp(missing, names)
    for _, name in ipairs(names) do
        local value = _G --[[@as WoWUnitValue]]
        for key in name:gmatch("[^.]+") do
            value = (type(value) == "table" and value[key] or nil) --[[@as WoWUnitValue]]
        end
        if not value then missing[#missing + 1] = name end
    end
end

function Tests:CallsExist()
    local missing = {}
    LookUp(missing, {
        "C_Timer.After",
        "C_AddOns.GetAddOnMetadata",
        "Settings.RegisterAddOnCategory",
        "Screenshot",
        "CreateTexturePool",
        "InCombatLockdown",
        "SetOverrideBinding",
        "ClearOverrideBindings",
        "C_ChatInfo.SendChatMessage",
        "C_ChatInfo.InChatMessagingLockdown",
        "LE_PARTY_CATEGORY_INSTANCE",
        "IsInGuild",
        "GetGuildInfo",
        "C_ChatInfo.SendAddonMessage",
        "UnitName",
        "PlaySound",
        "PlaySoundFile",
        "GetRealmName",
        "IsInGroup",
        "IsInRaid",
    })
    -- Methods of frames and textures the window needs.
    local frame = CreateFrame("Frame")
    frame:Hide()
    for _, name in ipairs({ "SetPropagateKeyboardInput", "EnableKeyboard", "CreateMaskTexture" }) do
        if not frame[name] then missing[#missing + 1] = name end
    end
    if not frame:CreateTexture().AddMaskTexture then missing[#missing + 1] = "AddMaskTexture" end
    AreEqual("", table.concat(missing, ", "))
end

-- The Skyborne's faces, which only have an atlas; under neither name they show their class's icon.
function Tests:SkyborneHaveFaces()
    for _, sex in ipairs({ "male", "female" }) do
        local atlas = "raceicon128-skyborne-" .. sex
        Exists(C_Texture.GetAtlasInfo(atlas) or C_Texture.GetAtlasInfo(atlas .. "-c60"))
    end
end

-- A sound kit the client does not know plays nothing and says nothing of it: PlaySound returns nil.
function Tests:SoundsExist()
    -- With the sound off nothing would play.
    if GetCVar("Sound_EnableAllSound") ~= "1" or GetCVar("Sound_EnableSFX") ~= "1" then return end
    local missing = {}
    for race, voices in pairs(Addon.Voices.RACES) do
        for _, voice in ipairs(voices) do
            for _, kit in pairs(voice) do
                local plays, handle = PlaySound(kit)
                if plays and handle then
                    StopSound(handle)
                else
                    missing[#missing + 1] = race .. " " .. kit
                end
            end
        end
    end
    AreEqual("", table.concat(missing, ", "))
end

function Tests:SavedDataIsLoaded()
    Exists(Addon.db)
    AreEqual(Addon.db.sv, _G[Addon.Global("DB")])
end

-- The character stands still while the murloc moves, and has its keys back after.
function Tests:KeysAreOnlyTheGames()
    if InCombatLockdown() then return end
    local controller, own = Addon.controller, GetBindingAction("W", true)
    Unit.Replace(Addon.db.profile, "sounds", false)
    controller:Open()
    local during = GetBindingAction("W", true)
    controller:Close()
    controller.game = nil
    AreEqual("", during)
    AreEqual(own, GetBindingAction("W", true))
end

-- The window on real frames: every potion has a texture of its own in its place, and a drunk one goes.
function Tests:WindowShowsTheMaze()
    if InCombatLockdown() then return end
    local controller, view, Maze = Addon.controller, Addon.WindowView, Addon.Maze
    -- Without the cry a level begins with, as WoWUnit runs this five times at every login and reload. It puts
    -- the option back after the test.
    Unit.Replace(Addon.db.profile, "sounds", false)
    controller:Open()
    AreEqual(Maze.count.potion, view.drops:GetNumActive())
    AreEqual(Maze.count.big, view.bigs:GetNumActive())
    local x, y = view.potions[Maze.Index(3, 2)]:GetCenter()
    local left, top = view.board:GetLeft(), view.board:GetTop()
    AreEqual(2, math.floor((x - left) / view.CELL))
    AreEqual(1, math.floor((top - y) / view.CELL))
    view:TakePotion(Maze.Index(3, 2))
    AreEqual(Maze.count.potion - 1, view.drops:GetNumActive())
    controller:Close()
    controller.game = nil
end
--@end-debug@
