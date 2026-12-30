-- The rules of the game (Game\): the maze, the state machine, the murloc, and the hunters.
-- No frame is involved: the game is advanced by hand.

---A game past its "ready" wait, with what it emitted in game.log.
---@param difficulty? string normal without one
---@return table game, table Addon
local function playing(difficulty)
    local Addon = NewClient():login().Addon
    local log = {}
    local game = Addon.Game.New(function(_, event)
        log[#log + 1] = event
    end, difficulty or "normal", "Ruben", 1)
    game.log = log
    game:Advance(0)
    while game:State() == "ready" do
        game:Advance(0.1)
    end
    return game, Addon
end

---@param game table
---@param seconds number
local function run(game, seconds)
    for _ = 1, math.floor(seconds * 20 + 0.5) do
        game:Advance(0.05)
    end
end

---Puts every hunter in the house for good, so nothing disturbs the murloc.
---@param game table
local function lockUp(game)
    for _, hunter in ipairs(game.hunters) do
        hunter.cell, hunter.next, hunter.progress = game.Maze.HOME, nil, 0
        hunter.wait = math.huge
        hunter.machine:Go("home")
    end
end

---@param log string[]
---@param event string
---@return number
local function count(log, event)
    local n = 0
    for _, name in ipairs(log) do
        if name == event then n = n + 1 end
    end
    return n
end

---Stands a hunter still on a cell, in a state.
local function put(hunter, cell, state)
    hunter.cell, hunter.next, hunter.progress = cell, nil, 0
    hunter.machine:Go(state)
end

describe("a state machine", function()
    it("leaves the old state, enters the new one and counts its time", function()
        local Addon = NewClient():login().Addon
        local calls, owner = {}, {}
        local machine = Addon.StateMachine.New(owner, {
            a = {
                leave = function(self)
                    assert.are.equal(owner, self)
                    calls[#calls + 1] = "leave a"
                end,
            },
            b = {
                enter = function(_, word)
                    calls[#calls + 1] = "enter b " .. word
                end,
                update = function(_, dt, time)
                    calls[#calls + 1] = ("%.1f %.1f"):format(dt, time)
                end,
            },
        })
        machine:Go("a")
        machine:Update(1)
        machine:Go("b", "now")
        machine:Update(0.5)
        machine:Update(0.5)
        assert.are.same({ "leave a", "enter b now", "0.5 0.5", "0.5 1.0" }, calls)
        assert.are.equal("b", machine.name)
    end)
end)

describe("the maze", function()
    local Maze
    before_each(function()
        Maze = NewClient():login().Addon.Maze
    end)

    it("is the same on the left and the right", function()
        for y = 1, Maze.HEIGHT do
            for x = 1, Maze.WIDTH do
                assert.are.equal(
                    Maze.Kind(Maze.Index(x, y)),
                    Maze.Kind(Maze.Index(Maze.WIDTH + 1 - x, y)),
                    x .. "," .. y
                )
            end
        end
    end)

    it("has no dead ends, and every potion can be reached", function()
        for cell = 1, Maze.WIDTH * Maze.HEIGHT do
            if Maze.IsOpen(cell) then
                local ways = 0
                for dir = 1, 4 do
                    local next = Maze.Next(cell, dir)
                    if next and Maze.IsOpen(next) then ways = ways + 1 end
                end
                local x, y = Maze.Position(cell)
                assert.is_true(ways >= 2, ("dead end at %d,%d"):format(x, y))
                assert.is_number(Maze.toExit[cell], ("cut off at %d,%d"):format(x, y))
            end
        end
        assert.are.equal(4, Maze.count.big)
        assert.is_true(Maze.count.potion > 100)
    end)

    it("goes round through the tunnel", function()
        local left = Maze.Index(1, 10)
        assert.are.equal(Maze.Index(Maze.WIDTH, 10), Maze.Next(left, Maze.LEFT))
        assert.are.equal(left, Maze.Next(Maze.Index(Maze.WIDTH, 10), Maze.RIGHT))
        assert.is_nil(Maze.Next(Maze.Index(1, 1), Maze.UP))
    end)

    it("knows the opposite of each direction", function()
        assert.are.equal(Maze.DOWN, Maze.Opposite(Maze.UP))
        assert.are.equal(Maze.UP, Maze.Opposite(Maze.DOWN))
        assert.are.equal(Maze.RIGHT, Maze.Opposite(Maze.LEFT))
        assert.are.equal(Maze.LEFT, Maze.Opposite(Maze.RIGHT))
    end)
end)

describe("the murloc", function()
    it("stands still until told where to go, then slurps what it passes", function()
        local game = playing()
        lockUp(game)
        run(game, 0.5)
        assert.are.equal(0, game.score)
        game:Turn(game.Maze.LEFT)
        run(game, 1)
        assert.are.equal(50, game.score)
        assert.are.equal(5, count(game.log, "potion"))
    end)

    it("stops at a wall, and keeps a turn for the next corner", function()
        local game = playing()
        local Maze = game.Maze
        lockUp(game)
        game:Turn(Maze.LEFT)
        run(game, 0.1)
        game:Turn(Maze.UP)
        run(game, 3)
        -- The first way up on the left is at 9, and there it goes up.
        local x, y = game:Where(game.player)
        assert.are.equal(9, x)
        assert.is_true(y < 16)
        assert.is_nil(game.player.next)
    end)

    it("turns round at once, between two cells too", function()
        local game = playing()
        lockUp(game)
        game:Turn(game.Maze.LEFT)
        run(game, 0.1)
        local before = game:Where(game.player)
        game:Turn(game.Maze.RIGHT)
        assert.are.equal(before, (game:Where(game.player)))
        run(game, 0.05)
        assert.is_true(game:Where(game.player) > before)
    end)

    it("goes just as far whatever the frame rate", function()
        local slow, fast = playing(), playing()
        for _, game in ipairs({ slow, fast }) do
            lockUp(game)
            game:Turn(game.Maze.LEFT)
        end
        for _ = 1, 5 do
            slow:Advance(0.1)
        end
        for _ = 1, 50 do
            fast:Advance(0.01)
        end
        assert.is_true(math.abs(slow:Where(slow.player) - fast:Where(fast.player)) < 0.21)
    end)

    it("does not jump ahead after a long hitch", function()
        local game = playing()
        lockUp(game)
        game:Turn(game.Maze.LEFT)
        game:Advance(30)
        assert.is_true(game:Where(game.player) > 7)
    end)

    it("does nothing while paused", function()
        local game = playing()
        game:Turn(game.Maze.LEFT)
        game.paused = true
        run(game, 1)
        assert.are.equal(10, (game:Where(game.player)))
    end)
end)

describe("a hunter", function()
    it("of each kind goes for its own target", function()
        local game, Addon = playing()
        local Maze, targets = game.Maze, Addon.HunterKinds
        game.player.cell, game.player.dir = Maze.Index(10, 16), Maze.LEFT
        put(game.hunters[1], Maze.Index(10, 8), "hunting")
        assert.are.same({ 10, 16 }, { targets[1].target(game, game.hunters[1]) })
        assert.are.same({ 6, 16 }, { targets[2].target(game, game.hunters[2]) })
        -- Two ahead is 8,16; as far again from the warrior at 10,8.
        assert.are.same({ 6, 24 }, { targets[3].target(game, game.hunters[3]) })
        put(game.hunters[4], Maze.Index(10, 8), "hunting")
        assert.are.same({ 10, 16 }, { targets[4].target(game, game.hunters[4]) })
        put(game.hunters[4], Maze.Index(10, 14), "hunting")
        assert.are.same({ targets[4].cornerX, targets[4].cornerY }, { targets[4].target(game, game.hunters[4]) })
    end)

    it("comes out of the house in its turn", function()
        local game = playing()
        game.player.cell = game.Maze.Index(2, 20)
        assert.are.equal("hunting", game.hunters[1].machine.name)
        assert.are.equal("home", game.hunters[4].machine.name)
        run(game, 2.5)
        assert.are.equal("hunting", game.hunters[2].machine.name)
        assert.are.equal("home", game.hunters[4].machine.name)
    end)

    it("goes through the tunnel within the maze, and catches the murloc at its edge", function()
        local game = playing()
        local Maze, hunter = game.Maze, game.hunters[1]
        lockUp(game)
        put(hunter, Maze.Index(1, 10), "hunting")
        hunter.dir, hunter.next, hunter.progress = Maze.LEFT, Maze.Index(19, 10), 0.4
        assert.are.equal(0.6, (game:Where(hunter)))
        hunter.progress = 0.9
        assert.is_true(math.abs(19.1 - game:Where(hunter)) < 0.001)
        local player = game.player
        player.cell, player.dir, player.next = Maze.Index(19, 10), Maze.RIGHT, Maze.Index(1, 10)
        player.progress, player.wanted = 0.4, Maze.RIGHT
        hunter.progress = 0.4
        game:Meet(hunter)
        assert.are.equal("dying", game:State())
    end)

    it("turns round when the hunt starts after the first rest", function()
        local game = playing()
        assert.is_true(game:IsScattering())
        lockUp(game)
        put(game.hunters[1], game.Maze.Index(2, 4), "hunting")
        run(game, 7.1)
        assert.is_false(game:IsScattering())
    end)

    it("kills the murloc it catches, and the round starts over until no life is left", function()
        local game = playing()
        for left = 2, 0, -1 do
            put(game.hunters[1], game.player.cell, "hunting")
            run(game, 0.05)
            assert.are.equal("dying", game:State())
            assert.are.equal(left, game.lives)
            run(game, 1.6)
            if left > 0 then
                assert.are.equal("ready", game:State())
                run(game, 2.1)
            end
        end
        assert.are.equal("over", game:State())
        assert.are.equal(3, count(game.log, "death"))
        assert.are.equal(1, count(game.log, "over"))
    end)
end)

describe("Divine Shield", function()
    ---A game in which the murloc just drank the big potion at the top left.
    local function shielded()
        local game, Addon = playing()
        lockUp(game)
        game.player.cell = game.Maze.Index(3, 2)
        game:Turn(game.Maze.LEFT)
        put(game.hunters[1], game.Maze.Index(10, 8), "hunting")
        run(game, 0.2)
        return game, Addon
    end

    it("makes the hunters flee, and is worth 50 beside the 10 of the potion before it", function()
        local game = shielded()
        assert.are.equal(60, game.score)
        assert.are.equal("fleeing", game.hunters[1].machine.name)
        assert.is_true(game.shield > 5)
        assert.are.equal(1, count(game.log, "shield"))
    end)

    it("lets the murloc slay them, each for twice as much, and they run home as spirits", function()
        local game = shielded()
        put(game.hunters[1], game.player.cell, "fleeing")
        put(game.hunters[2], game.player.cell, "fleeing")
        run(game, 0.05)
        assert.are.equal(60 + 200 + 400, game.score)
        assert.are.equal("spirit", game.hunters[1].machine.name)
        assert.are.equal("playing", game:State())
        run(game, 4)
        -- Home, and out again: it no longer flees from this shield.
        assert.is_true(game.shield > 0)
        assert.is_truthy(({ leaving = true, hunting = true })[game.hunters[1].machine.name])
    end)

    it("ends, and the hunt goes on", function()
        local game = shielded()
        put(game.hunters[1], game.Maze.Index(18, 20), "fleeing")
        run(game, 6.2)
        assert.are.equal(0, game.shield)
        assert.are.equal("hunting", game.hunters[1].machine.name)
        assert.are.equal(1, count(game.log, "shieldEnd"))
    end)

    it("scares the ones that come out of the house later too", function()
        local game = shielded()
        put(game.hunters[2], game.Maze.EXIT, "leaving")
        run(game, 0.05)
        assert.are.equal("fleeing", game.hunters[2].machine.name)
    end)
end)

describe("on Hard a hunter", function()
    -- By their number, as in HunterKinds.
    local WARRIOR, ROGUE, HUNTER, MAGE = 1, 2, 3, 4

    ---A game under a long shield, with one hunter that has just used its spell; the others are locked up.
    ---@param number number of the hunter
    ---@param x number where it is
    ---@param y number
    ---@return table game, table hunter, table Addon
    local function escaped(number, x, y)
        local game, Addon = playing("hard")
        lockUp(game)
        game.shield = 60
        local hunter = game.hunters[number]
        put(hunter, game.Maze.Index(x, y), "fleeing")
        hunter.machine:Go("escape")
        return game, hunter, Addon
    end

    it("has none on Hard without spells, which is Hard in all else", function()
        local _, Addon = playing("nospells")
        for level = 1, 25 do
            local hard, own = Addon.Levels.Rules(level, "hard"), Addon.Levels.Rules(level, "nospells")
            assert.is_true(hard.escapes)
            assert.is_false(own.escapes or own.spells)
            own.escapes, own.spells = true, true
            assert.are.same(hard, own)
        end
    end)

    it("uses its spell now and then right after the shield, once a level; on Normal never", function()
        for difficulty, isHard in pairs({ normal = false, hard = true }) do
            local game = playing(difficulty)
            local used, shields = 0, 30
            for _ = 1, shields do
                lockUp(game)
                game.player.cell, game.player.next, game.player.wanted = game.Maze.START, nil, nil
                local hunter = game.hunters[WARRIOR]
                hunter.escaped = false
                put(hunter, game.Maze.Index(2, 2), "hunting")
                game:StartShield()
                game.shield = 10
                local before = count(game.log, "escape")
                run(game, 1)
                local now = count(game.log, "escape") - before
                used = used + now
                assert.are.equal(now == 1, hunter.machine.name == "escape")
                -- It wears off, and the same shield does not bring it back.
                run(game, 5)
                assert.are.equal("fleeing", hunter.machine.name)
                hunter.escaped = true
                game:StartShield()
                game.shield = 10
                run(game, 1)
                assert.are.equal(before + now, count(game.log, "escape"))
            end
            assert.are.equal(isHard, used > 0)
            assert.is_true(used < shields)
        end
    end)

    it("has its spell back on the next level", function()
        local game = playing("hard")
        game.hunters[ROGUE].escaped = true
        game:PlaceAll()
        assert.is_true(game.hunters[ROGUE].escaped)
        game:StartLevel(2)
        assert.is_false(game.hunters[ROGUE].escaped)
    end)

    it("cannot be slain then, and does not slay", function()
        for number = WARRIOR, MAGE do
            local game, hunter = escaped(number, 2, 2)
            game.player.cell, game.player.next = hunter.cell, nil
            run(game, 0.5)
            assert.are.equal("escape", hunter.machine.name)
            assert.are.equal("playing", game:State())
            assert.are.equal(0, count(game.log, "slay"))
        end
    end)

    it("hunts again as the shield ends", function()
        local game, hunter = escaped(WARRIOR, 2, 2)
        game.shield = 0.1
        run(game, 0.3)
        assert.are.equal("hunting", hunter.machine.name)
    end)

    it("goes on hunting as a warrior or a rogue, flees on as a hunter, and stands still as a mage", function()
        local game, hunter = escaped(WARRIOR, 2, 2)
        assert.are.equal(game:HunterSpeed(hunter), 7.5 * game.rules.hunting)
        game, hunter = escaped(ROGUE, 2, 2)
        assert.are.equal(game:HunterSpeed(hunter), 7.5 * game.rules.hunting)
        game, hunter = escaped(HUNTER, 2, 2)
        assert.are.equal(game:HunterSpeed(hunter), 7.5 * game.rules.stage.fleeing)
        game, hunter = escaped(MAGE, 2, 2)
        run(game, 1)
        assert.are.equal(game.Maze.Index(2, 2), hunter.cell)
        assert.is_nil(hunter.next)
    end)

    it("is a wall as a mage in ice: the murloc stops before it, or turns round", function()
        local game, mage, Addon = escaped(MAGE, 2, 2)
        local Maze = Addon.Maze
        game.player.cell, game.player.next = Maze.Index(5, 2), nil
        game:Turn(Maze.LEFT)
        run(game, 1.5)
        assert.are.equal(Maze.Index(3, 2), game.player.cell)
        assert.is_nil(game.player.next)
        assert.is_true(game:IsIce(mage.cell))
        -- Half way to the cell where the ice comes.
        game, mage = escaped(MAGE, 2, 2)
        game.player.cell, game.player.next, game.player.progress = Maze.Index(3, 2), mage.cell, 0.2
        game.player.dir, game.player.wanted = Maze.LEFT, Maze.LEFT
        run(game, 0.05)
        assert.are.equal(Maze.RIGHT, game.player.dir)
        run(game, 1)
        assert.are.equal(Maze.Index(3, 2), game.player.cell)
        -- The ice melts.
        run(game, 3)
        assert.is_false(game:IsIce(Maze.Index(2, 2)))
    end)

    it("is no way for the bot as a mage in ice", function()
        local game, mage, Addon = escaped(MAGE, 2, 2)
        local Maze = Addon.Maze
        for cell in pairs(game.potions) do
            game.potions[cell] = nil
        end
        game.potions[Maze.Index(2, 3)] = "."
        game.player.cell, game.player.next = Maze.Index(3, 2), nil
        assert.are_not.equal(Maze.LEFT, Addon.Bot.Steer(game))
        mage.machine:Go("fleeing")
        assert.are.equal(Maze.LEFT, Addon.Bot.Steer(game))
    end)
end)

describe("the score", function()
    it("gives one life at 10000", function()
        local game = playing()
        game:AddScore(9990)
        assert.are.equal(3, game.lives)
        game:AddScore(10)
        game:AddScore(10000)
        assert.are.equal(4, game.lives)
        assert.are.equal(1, count(game.log, "extraLife"))
    end)
end)

describe("a cleared level", function()
    it("is followed by the next one, full of potions and faster", function()
        local game = playing()
        lockUp(game)
        local slow = game:HunterSpeed(game.hunters[1])
        game.left = 1
        game:Turn(game.Maze.LEFT)
        run(game, 0.3)
        assert.are.equal("cleared", game:State())
        run(game, 2.1)
        assert.are.equal("ready", game:State())
        assert.are.equal(2, game.level)
        assert.are.equal(game.Maze.count.big + game.Maze.count.potion, game.left)
        assert.are.equal(2, count(game.log, "level"))
        assert.is_true(game:HunterSpeed(game.hunters[1]) > slow)
    end)
end)

describe("the difficulty", function()
    ---A game of a difficulty at a level, and the first hunter hunting out of the tunnel.
    local function at(difficulty, level)
        local game = playing(difficulty)
        game:StartLevel(level)
        put(game.hunters[1], game.Maze.Index(10, 8), "hunting")
        return game, game.hunters[1]
    end

    ---@param expected number a share of full speed, 7.5 cells a second
    local function speed(expected, actual)
        assert.is_true(math.abs(expected * 7.5 - actual) < 0.0001, ("%s, not %s"):format(actual / 7.5, expected))
    end

    it("Normal has the speeds of the arcade classic", function()
        -- level, murloc, murloc drinking, hunter, fleeing, tunnel
        for _, row in ipairs({
            { 1, 0.80, 0.71, 0.75, 0.50, 0.40 },
            { 2, 0.90, 0.79, 0.85, 0.55, 0.45 },
            { 4, 0.90, 0.79, 0.85, 0.55, 0.45 },
            { 5, 1.00, 0.87, 0.95, 0.60, 0.50 },
            { 20, 1.00, 0.87, 0.95, 0.60, 0.50 },
            { 21, 0.90, 0.79, 0.95, 0.60, 0.50 },
            { 99, 0.90, 0.79, 0.95, 0.60, 0.50 },
        }) do
            local game, hunter = at("normal", row[1])
            game.potions[game.player.cell] = "."
            speed(row[3], game:PlayerSpeed())
            game.potions[game.player.cell] = nil
            speed(row[2], game:PlayerSpeed())
            speed(row[4], game:HunterSpeed(hunter))
            put(hunter, game.Maze.Index(1, 10), "hunting")
            speed(row[6], game:HunterSpeed(hunter))
            put(hunter, game.Maze.Index(10, 8), "fleeing")
            speed(row[5], game:HunterSpeed(hunter))
        end
    end)

    it("Normal has a faster murloc under the shield, and the classic's shield times", function()
        local game = at("normal", 1)
        game.shield, game.potions[game.player.cell] = 1, "."
        speed(0.79, game:PlayerSpeed())
        game.potions[game.player.cell] = nil
        speed(0.90, game:PlayerSpeed())
        local times = { 6, 5, 4, 3, 2, 5, 2, 2, 1, 5, 2, 1, 1, 3, 1, 1, 0, 1, 0, 0, 0, 0 }
        for level, time in ipairs(times) do
            game:StartLevel(level)
            assert.are.equal(time, game:ShieldTime(), "level " .. level)
        end
    end)

    it("without shield time the hunters only turn round", function()
        local game, hunter = at("normal", 17)
        hunter.dir = game.Maze.LEFT
        game:StartShield()
        assert.are.equal("hunting", hunter.machine.name)
        assert.are.equal(game.Maze.RIGHT, hunter.dir)
        assert.are.equal(0, game.shield)
        assert.are.equal(0, count(game.log, "shield"))
    end)

    it("the rests get shorter with the levels", function()
        local function rests(level)
            local game = at("normal", level)
            local phases = game.rules.phases
            return { phases[1], phases[5], phases[6], phases[7] }
        end
        assert.are.same({ 7, 5, 20, 5 }, rests(1))
        assert.are.same({ 7, 5, 1033, 1 / 60 }, rests(2))
        assert.are.same({ 5, 5, 1037, 1 / 60 }, rests(5))
    end)

    it("the warrior charges when few potions are left, also while the others rest", function()
        local game, warrior = at("normal", 1)
        local last = game.hunters[4]
        put(last, game.Maze.Index(10, 8), "hunting")
        assert.are.equal(0, game:Charge(warrior))
        -- 20 and 10 of the classic's 244, of the 176 here.
        game.left = 14
        assert.are.equal(1, game:Charge(warrior))
        speed(0.80, game:HunterSpeed(warrior))
        game.left = 7
        speed(0.85, game:HunterSpeed(warrior))
        speed(0.75, game:HunterSpeed(last))
        -- Its corner is to the right, the murloc below to the left.
        assert.is_true(game:IsScattering())
        put(warrior, game.Maze.Index(10, 14), "hunting")
        warrior.dir, game.player.cell = game.Maze.UP, game.Maze.Index(2, 14)
        local steer = NewClient():login().Addon.HunterStates.hunting.steer
        assert.are.equal(game.Maze.LEFT, steer(warrior))
        -- After a death it waits until the last one is out of the house.
        put(last, game.Maze.HOME, "home")
        assert.are.equal(0, game:Charge(warrior))
        assert.are.equal(game.Maze.RIGHT, steer(warrior))
    end)

    it("Easy has slower hunters and a longer shield, which never goes away", function()
        local game, hunter = at("easy", 1)
        speed(0.75 * 0.9, game:HunterSpeed(hunter))
        assert.are.equal(9, game:ShieldTime())
        game:StartLevel(17)
        assert.are.equal(3, game:ShieldTime())
    end)

    it("Hard starts as fast as level 5", function()
        local game, hunter = at("hard", 1)
        speed(0.95, game:HunterSpeed(hunter))
        assert.are.equal(2, game:ShieldTime())
        assert.are.equal(1, game.level)
    end)
end)

describe("a whole game", function()
    it("played at random never leaves the maze or gets stuck", function()
        local Addon = NewClient():login().Addon
        math.randomseed(7)
        local game = Addon.Game.New(function() end, "hard", "Ruben", 7)
        for _ = 1, 20 * 60 * 4 do
            game:Turn(math.random(4))
            game:Advance(0.05)
            if game:State() == "over" then break end
            assert.is_true(Addon.Maze.IsOpen(game.player.cell))
            for _, hunter in ipairs(game.hunters) do
                assert.are_not.equal("#", Addon.Maze.Kind(hunter.cell))
            end
        end
        assert.is_true(game.score > 0)
    end)
end)
