-- Telling others in chat about a cleared level (Core\Tell.lua).

---Clears a level, with the choice of whom to tell.
---@param client table
---@param tell? string
---@return table[] said chat type and message of each
local function clear(client, tell)
    client:login()
    if tell then client.Addon.db.profile.tell = tell end
    client:slash("")
    local game = client.Addon.controller.game
    game.score = 1760
    game.machine:Go("cleared")
    return client.said
end

describe("telling about a cleared level", function()
    it("is off until the player chooses whom to tell", function()
        local client = NewClient()
        client.guild, client.group = true, "party"
        assert.are.same({}, clear(client))
        assert.are.equal("nobody", client.Addon.db.profile.tell)
    end)

    it("says the level, the difficulty and the points", function()
        local client = NewClient()
        client.guild = true
        local said = clear(client, "guild")
        assert.are.equal(1, #said)
        assert.are.equal("GUILD", said[1][1])
        for _, part in ipairs({ "level 1", client.Addon.NAME, "Normal", "1760" }) do
            assert.is_truthy(said[1][2]:find(part, 1, true), part)
        end
    end)

    it("goes to the kind of group the player is in", function()
        for group, chatType in pairs({ party = "PARTY", raid = "RAID", instance = "INSTANCE_CHAT" }) do
            local client = NewClient()
            client.group = group
            assert.are.equal(chatType, clear(client, "group")[1][1])
        end
    end)

    it("can be an emote, which begins with the character's name", function()
        local client = NewClient()
        local said = clear(client, "emote")
        assert.are.equal("EMOTE", said[1][1])
        assert.is_truthy(said[1][2]:find("^has cleared level 1"))
    end)

    it("says nothing without a guild or group, or while the client keeps chat locked", function()
        assert.are.same({}, clear(NewClient(), "guild"))
        assert.are.same({}, clear(NewClient(), "group"))
        local client = NewClient()
        client.chatLocked = true
        assert.are.same({}, clear(client, "emote"))
        assert.are.same({}, client.errors)
    end)

    it("says nothing about a demo", function()
        local client = NewClient():login()
        client.Addon.db.profile.tell = "emote"
        client:slash("demo")
        client.Addon.controller.game.machine:Go("cleared")
        assert.are.same({}, client.said)
    end)

    it("is a choice in the options", function()
        local client = NewClient():login()
        local option = client.Addon:GetOptionsTable().args.general.args.tell
        assert.are.equal("nobody", option.get())
        assert.are.same({ "nobody", "guild", "group", "emote" }, option.sorting)
        for _, key in ipairs(option.sorting) do
            assert.is_string(option.values[key])
        end
        option.set(nil, "emote")
        assert.are.equal("emote", client.Addon.db.profile.tell)
    end)
end)
