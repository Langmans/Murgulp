local _, ns = ...

-- A recorded game as text, and back. A game goes in steps of a fixed length and its chance comes from a
-- number, so the same start and the same turns play the same game again (docs/scores.md).

---@type Addon
local Addon = ns

local Replay = {} --[[@as AddonReplay]]
Addon.Replay = Replay

-- Goes up with every change that makes a recorded game play differently: rules, speeds, the maze.
-- Scores are only compared within one number. tests/replay_spec.lua notices such a change.
Replay.RULES = 1

-- Longer than this (two hours) no recorded game may be.
local MAX_STEPS = 2 * 60 * 60 * 60
local MAX_SALT = 2 ^ 31

-- A turn is one whole number: the steps since the turn before it, times four, plus the direction. It is
-- written five bits at a time, the lowest first, in letters of six: the sixth says that more follow.
local LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
---@type table<string, number>
local VALUES = {}
for i = 1, #LETTERS do
    VALUES[LETTERS:sub(i, i)] = i - 1
end

---@param letters string[] gets the letters
---@param number number
local function Write(letters, number)
    while number >= 32 do
        local value = number % 32
        letters[#letters + 1] = LETTERS:sub(value + 33, value + 33)
        number = (number - value) / 32
    end
    letters[#letters + 1] = LETTERS:sub(number + 1, number + 1)
end

---The turns written in a text: a step and a direction in turns.
---@param text string
---@return number[]? turns nil when the text is not right
local function Read(text)
    ---@type number[]
    local turns = {}
    local step, number, place = 0, 0, 1
    for letter in text:gmatch(".") do
        local value = VALUES[letter]
        if not value or place > MAX_STEPS then return end
        number = number + value % 32 * place
        if value >= 32 then
            place = place * 32
        else
            local dir = number % 4
            step = step + (number - dir) / 4
            turns[#turns + 1], turns[#turns + 2] = step, dir + 1
            number, place = 0, 1
        end
    end
    if place > 1 then return end
    return turns
end

---A game up to now, as text.
---@param game AddonGame
---@return string
function Replay.Save(game)
    ---@type string[]
    local letters = {}
    local last = 0
    for i = 1, #game.turns, 2 do
        Write(letters, (game.turns[i] - last) * 4 + game.turns[i + 1] - 1)
        last = game.turns[i]
    end
    return ("%s,%d,%d,%s"):format(game.difficulty, game.salt, game.steps, table.concat(letters))
end

local function Nothing() end

---A recorded game at its start: it takes its own turns, and is done at its last step.
---@param name string whose it is
---@param text string
---@param listener? fun(game: AddonGame, event: AddonGameEvent, cell?: number)
---@return AddonGame? game nil when the text is not of a game
function Replay.Load(name, text, listener)
    local difficulty, saltText, stepsText, letters = text:match("^(%l+),(%d+),(%d+),([%w+/]*)$")
    local salt, steps = tonumber(saltText), tonumber(stepsText)
    if not difficulty or not salt or not steps or salt >= MAX_SALT or steps > MAX_STEPS then return end
    if not Addon.Levels.IsDifficulty(difficulty) then return end
    local turns = Read(letters)
    if not turns then return end
    local game = Addon.Game.New(listener or Nothing, difficulty --[[@as AddonDifficulty]], name, salt)
    game.script, game.at, game.last = turns, 1, steps
    return game
end
