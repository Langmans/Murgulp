-- The powers (Game\Powers.lua): they lie where the coins are gone, and help the murloc for a while.

local KINDS = { "haste", "freeze", "blast", "vanish", "ward" }

---A game past its "ready" wait, without a hunter outside, with what it emitted in game.log.
---@return table game, table Addon
local function playing()
    local Addon = NewClient():login().Addon
    local log = {}
    local game = Addon.Game.New(function(_, event, which)
        log[#log + 1], log[event] = event, which or true
    end, "normal", "Ruben", 1)
    game.log = log
    while game:State() ~= "playing" do
        game:Advance(0.1)
    end
    for _, hunter in ipairs(game.hunters) do
        hunter.cell, hunter.next, hunter.progress, hunter.wait = game.Maze.HOME, nil, 0, math.huge
        hunter.machine:Go("home")
    end
    return game, Addon
end

local function run(game, seconds)
    for _ = 1, math.floor(seconds * 20 + 0.5) do
        game:Advance(0.05)
    end
end

---Lets a hunter hunt from a cell.
local function hunt(game, number, cell)
    local hunter = game.hunters[number]
    hunter.cell, hunter.next, hunter.progress = cell, nil, 0
    hunter.machine:Go("hunting")
    return hunter
end

---Puts a power where the murloc is, which takes it in the next step.
local function take(game, kind)
    game.power = { kind = kind, cell = game.player.cell, time = 5 }
    game:Step()
end

---Lets the murloc have had so many coins, and one more.
local function eat(game, count)
    for cell in pairs(game.potions) do
        if count == 0 then break end
        if game.potions[cell] == "." and cell ~= game.player.cell then
            game.potions[cell], game.left, count = nil, game.left - 1, count - 1
        end
    end
    game.potions[game.player.cell], game.left = ".", game.left + 1
    game:Step()
end

describe("a power", function()
    it("appears after a while where the coins are gone, away from the murloc", function()
        local seen = {}
        for _ = 1, 3 do
            local game, Addon = playing()
            assert.is_nil(game.power)
            game.chance = 1 + #seen * 1000
            eat(game, 90)
            local power = game.power
            assert.is_nil(game.potions[power.cell])
            assert.is_truthy((".o"):find(Addon.Maze.Kind(power.cell), 1, true))
            local x, y = Addon.Maze.Position(power.cell)
            local ownX, ownY = Addon.Maze.Position(game.player.cell)
            assert.is_true(math.abs(x - ownX) + math.abs(y - ownY) >= 5)
            assert.are.equal(power.cell, game.log.power)
            seen[#seen + 1] = power.cell
        end
        assert.is_false(seen[1] == seen[2] and seen[2] == seen[3])
    end)

    it("does not come when there is no place for it yet", function()
        local game = playing()
        game.powerAt = game.left
        eat(game, 0)
        assert.is_nil(game.power)
    end)

    it("is of every kind now and then", function()
        local game = playing()
        eat(game, 90)
        local kinds = {}
        for _ = 1, 100 do
            game.power, game.powerAt = nil, game.left
            eat(game, 0)
            kinds[game.power.kind] = true
        end
        for _, kind in ipairs(KINDS) do
            assert.is_true(kinds[kind], kind)
        end
    end)

    it("is gone when nobody takes it, after a death, and on the next level", function()
        local game = playing()
        eat(game, 90)
        run(game, 11)
        assert.is_nil(game.power)
        assert.is_truthy(game.log.powerGone)
        eat(game, 0)
        game.power = { kind = "ward", cell = 1, time = 5 }
        hunt(game, 1, game.player.cell)
        run(game, 2)
        assert.is_nil(game.power)
        game.power, game.ward = { kind = "ward", cell = 1, time = 5 }, true
        game:StartLevel(2)
        assert.is_nil(game.power)
        assert.is_false(game.ward)
    end)

    it("is worth 100, and says for a moment what it is", function()
        local game, Addon = playing()
        take(game, "haste")
        assert.is_nil(game.power)
        assert.are.equal(1, game.log.take)
        assert.are.equal(100, game.score)
        assert.are.equal(Addon.L.haste, Addon.View.Message(game))
        run(game, 2)
        assert.are.equal("", Addon.View.Message(game))
    end)

    it("draws the bot", function()
        local game, Addon = playing()
        eat(game, 200)
        for cell in pairs(game.potions) do
            game.potions[cell] = nil
        end
        game.power = { kind = "ward", cell = Addon.Maze.Next(game.player.cell, Addon.Maze.RIGHT), time = 5 }
        assert.are.equal(Addon.Maze.RIGHT, Addon.Bot.Steer(game))
    end)
end)

describe("of the powers", function()
    it("haste makes the murloc faster for a while", function()
        local game = playing()
        local speed = game:PlayerSpeed()
        take(game, "haste")
        assert.is_true(game:PlayerSpeed() > speed * 1.2)
        run(game, 7)
        assert.are.equal(speed, game:PlayerSpeed())
    end)

    it("freeze stops the hunters, and lets the murloc break them", function()
        local game = playing()
        local far = hunt(game, 1, game.Maze.Index(2, 2))
        take(game, "freeze")
        run(game, 1)
        assert.are.equal(game.Maze.Index(2, 2), far.cell)
        hunt(game, 2, game.player.cell)
        run(game, 0.05)
        assert.are.equal("playing", game:State())
        assert.are.equal("spirit", game.hunters[2].machine.name)
        assert.are.equal(300, game.score)
        assert.is_true(game:HunterSpeed(game.hunters[2]) > 0)
        run(game, 4)
        assert.are_not.equal(game.Maze.Index(2, 2), far.cell)
    end)

    it("blast sends home who is near, whatever it does", function()
        local game = playing()
        local x, y = game.Maze.Position(game.player.cell)
        hunt(game, 1, game.Maze.Index(x + 3, y))
        hunt(game, 2, game.Maze.Index(x - 3, y)).machine:Go("fleeing")
        hunt(game, 3, game.Maze.Index(2, 2))
        take(game, "blast")
        assert.are.equal("spirit", game.hunters[1].machine.name)
        assert.are.equal("spirit", game.hunters[2].machine.name)
        assert.are.equal("hunting", game.hunters[3].machine.name)
        assert.are.equal("home", game.hunters[4].machine.name)
        assert.are.equal(100 + 200 + 400, game.score)
    end)

    it("vanish makes the hunters lose the murloc", function()
        local function wander(kind)
            local game = playing()
            local x, y = game.Maze.Position(game.player.cell)
            game.phase = 2
            local hunter = hunt(game, 1, game.Maze.Index(2, 2))
            if kind then take(game, kind) end
            run(game, 4)
            local hunterX, hunterY = game.Maze.Position(hunter.cell)
            return math.abs(x - hunterX) + math.abs(y - hunterY), game
        end
        local near = wander()
        local far, game = wander("vanish")
        assert.is_true(far > near)
        run(game, 4)
        assert.are.equal(0, game.vanish)
    end)

    it("ward takes one hit, and who gave it goes home for no points", function()
        local game = playing()
        take(game, "ward")
        assert.is_true(game.ward)
        hunt(game, 1, game.player.cell)
        run(game, 0.05)
        assert.are.equal("playing", game:State())
        assert.are.equal("spirit", game.hunters[1].machine.name)
        assert.are.equal(1, game.log.ward)
        assert.are.equal(100, game.score)
        assert.is_false(game.ward)
        hunt(game, 2, game.player.cell)
        run(game, 0.05)
        assert.are.equal("dying", game:State())
    end)

    it("each counts its own from 200, unless a shield is still up", function()
        local game = playing()
        game.slain = 3
        hunt(game, 1, game.player.cell)
        take(game, "blast")
        assert.are.equal(300, game.score)
        game.shield, game.slain = 3, 1
        hunt(game, 1, game.player.cell).machine:Go("fleeing")
        take(game, "blast")
        assert.are.equal(300 + 100 + 400, game.score)
    end)
end)
