local _, ns = ...

-- Tells others in chat about a cleared level, when the player chose whom: nobody at first.

---@type Addon
local Addon = ns
local L = Addon.L

-- In the order to choose from.
---@type AddonTell[]
Addon.TELL_ORDER = { "nobody", "guild", "group", "emote" }

---The chat to tell each in: nil when there is nobody there now.
---@type table<AddonTell, fun(): string?>
local CHATS = {
    nobody = function() end,
    guild = function()
        return IsInGuild() and "GUILD" or nil
    end,
    group = function()
        if IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
        if IsInRaid() then return "RAID" end
        return IsInGroup() and "PARTY" or nil
    end,
    emote = function()
        return "EMOTE"
    end,
}

---The controller calls it for the player's own games, never for a demo.
---@param game AddonGame
function Addon.TellCleared(game)
    local chat = CHATS[Addon.db.profile.tell]()
    if not chat or C_ChatInfo.InChatMessagingLockdown() then return end
    -- An emote begins with the character's name.
    local text = chat == "EMOTE" and L.TELL_EMOTE or L.TELL_CHAT
    C_ChatInfo.SendChatMessage(text:format(game.level, Addon.NAME, L[game.difficulty], game.score), chat)
end
