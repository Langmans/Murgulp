-- What is around the game's rules: the view interface, the controller, the window, and the text view that
-- plays outside the game client (tools\).

---A view that keeps every call.
local function recorder(Addon)
    local calls = {}
    local view = Addon.View.New({ calls = calls })
    for _, name in ipairs({ "SetShown", "ShowLevel", "TakePotion", "OnEvent", "Draw" }) do
        view[name] = function(_, value)
            calls[#calls + 1] = { name, value }
        end
    end
    function view.count(name, value)
        local n = 0
        for _, call in ipairs(calls) do
            if call[1] == name and (value == nil or call[2] == value) then n = n + 1 end
        end
        return n
    end
    return view
end

---@return table controller, table view, table store
local function opened()
    local Addon = NewClient():login().Addon
    local view, store =
        recorder(Addon), { name = "Ruben", bestScores = { easy = 0, normal = 70, hard = 0 }, records = {} }
    local controller = Addon.Controller.New(view, store, function()
        return 1
    end, "normal")
    controller:Open()
    return controller, view, store
end

---@param controller table
---@param seconds number
local function run(controller, seconds)
    for _ = 1, seconds * 20 do
        controller:Tick(0.05)
    end
end

describe("a view", function()
    it("may leave out whatever it does not show", function()
        local Addon = NewClient():login().Addon
        local controller = Addon.Controller.New(
            Addon.View.New({}),
            { name = "Ruben", bestScores = { normal = 0 }, records = {} },
            math.random,
            "normal"
        )
        controller:Open()
        controller:Key("LEFT")
        run(controller, 3)
        controller:Close()
        assert.is_true(controller.game.score > 0)
    end)

    it("says what is going on", function()
        local controller, view = opened()
        local game, L = controller.game, NewClient():login().Addon.L
        assert.are.equal(L.READY, view.Message(game))
        game.machine:Go("playing")
        assert.are.equal("", view.Message(game))
        game.machine:Go("cleared")
        assert.are.equal("All gone! Level 2...", view.Message(game))
        game.paused = true
        assert.are.equal(L.PAUSED, view.Message(game))
        game.machine:Go("over")
        assert.are.equal(L.OVER, view.Message(game))
    end)
end)

describe("the controller", function()
    it("hands the view the level, the potions drunk and every event", function()
        local controller, view = opened()
        assert.are.equal(1, view.count("SetShown", true))
        assert.are.equal(1, view.count("ShowLevel"))
        assert.are.equal(1, view.count("OnEvent", "level"))
        assert.is_true(controller:Key("LEFT"))
        run(controller, 2.1)
        assert.is_true(controller:Key("A"))
        run(controller, 0.3)
        local Maze = controller.game.Maze
        assert.are.equal(1, view.count("TakePotion", Maze.START - 1))
        assert.is_true(view.count("OnEvent", "potion") >= 1)
    end)

    it("leaves the keys it does not use, and those to move while paused", function()
        local controller = opened()
        assert.is_false(controller:Key("ENTER"))
        assert.is_true(controller:Key("P"))
        assert.is_true(controller.game.paused)
        assert.is_false(controller:Key("W"))
        assert.is_true(controller:Key("P"))
        assert.is_false(controller.game.paused)
        assert.is_true(controller:Key("W"))
    end)

    it("puts the game away paused, and brings the same one back", function()
        local controller, view = opened()
        local game = controller.game
        assert.is_true(controller:Key("ESCAPE"))
        assert.is_false(controller.shown)
        assert.are.equal(1, view.count("SetShown", false))
        controller:Open()
        assert.are.equal(game, controller.game)
        assert.is_true(game.paused)
    end)

    it("keeps the best score, and starts a new game after the last life", function()
        local controller, _, store = opened()
        local game = controller.game
        game.score = 30
        controller:Close()
        assert.are.equal(70, store.bestScores.normal)
        game.score = 500
        game.machine:Go("over")
        assert.are.equal(500, store.bestScores.normal)
        assert.is_false(controller:Key("W"))
        controller:Key("P")
        assert.are_not.equal(game, controller.game)
        assert.are.equal(0, controller.game.score)
    end)

    it("starts a new game, paused, when the difficulty changes, with a best score of its own", function()
        local controller, _, store = opened()
        local game = controller.game
        game.score = 500
        controller:SetDifficulty("normal")
        assert.are.equal(game, controller.game)
        controller:SetDifficulty("hard")
        assert.are.equal(500, store.bestScores.normal)
        assert.are.equal("hard", controller.game.difficulty)
        assert.is_true(controller.game.paused)
        controller.game.score = 20
        controller:Close()
        assert.are.same({ easy = 0, normal = 500, hard = 20 }, store.bestScores)
        -- Put away: the new game comes when it opens.
        controller:SetDifficulty("easy")
        assert.is_nil(controller.game)
        controller:Open()
        assert.are.equal("easy", controller.game.difficulty)
        assert.is_false(controller.game.paused)
    end)
end)

describe("the best game", function()
    it("is kept as text with its score, per difficulty", function()
        local controller, _, store = opened()
        local told = 0
        controller.OnRecord = function()
            told = told + 1
        end
        controller:Key("LEFT")
        run(controller, 6)
        controller:Close()
        local record, game = store.records.normal, controller.game
        assert.are.equal(game.score, record.score)
        assert.are.equal(controller.game.level, record.level)
        assert.is_true(record.score > 0)
        assert.are.equal(1, told)
        controller:KeepBest()
        assert.are.equal(1, told)
        assert.is_nil(store.records.hard)
        -- By older rules it no longer counts, however high.
        record.rules, record.score = 0, 99999
        controller:KeepBest()
        assert.are.equal(game.score, store.records.normal.score)
        assert.are.equal(2, told)
    end)

    it("can be watched, over and over, and is not mistaken for the player's", function()
        local controller, view, store = opened()
        controller:Key("LEFT")
        run(controller, 6)
        controller:Close()
        local record = store.records.normal
        controller.game = nil
        store.bestScores.normal, store.records.normal = 0, nil
        controller:StartDemo({ name = "Ruben", replay = record.replay })
        assert.are.equal(1, view.count("ShowLevel", controller.game))
        run(controller, 6.5)
        assert.is_true(controller.game:IsDone())
        assert.are.equal(record.score, controller.game.score)
        local first = controller.game
        run(controller, 3.5)
        assert.are_not.equal(first, controller.game)
        controller:Key("ESCAPE")
        assert.are.equal(0, store.bestScores.normal)
        assert.is_nil(store.records.normal)
        assert.is_nil(controller.watched)
        assert.is_nil(controller.game)
    end)
end)

describe("the demo", function()
    it("plays by itself, and leaves the best score alone", function()
        local controller, view, store = opened()
        controller:Close()
        controller:StartDemo()
        assert.is_true(controller.shown)
        run(controller, 20)
        assert.is_true(controller.game.score > 100)
        controller.game.score = 5000
        assert.are.equal(70, controller:Best())
        controller.game.machine:Go("over")
        assert.are.equal(70, store.bestScores.normal)
        assert.is_true(view.count("TakePotion") > 10)
    end)

    it("starts again by itself after the last life", function()
        local controller = opened()
        controller:StartDemo()
        local game = controller.game
        game.machine:Go("over")
        run(controller, 2)
        assert.are.equal(game, controller.game)
        run(controller, 1.1)
        assert.are_not.equal(game, controller.game)
        assert.is_true(controller.demo)
    end)

    it("puts the player's own game aside, and a key to move brings it back paused", function()
        local controller, view, store = opened()
        local own = controller.game
        own.score = 90
        controller:StartDemo()
        assert.are_not.equal(own, controller.game)
        assert.are.equal(90, store.bestScores.normal)
        -- Once more changes nothing about whose game was put aside.
        controller:StartDemo()
        assert.is_true(controller:Key("P"))
        assert.is_true(controller.game.paused)
        local levels = view.count("ShowLevel")
        assert.is_true(controller:Key("LEFT"))
        assert.is_false(controller.demo)
        assert.are.equal(own, controller.game)
        assert.is_true(own.paused)
        assert.are.equal(levels + 1, view.count("ShowLevel"))
    end)

    it("gives a new game to who had none, or one that was over", function()
        local controller = opened()
        controller.game.machine:Go("over")
        controller:StartDemo()
        local demo = controller.game
        assert.is_true(controller:Key("LEFT"))
        assert.are_not.equal(demo, controller.game)
        assert.are.equal("ready", controller.game:State())
        assert.are.equal(controller.game.Maze.LEFT, controller.game.player.wanted)
        assert.is_false(controller.game.paused)
    end)

    it("ends when the game is put away, and the own game is there the next time", function()
        local controller = opened()
        local own = controller.game
        controller:StartDemo()
        controller:Key("ESCAPE")
        assert.is_false(controller.demo)
        controller:Open()
        assert.are.equal(own, controller.game)
    end)

    it("goes on at another difficulty, paused", function()
        local controller = opened()
        controller:StartDemo()
        controller:SetDifficulty("hard")
        assert.is_true(controller.demo)
        assert.are.equal("hard", controller.game.difficulty)
        assert.is_true(controller.game.paused)
        controller:Key("LEFT")
        assert.are.equal("hard", controller.game.difficulty)
        assert.are.equal(0, controller.game.score)
    end)

    it("starts and closes with its command and its button, but not in a fight", function()
        local client = NewClient():login()
        local controller, view = client.Addon.controller, client.Addon.WindowView
        client:slash("demo")
        assert.is_true(controller.demo)
        assert.is_truthy(view.title:GetText():find("demo", 1, true))
        client:slash("demo")
        assert.is_false(controller.shown)
        client:slash("")
        assert.is_falsy(view.title:GetText():find("demo", 1, true))
        client:slash("")
        client.Addon:GetOptionsTable().args.general.args.demo.func()
        assert.is_true(controller.demo)
        client:fight()
        client:slash("demo")
        assert.is_false(controller.shown)
        assert.is_true(client:printedContains("Not in combat."))
        assert.are.same({}, client.errors)
    end)
end)

describe("the window", function()
    ---@return table client, table view, table controller
    local function window()
        local client = NewClient():login()
        client:slash("")
        return client, client.Addon.WindowView, client.Addon.controller
    end

    it("opens and closes with the slash command, and by its cross", function()
        local client, view, controller = window()
        assert.is_true(view.frame:IsShown())
        assert.are.equal(view.frame, _G[client.Addon.Global("Window")])
        client:slash("play")
        assert.is_false(view.frame:IsShown())
        client:slash("")
        for _, frame in ipairs(client.frames) do
            if frame.template == "UIPanelCloseButton" then frame.scripts.OnClick(frame) end
        end
        assert.is_false(controller.shown)
        assert.are.same({}, client.errors)
    end)

    it("keeps the keys it uses, and lets the others through", function()
        local _, view = window()
        local press = view.frame.scripts.OnKeyDown
        press(view.frame, "LEFT")
        assert.is_false(view.frame.propagates)
        press(view.frame, "ENTER")
        assert.is_true(view.frame.propagates)
    end)

    it("takes the keys it plays with off the character, only while the game goes on", function()
        local client, view, controller = window()
        local function Free(key)
            return GetBindingAction(key, true) == client.bindings[key]
        end
        for _, key in ipairs({ "UP", "LEFT", "DOWN", "RIGHT", "W", "A", "S", "D", "P", "TAB" }) do
            assert.are.same({ owner = view.frame, command = "" }, client.overrides[key])
        end
        assert.is_nil(client.overrides.ENTER)
        controller:Key("P")
        controller:Tick(0)
        assert.is_true(Free("W"))
        controller:Key("P")
        controller:Tick(0)
        assert.is_false(Free("W"))
        controller.game.machine:Go("over")
        controller:Tick(0)
        assert.is_true(Free("W"))
        controller:Pause()
        controller:Tick(0)
        assert.is_false(Free("W"))
        controller:Key("ESCAPE")
        assert.is_true(Free("W"))
        assert.is_true(Free("TAB"))
        assert.are.same({}, client.errors)
    end)

    -- The whole interface hidden, with Alt-Z: the client runs OnHide of all in it, and no OnUpdate.
    it("gives the keys back when the interface is hidden, and takes them again after", function()
        local client, view, controller = window()
        view.frame.scripts.OnHide(view.frame)
        assert.are.same({}, client.overrides)
        controller:Tick(0)
        assert.are.equal("", GetBindingAction("W", true))
    end)

    it("starts the demo with Tab, and gives the own game back with it, paused", function()
        local _, view, controller = window()
        local own = controller.game
        view.frame.scripts.OnKeyDown(view.frame, "TAB")
        assert.is_false(view.frame.propagates)
        assert.is_true(controller.demo)
        assert.are_not.equal(own, controller.game)
        view.frame.scripts.OnKeyDown(view.frame, "TAB")
        assert.is_false(controller.demo)
        assert.are.equal(own, controller.game)
        assert.is_true(own.paused)
    end)

    it("begins a new game when Tab ends the demo and there is none to go back to", function()
        local client, _, controller = window()
        client:slash("")
        controller.game = nil
        client:slash("demo")
        local demo = controller.game
        controller:Key("TAB")
        assert.is_false(controller.demo)
        assert.are_not.equal(demo, controller.game)
        assert.are.equal("ready", controller.game:State())
    end)

    it("lets key bindings with Shift, Ctrl or Alt through", function()
        local client, view, controller = window()
        client.modifier = true
        view.frame.scripts.OnKeyDown(view.frame, "P")
        assert.is_true(view.frame.propagates)
        assert.is_false(controller.game.paused)
    end)

    it("keeps the best score at a reload in the middle of a game", function()
        local client, _, controller = window()
        controller.game.score = 5000
        client:fire("PLAYER_LOGOUT")
        assert.are.equal(5000, client.Addon.db.global.bestScores.normal)
    end)

    it("has no best score to keep when nothing was played", function()
        local client = NewClient():login()
        client:fire("PLAYER_LOGOUT")
        -- AceDB leaves the defaults out of what is saved.
        assert.is_nil(client.Addon.db.global.bestScores)
        assert.are.same({}, client.errors)
    end)

    it("says the difficulty beside its name", function()
        local client, view, controller = window()
        assert.are.equal(client.Addon.NAME .. " - Normal", view.title:GetText())
        controller:SetDifficulty("hard")
        assert.are.equal(client.Addon.NAME .. " - Hard", view.title:GetText())
    end)

    it("goes away for a fight, and does not open during one", function()
        local client, view = window()
        client:fight()
        view.frame.scripts.OnKeyDown(view.frame, "LEFT")
        assert.is_false(view.frame:IsShown())
        assert.are.same({}, client.overrides)
        assert.is_true(client:printedContains("/" .. client.Addon.SLASH_ALIAS))
        local lines = #client.printed
        client:fire("PLAYER_REGEN_DISABLED")
        assert.are.equal(lines, #client.printed)
        client:slash("")
        assert.is_false(view.frame:IsShown())
        assert.is_true(client:printedContains("Not in combat."))
    end)

    it("shows every potion, takes away the drunk ones and brings them back with the next level", function()
        local client, view, controller = window()
        local count, game = controller.game.Maze.count, controller.game
        assert.are.equal(count.potion, view.drops:GetNumActive())
        assert.are.equal(count.big, view.bigs:GetNumActive())
        game.machine:Go("playing")
        game.player.cell = game.Maze.Index(2, 2)
        controller:Tick(0.02)
        assert.are.equal(count.big - 1, view.bigs:GetNumActive())
        controller:Key("RIGHT")
        client:advance(0.4)
        assert.is_true(view.drops:GetNumActive() < count.potion)
        game:StartLevel(2)
        assert.are.equal(count.potion, view.drops:GetNumActive())
        assert.are.equal(count.big, view.bigs:GetNumActive())
    end)

    it("draws everyone where they are, coloured by how they are", function()
        local _, view, controller = window()
        local game = controller.game
        local hunters = game.hunters
        local _, _, _, x, y = view.murloc.body:GetPoint()
        assert.are.same({ 9.5 * 22, -15.5 * 22 }, { x, y })
        assert.is_false(view.shield:IsShown())
        local own = view.hunters[1].body.color
        game.paused = true
        game.shield = 5
        hunters[1].machine:Go("fleeing")
        hunters[2].machine:Go("spirit")
        controller:Tick(0)
        assert.is_true(view.shield:IsShown())
        assert.are_not.same(own, view.hunters[1].body.color)
        assert.are.equal(0.35, view.hunters[2].body.color[4])
        -- Nearly over: it blinks.
        local blue = view.hunters[1].body.color
        game.shield = 0.05
        controller:Tick(0)
        assert.is_false(view.shield:IsShown())
        assert.are_not.same(blue, view.hunters[1].body.color)
    end)

    it("lets a slain murloc shrink away", function()
        local _, view, controller = window()
        local whole = view.murloc.body:GetWidth()
        controller.game.machine:Go("dying")
        controller:Tick(0.25)
        controller:Tick(0.25)
        assert.is_true(view.murloc.body:GetWidth() < whole)
        assert.is_false(view.murloc.eye:IsShown())
    end)
end)

describe("outside the game client", function()
    it("the game plays by itself as text, with the same model and controller", function()
        local Addon = dofile("tools/load.lua")()
        local last
        local view = dofile("tools/text-view.lua")(Addon, function(text)
            last = text
        end)
        math.randomseed(3)
        local controller = Addon.Controller.New(
            view,
            { name = "Ruben", bestScores = { normal = 0 }, records = {} },
            math.random,
            "normal"
        )
        local bot = Addon.Bot
        controller:Open()
        assert.is_truthy(last:find("Score 0  Best 0  Lives 3  Level 1\n###################\n#o...#", 1, true))
        assert.is_truthy(last:find("M", 1, true))
        for _ = 1, 20 * 20 do
            controller.game:Turn(bot.Steer(controller.game) or 1)
            controller:Tick(0.05)
        end
        assert.is_true(controller.game.score > 300)
        assert.are.equal("level", view.events[1])
    end)
end)
