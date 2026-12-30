-- A level of its own for each hunter, and the small spell that comes with the second (Game\Spells.lua).

-- By their number, as in HunterKinds.
local WARRIOR, ROGUE, HUNTER, MAGE = 1, 2, 3, 4

---A game past its "ready" wait with everyone in the house, and what it emitted in game.log.
---@param difficulty? string normal without one
---@return table game, table Addon
local function playing(difficulty)
    local Addon = NewClient():login().Addon
    local log = {}
    local game = Addon.Game.New(function(_, event, which)
        log[#log + 1], log[event] = event, which or true
    end, difficulty or "normal", "Ruben", 1)
    game.log = log
    while game:State() ~= "playing" do
        game:Advance(0.1)
    end
    for _, hunter in ipairs(game.hunters) do
        hunter.cell, hunter.next, hunter.progress, hunter.wait = game.Maze.HOME, nil, 0, math.huge
        hunter.machine:Go("home")
    end
    -- Past the first rest, so they hunt.
    game.phase = 2
    return game, Addon
end

local function run(game, seconds)
    for _ = 1, math.floor(seconds * 60 + 0.5) do
        game:Step()
    end
end

---A game with one hunter that hunts and has its spell ready, and the murloc somewhere, standing still.
---@param number number of the hunter
---@param at number[] where it is
---@param murloc number[]
---@param level? number the hunter's, 2 without one
---@param difficulty? string
local function hunt(number, at, murloc, level, difficulty)
    local game, Addon = playing(difficulty)
    local Maze, hunter = game.Maze, game.hunters[number]
    hunter.cell, hunter.level, hunter.ready = Maze.Index(at[1], at[2]), level or 2, 0
    hunter.machine:Go("hunting")
    game.player.cell, game.player.next, game.player.wanted = Maze.Index(murloc[1], murloc[2]), nil, nil
    return game, hunter, Addon
end

---@return number
local function levels(game)
    local sum = 0
    for _, hunter in ipairs(game.hunters) do
        sum = sum + hunter.level
    end
    return sum
end

describe("the level of a hunter", function()
    it("is 1 at first, and 2 on Hard with or without spells", function()
        for difficulty, least in pairs({ easy = 1, normal = 1, nospells = 2, hard = 2 }) do
            for _, hunter in ipairs(playing(difficulty).hunters) do
                assert.are.equal(least, hunter.level, difficulty)
            end
        end
    end)

    it("goes up for one of them with every level cleared, by chance, and is told", function()
        local game = playing()
        local up = {}
        for level = 2, 30 do
            game:StartLevel(level)
            assert.are.equal(3 + level, levels(game))
            assert.are.equal(game.log.levelUp, game.leveled)
            up[game.leveled] = true
        end
        assert.are.same({ true, true, true, true }, up)
    end)

    it("stays after a death", function()
        local game = playing()
        game:StartLevel(2)
        game:PlaceAll()
        assert.are.equal(5, levels(game))
    end)

    it("makes it faster when it hunts, up to a point", function()
        local game, hunter = hunt(ROGUE, { 2, 2 }, { 18, 20 }, 1)
        local first = game:HunterSpeed(hunter)
        hunter.level = 2
        local second = game:HunterSpeed(hunter)
        assert.is_true(second > first)
        hunter.level = 50
        local most = game:HunterSpeed(hunter)
        assert.is_true(most > second)
        assert.is_true(most < first * 1.1)
        hunter.level = 51
        assert.are.equal(most, game:HunterSpeed(hunter))
    end)
end)

describe("a small spell", function()
    it("is there from the hunter's second level on, and not on Easy or Hard without spells", function()
        for difficulty, has in pairs({ easy = false, normal = true, nospells = false, hard = true }) do
            for level = 1, 2 do
                local game = hunt(ROGUE, { 2, 2 }, { 18, 20 }, level, difficulty)
                run(game, 0.5)
                assert.are.equal(has and level == 2 and ROGUE or nil, game.log.spell, difficulty .. level)
            end
        end
    end)

    it("is not used by who rests, cannot find the murloc, flees, or is in a spell against the shield", function()
        local game, hunter = hunt(ROGUE, { 2, 2 }, { 18, 20 })
        game.phase = 1
        run(game, 0.5)
        game.phase, game.vanish = 2, 1
        run(game, 0.5)
        game.vanish, game.shield = 0, 60
        hunter.machine:Go("fleeing")
        run(game, 0.5)
        hunter.machine:Go("escape")
        run(game, 0.5)
        assert.is_nil(game.log.spell)
    end)

    it("takes time to come back, less with every level, and some time after a round begins", function()
        local waits = {}
        for _, level in ipairs({ 2, 3, 50, 51 }) do
            local game, hunter = hunt(ROGUE, { 2, 2 }, { 18, 20 }, level)
            run(game, 0.1)
            assert.are.equal(ROGUE, game.log.spell)
            waits[#waits + 1] = hunter.ready
        end
        assert.is_true(waits[1] > waits[2] and waits[2] > waits[3])
        assert.is_near(waits[3], waits[4], 1e-6)
        assert.is_true(waits[4] > 5)
        local game, hunter = hunt(ROGUE, { 2, 2 }, { 18, 20 })
        game:PlaceAll()
        assert.is_true(hunter.ready > 2)
    end)

    it("ends when the hunter stops hunting", function()
        local game, hunter = hunt(ROGUE, { 2, 2 }, { 18, 20 })
        run(game, 0.1)
        assert.is_true(hunter.casting > 0)
        game:StartShield()
        assert.are.equal(0, hunter.casting)
    end)
end)

describe("the warrior's Charge", function()
    it("is a dash at a murloc in the same corridor", function()
        local game, hunter = hunt(WARRIOR, { 8, 20 }, { 2, 20 })
        local before = game:HunterSpeed(hunter)
        run(game, 0.05)
        assert.are.equal(WARRIOR, game.log.spell)
        assert.is_true(game:HunterSpeed(hunter) > before * 1.2)
        -- Out of his reach, or he slays it.
        game.player.cell = game.Maze.Index(16, 2)
        run(game, 2)
        assert.is_true(hunter.casting <= 0)
    end)

    it("needs to see it: not round a corner, nor right beside it", function()
        for _, murloc in ipairs({ { 18, 20 }, { 3, 2 } }) do
            local game = hunt(WARRIOR, { 2, 2 }, murloc)
            run(game, 0.02)
            assert.is_nil(game.log.spell)
        end
    end)
end)

describe("the rogue's Sprint", function()
    it("makes him faster for a while when the murloc is far", function()
        local game, hunter = hunt(ROGUE, { 2, 2 }, { 18, 20 })
        local before = game:HunterSpeed(hunter)
        run(game, 0.05)
        assert.is_true(game:HunterSpeed(hunter) > before)
        run(game, 3)
        assert.are.equal(before, game:HunterSpeed(hunter))
        game = hunt(ROGUE, { 2, 2 }, { 4, 2 })
        run(game, 0.02)
        assert.is_nil(game.log.spell)
    end)
end)

describe("the mage's Blink", function()
    it("takes him some cells straight ahead at once", function()
        local game, mage = hunt(MAGE, { 2, 2 }, { 18, 20 })
        local Maze = game.Maze
        run(game, 1 / 60)
        assert.are.equal(MAGE, game.log.spell)
        local x, y = Maze.Position(mage.cell)
        assert.are.equal(3, math.abs(x - 2) + math.abs(y - 2))
        assert.is_true(Maze.IsOpen(mage.cell))
    end)

    it("never brings him close to the murloc", function()
        local used = 0
        for x = 2, 18 do
            for y = 2, 20 do
                local game, mage = hunt(MAGE, { 2, 2 }, { x, y })
                local Maze = game.Maze
                if Maze.IsOpen(game.player.cell) then
                    run(game, 1 / 60)
                    local mageX, mageY = Maze.Position(mage.cell)
                    if game.log.spell then
                        used = used + 1
                        assert.is_true(math.abs(x - mageX) + math.abs(y - mageY) >= 6)
                    end
                end
            end
        end
        assert.is_true(used > 0)
    end)

    it("does not end in the tunnel, whose other end is only a step away", function()
        local game, mage = hunt(MAGE, { 4, 10 }, { 19, 10 })
        local target = mage.kind.target
        mage.kind.target = function()
            return 1, 10
        end
        run(game, 1 / 60)
        mage.kind.target = target
        assert.are.equal(game.Maze.LEFT, mage.dir)
        assert.is_nil(game.log.spell)
    end)
end)

describe("the hunter's Frost Trap", function()
    ---A game with a trap that lies left of the murloc, which goes there.
    local function trapped()
        local game, _, Addon = hunt(HUNTER, { 18, 20 }, { 5, 2 })
        local Maze = Addon.Maze
        run(game, 0.05)
        assert.is_not_nil(game.trap)
        game.hunters[HUNTER].machine:Go("home")
        game.trap.cell = Maze.Index(4, 2)
        return game, Addon
    end

    it("lies where he was, one at a time, and goes away by itself", function()
        local game, hunter = hunt(HUNTER, { 18, 20 }, { 3, 2 })
        run(game, 0.05)
        assert.are.equal(HUNTER, game.log.spell)
        assert.are.equal(game.Maze.Index(18, 20), game.trap.cell)
        hunter.ready, game.log.spell = 0, nil
        run(game, 0.5)
        assert.is_nil(game.log.spell)
        hunter.machine:Go("home")
        run(game, 12)
        assert.is_nil(game.trap)
    end)

    it("makes the murloc slow for a moment", function()
        local game = trapped()
        game:Turn(game.Maze.LEFT)
        run(game, 0.25)
        assert.is_true(game.log.trapped)
        assert.is_nil(game.trap)
        local slow = game:PlayerSpeed()
        assert.is_true(game.slowed > 0)
        game.slowed = 0
        assert.is_true(slow < game:PlayerSpeed())
    end)

    it("does nothing to Divine Shield, which also ends the cold", function()
        local game = trapped()
        game.shield = 60
        game:Turn(game.Maze.LEFT)
        run(game, 0.25)
        assert.is_nil(game.trap)
        assert.are.equal(0, game.slowed)
        game.slowed = 1
        game:StartShield()
        assert.are.equal(0, game.slowed)
    end)

    it("is gone when a round begins", function()
        local game = trapped()
        game.slowed = 1
        game:PlaceAll()
        assert.is_nil(game.trap)
        assert.are.equal(0, game.slowed)
    end)

    it("is no way for the bot", function()
        local game, Addon = trapped()
        local Maze = Addon.Maze
        for cell in pairs(game.potions) do
            game.potions[cell] = nil
        end
        game.potions[Maze.Index(3, 2)] = "."
        assert.are_not.equal(Maze.LEFT, Addon.Bot.Steer(game))
        game.trap = nil
        assert.are.equal(Maze.LEFT, Addon.Bot.Steer(game))
    end)
end)
