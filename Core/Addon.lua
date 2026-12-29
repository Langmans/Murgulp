local addonName, ns = ...

-- The addon object and its saved data. The addon object is the namespace the client hands every
-- file (`Addon`), and other addons reach it through AceAddon. Every name the game and other addons
-- see is made from the folder's name, NAME (README > Renaming).

---@type Addon
local Addon = LibStub("AceAddon-3.0"):NewAddon(ns, addonName, "AceComm-3.0", "AceConsole-3.0", "AceEvent-3.0")
local L = LibStub("AceLocale-3.0"):GetLocale(addonName)
Addon.L = L

-- The folder's name; the slash command is NAME in lower case, plus SLASH_ALIAS.
Addon.NAME = addonName
Addon.SLASH_ALIAS = "gulp"

-- Classic Era; else WoW: Forever.
Addon.isEra = WOW_PROJECT_ID == WOW_PROJECT_CLASSIC

---@param n number
---@return number a whole number from 1 to n
function Addon.Random(n)
    return math.random(n)
end

---A global name of the addon's own (a frame's, the saved variables'), NAME first.
---@param suffix string
---@return string
function Addon.Global(suffix)
    return addonName .. suffix
end

-- The saved data: the settings per profile, what is the same for every character in global.
local DEFAULTS = {
    ---@type AddonProfile
    profile = {
        difficulty = "normal",
        theme = "murloc",
        look = "races",
        board = "blackfathom",
        foes = "adventurers",
        sounds = true,
        tell = "nobody",
        share = true,
    },
    ---@type AddonGlobal
    global = { bestScores = { easy = 0, normal = 0, nospells = 0, hard = 0 }, guilds = {} },
    -- Of the character, as a recorded game is worth nothing under another name.
    ---@type AddonChar
    char = { records = {} },
}

function Addon:OnInitialize()
    self.db = LibStub("AceDB-3.0"):New(Addon.Global("DB"), DEFAULTS, true) --[[@as AddonDB]]
    local profile = self.db.profile --[[@as AddonProfile]]
    ---@type AddonStore
    local store = {
        name = UnitName("player"),
        bestScores = self.db.global.bestScores,
        records = self.db.char.records,
    }
    self.controller = Addon.Controller.New(Addon.WindowView, store, Addon.Random, profile.difficulty)
    self.controller.OnCleared = Addon.TellCleared
    self.controller.OnRecord = Addon.Guild.Offer
    self:RegisterComm(Addon.NAME, "OnGuildMessage")
    -- After the controller: the page of scores asks it whose they are.
    self:SetupCommands()
    self:SetupOptions()
    self:RegisterEvent("PLAYER_REGEN_DISABLED")
    self.db.RegisterCallback(self, "OnDatabaseShutdown")
    for _, event in ipairs({ "OnProfileChanged", "OnProfileCopied", "OnProfileReset" }) do
        self.db.RegisterCallback(self, event, "ApplyProfile")
    end
end

function Addon:OnEnable()
    Addon.Guild.Hello()
end

---Hands the settings of the profile to the game.
function Addon:ApplyProfile()
    local profile = self.db.profile --[[@as AddonProfile]]
    self.controller:SetDifficulty(profile.difficulty)
    Addon.WindowView:ApplyLook()
end

---A logout or reload, before AceDB takes its defaults out: a game may still be going on.
function Addon:OnDatabaseShutdown()
    self.controller:KeepBest()
end

---A fight: the game is put away, so the keys are the character's again.
function Addon:PLAYER_REGEN_DISABLED()
    if not self.controller.shown then return end
    self.controller:Close()
    self:Print(L.FIGHT:format("/" .. Addon.SLASH_ALIAS))
end

---Whether the window may open: not in combat, when the game client guards the keyboard.
---@return boolean
local function MayOpen()
    if InCombatLockdown() then
        Addon:Print(L.NOT_IN_COMBAT)
        return false
    end
    return true
end

---Shows the game, or puts it away.
function Addon:TogglePlay()
    if self.controller.shown then
        self.controller:Close()
    elseif MayOpen() then
        self.controller:Open()
    end
end

---Shows a recorded game.
---@param name string whose it is
---@param replay string
function Addon:Watch(name, replay)
    if MayOpen() then self.controller:StartDemo({ name = name, replay = replay }) end
end

---Starts the demo, or puts it away.
function Addon:ToggleDemo()
    if self.controller.demo then
        self.controller:Close()
    elseif MayOpen() then
        self.controller:StartDemo()
    end
end
