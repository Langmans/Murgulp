-- Recorded games (Game\Replay.lua): the same start and the same turns play the same game again.

---Plays a game with the bot as a player at some frame rate would.
---@return table game, table Addon
local function played(difficulty, name, salt, seconds)
    local Addon = NewClient():login().Addon
    local game = Addon.Game.New(function() end, difficulty, name, salt)
    math.randomseed(salt)
    for _ = 1, seconds * 20 do
        if game:State() == "over" then break end
        game:Turn(Addon.Bot.Steer(game) or 1)
        game:Advance(0.02 + math.random() * 0.06)
    end
    return game, Addon
end

---@return table? game played over to its end
local function playOver(Addon, name, text)
    local replay = Addon.Replay.Load(name, text)
    if not replay then return end
    while not replay:IsDone() do
        replay:Step()
    end
    return replay
end

describe("a recorded game", function()
    it("comes out the same when played over, whatever the frame rate was", function()
        for salt, difficulty in ipairs({ "easy", "normal", "nospells", "hard" }) do
            local game, Addon = played(difficulty, "Ruben", salt, 240)
            assert.is_true(game.score > 300)
            local text = Addon.Replay.Save(game)
            local over = playOver(Addon, "Ruben", text)
            assert.are.equal(game.score, over.score)
            assert.are.equal(game.level, over.level)
            assert.are.equal(game.lives, over.lives)
            assert.are.equal(difficulty, over.difficulty)
            assert.are.equal(text, Addon.Replay.Save(over))
        end
    end)

    it("belongs to a name: it is another game under someone else's", function()
        local differs = 0
        for salt = 1, 5 do
            local game, Addon = played("easy", "Ruben", salt, 240)
            if playOver(Addon, "Thrall", Addon.Replay.Save(game)).score ~= game.score then differs = differs + 1 end
        end
        assert.are.equal(5, differs)
    end)

    it("is a few thousand letters at most, all of them safe in an addon message", function()
        local game, Addon = played("easy", "Ruben", 3, 600)
        local text = Addon.Replay.Save(game)
        assert.is_true(#text < 8000, #text .. " letters")
        assert.is_nil(text:find("[^%w,+/]"))
    end)

    it("plays by itself when it is advanced, and stops at its end", function()
        local game, Addon = played("normal", "Ruben", 2, 20)
        local replay = Addon.Replay.Load("Ruben", Addon.Replay.Save(game))
        for _ = 1, 40 * 20 do
            replay:Advance(0.05)
        end
        assert.are.equal(game.steps, replay.steps)
        assert.are.equal(game.score, replay.score)
    end)

    it("is refused when it is not one", function()
        local Addon = NewClient():login().Addon
        for _, text in ipairs({
            "",
            "normal",
            "nightmare,1,10,A",
            "normal,x,10,A",
            "normal,1,-10,A",
            "normal,1,10,!",
            "normal,1,10,g", -- a number that does not end
            "normal,1,99999999,A", -- longer than any game may be
            "normal,99999999999,10,A",
            "normal,1,10,A,A",
        }) do
            assert.is_nil(Addon.Replay.Load("Ruben", text), text)
        end
        assert.is_table(Addon.Replay.Load("Ruben", "normal,1,10,"))
    end)

    -- Recorded once. Red here means a change to the rules plays old games differently: raise
    -- Replay.RULES, so nobody's older score is taken for a false one, and record it again.
    it("still plays as when RULES got its number", function()
        local Addon = NewClient():login().Addon
        local golden = dofile("tests/golden.lua")
        assert.are.equal(golden.rules, Addon.Replay.RULES)
        for _, old in ipairs(golden) do
            local over = playOver(Addon, golden.name, old.text)
            assert.are.same({ old.score, old.level }, { over.score, over.level })
        end
    end)
end)
