-- The guild's best scores (Core\Guild.lua): what goes over the wire, and that a score only counts when
-- its game comes out the same.

---A character in the guild, logged in and past its hello.
local function member(player, opts)
    opts = opts or {}
    opts.player = player
    local client = NewClient(opts)
    client.guild = true
    client:login()
    client:advance(40)
    return client
end

---Plays a game by the bot as the player's own, and keeps it.
---@return table record
local function play(client, seconds)
    local Addon = client.Addon
    local controller = Addon.controller
    controller:Open()
    for _ = 1, seconds * 20 do
        if controller.game:State() == "over" then break end
        controller.game:Turn(Addon.Bot.Steer(controller.game) or 1)
        controller:Tick(0.05)
    end
    controller:Close()
    return Addon.db.char.records.normal
end

---Everything sent since the last call.
local function take(client)
    local wire = client.wire
    client.wire = {}
    return wire
end

local function asText(wire)
    local texts = {}
    for i, sent in ipairs(wire) do
        texts[i] = sent[2]
    end
    return table.concat(texts, "\n")
end

---Ruben's record as Ruben's client sends it when Aldo asks.
---@return table record, table[] offer, table[] answer
local function fromRuben(seconds)
    local ruben = member("Ruben")
    take(ruben)
    local record = play(ruben, seconds or 40)
    ruben:advance(40)
    local offer = take(ruben)
    ruben:hear({ { TOC_NAME, "G:4:Ruben:normal" } }, "Aldo")
    ruben:advance(20)
    return record, offer, take(ruben)
end

local function rows(client)
    return client.Addon.Guild.Rows("normal")
end

describe("the guild's scores", function()
    it("begin with a hello, and an answer to that of another", function()
        local client = member("Aldo")
        assert.are.equal("H:4:0:0:0:0", asText(take(client)))
        client:hear({ { TOC_NAME, "H:4:0:0:0:0" }, { TOC_NAME, "H:4:0:0:0:0" } }, "Ruben")
        client:advance(30)
        assert.are.equal("O:4:0:0:0:0", asText(take(client)))
        client:hear({ { TOC_NAME, "O:4:0:0:0:0" } }, "Ruben")
        client:advance(30)
        assert.are.equal("", asText(take(client)))
    end)

    it("reach another client, which plays the game over before it counts", function()
        local record, offer, answer = fromRuben()
        assert.are.equal("O:4:0:" .. record.score .. ":0:0", asText(offer))
        assert.is_true(#answer >= 1)
        local aldo = member("Aldo")
        take(aldo)
        aldo:hear(offer, "Ruben")
        aldo:advance(10)
        assert.are.equal("G:4:Ruben:normal", asText(take(aldo)))
        aldo:hear(answer, "Ruben")
        assert.are.same({}, rows(aldo))
        aldo:advance(60)
        local row = rows(aldo)[1]
        assert.are.same({ "Ruben", record.score, record.level }, { row.name, row.score, row.level })
        assert.are.equal(record.replay, row.replay)
        -- Known now: the same offer asks for nothing.
        take(aldo)
        aldo:hear(offer, "Ruben")
        aldo:advance(10)
        assert.are.equal("", asText(take(aldo)))
        assert.are.same({}, aldo.errors)
    end)

    it("come back after a reload, with the own record between them", function()
        local _, _, answer = fromRuben()
        local aldo = member("Aldo")
        aldo:hear(answer, "Ruben")
        aldo:advance(60)
        play(aldo, 5)
        aldo:logout()
        local again = member("Aldo", { saved = Saved() })
        local list = rows(again)
        assert.are.equal(2, #list)
        assert.is_true(list[1].score >= list[2].score)
        local names = { [list[1].name] = true, [list[2].name] = true }
        assert.are.same({ Aldo = true, Ruben = true }, names)
    end)

    it("do not take a score that is not the game's", function()
        local record, _, answer = fromRuben()
        local aldo = member("Aldo")
        take(aldo)
        answer[1][2] = answer[1][2]:gsub("R:4:" .. record.score, "R:4:" .. record.score + 5000)
        aldo:hear(answer, "Ruben")
        aldo:advance(60)
        assert.are.same({}, rows(aldo))
        -- Nor ask for it again.
        aldo:hear({ { TOC_NAME, "O:4:0:" .. record.score + 5000 .. ":0" } }, "Ruben")
        aldo:advance(10)
        assert.are.equal("", asText(take(aldo)))
    end)

    it("do not take the game of someone else", function()
        local _, _, answer = fromRuben(240)
        local aldo = member("Aldo")
        aldo:hear(answer, "Thief")
        aldo:advance(120)
        assert.are.same({}, rows(aldo))
    end)

    it("do not take nonsense", function()
        local aldo = member("Aldo")
        take(aldo)
        for _, text in ipairs({
            "",
            "X",
            "H:4",
            "O:1:0:9999:0", -- other rules
            "G:4:Ruben:normal", -- not of me
            "G:4:Aldo:nightmare",
            "G:4:Aldo:normal", -- I have none
            "R:4:500:",
            "R:4:500:normal,1,10",
            "R:4:500:nightmare,1,10,",
            "R:4:500:normal,1,99999999,",
            "R:4:500:normal,1,10,",
        }) do
            aldo:hear({ { TOC_NAME, text } }, "Ruben")
        end
        -- Its own words come back from the guild too.
        aldo:hear({ { TOC_NAME, "O:4:0:9999:0" } }, "Aldo")
        aldo:fire("CHAT_MSG_ADDON", TOC_NAME, "O:4:0:9999:0", "WHISPER", "Ruben-Doomhowl")
        aldo:advance(30)
        assert.are.equal("", asText(take(aldo)))
        assert.are.same({}, rows(aldo))
        assert.are.same({}, aldo.errors)
    end)

    it("have Hard without spells last, as an older version says and knows only three", function()
        local aldo = member("Aldo")
        take(aldo)
        aldo:hear({ { TOC_NAME, "O:4:0:0:700" } }, "Ruben")
        assert.are.equal("G:4:Ruben:hard", asText(take(aldo)))
        aldo:hear({ { TOC_NAME, "O:4:0:0:0:900:950" } }, "Ruben")
        assert.are.equal("G:4:Ruben:nospells", asText(take(aldo)))
    end)

    it("wait while the client keeps chat locked, and the checking waits for the end of a fight", function()
        local _, _, answer = fromRuben()
        local aldo = member("Aldo")
        take(aldo)
        aldo.chatLocked = true
        play(aldo, 5)
        aldo:advance(40)
        assert.are.equal("", asText(take(aldo)))
        aldo.chatLocked = false
        aldo:advance(90)
        assert.is_truthy(asText(take(aldo)):find("^O:4:0:%d+:0:0$"))
        aldo.inCombat = true
        aldo:hear(answer, "Ruben")
        aldo:advance(60)
        assert.are.equal(1, #rows(aldo))
        aldo.inCombat = false
        aldo:advance(60)
        assert.are.equal(2, #rows(aldo))
    end)

    it("are in order, by name when they are the same", function()
        local aldo = member("Aldo")
        local function record(score)
            return { normal = { score = score, level = 1, rules = 4, replay = "" } }
        end
        aldo.Addon.db.global.guilds["Murlocs United-Doomhowl"] = {
            Zed = record(50),
            Bob = record(50),
            Cat = record(70),
            Old = { normal = { score = 90, level = 1, rules = 1 } },
        }
        local names = {}
        for i, row in ipairs(rows(aldo)) do
            names[i] = row.name
        end
        assert.are.same({ "Cat", "Bob", "Zed" }, names)
    end)

    it("stay away without a guild, or switched off", function()
        local client = NewClient():login()
        client:advance(40)
        play(client, 5)
        client:advance(40)
        assert.are.same({}, client.wire)
        assert.are.equal(1, #rows(client))

        local aldo = member("Aldo")
        take(aldo)
        aldo.Addon.db.profile.share = false
        aldo:hear({ { TOC_NAME, "H:4:0:9999:0" } }, "Ruben")
        aldo:advance(40)
        assert.are.same({}, aldo.wire)
    end)
end)

describe("the page of scores", function()
    local function page(client)
        return client.Addon:GetOptionsTable().args.scores.args
    end

    it("lists the scores per difficulty, each to be watched", function()
        local record, _, answer = fromRuben()
        local aldo = member("Aldo")
        assert.is_truthy(page(aldo).normal.args.none)
        aldo:hear(answer, "Ruben")
        aldo:advance(60)
        local group = page(aldo).normal.args
        assert.is_nil(group.none)
        local line = group.row1.name
        for _, part in ipairs({ "1.", "Ruben", tostring(record.score) }) do
            assert.is_truthy(line:find(part, 1, true), part)
        end
        group.watch1.func()
        local controller = aldo.Addon.controller
        assert.is_true(controller.demo)
        assert.are.equal("Ruben", controller.game.name)
        assert.is_truthy(aldo.Addon.WindowView.title:GetText():find("Ruben", 1, true))
        aldo.inCombat = true
        aldo:fire("PLAYER_REGEN_DISABLED")
        group.watch1.func()
        assert.is_false(controller.shown)
    end)

    it("has the switch, which says hello when it goes on", function()
        local aldo = member("Aldo")
        take(aldo)
        local share = page(aldo).share
        assert.is_true(share.get())
        share.set(nil, false)
        aldo:advance(40)
        assert.are.same({}, aldo.wire)
        share.set(nil, true)
        aldo:advance(40)
        assert.are.equal("H:4:0:0:0:0", asText(aldo.wire))
    end)

    it("opens with its command", function()
        local client = NewClient():login()
        client:slash("scores")
        local dialog = LibStub("AceConfigDialog-3.0")
        assert.is_table(dialog.OpenFrames[TOC_NAME])
        assert.are.equal("scores", dialog:GetStatusTable(TOC_NAME).groups.selected)
        client:slash("scores")
        assert.is_table(dialog.OpenFrames[TOC_NAME])
    end)
end)
