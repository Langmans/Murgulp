-- The game in a terminal, without World of Warcraft. From the repository's root:
--
--   .\tools\play.ps1            live on the keys, in a Windows terminal
--   lua tools/play.lua --demo   plays by itself, up to two minutes; --demo=10 for ten seconds
--   lua tools/play.lua          w, a, s or d and Enter moves the game on a quarter of a second in that
--                               direction, Enter alone goes straight on, p pauses, q stops
--
-- easy, normal, nospells or hard after any of them is the difficulty.
--
-- --live is for play.ps1: a line per frame, with the key pressed in it or none; with the word demo it
-- plays by itself until a key to move.

package.path = "./?.lua;" .. package.path
local Addon = require("tools.load")()
local STEP, FRAME = 0.25, 1 / 30

math.randomseed(os.time())
-- Over the last frame, each line wiped to its end: clearing the screen first would flicker.
local view = require("tools.text-view")(Addon, function(text)
    io.write("\27[H", (text:gsub("\n", "\27[K\n")), "\27[J")
    io.flush()
end, true)

local bestScores, difficulty, mode, seconds = { easy = 0, normal = 0, nospells = 0, hard = 0 }, "normal", nil, nil
local demo = false
for _, word in ipairs(arg) do
    if bestScores[word] then
        difficulty = word
    elseif word == "demo" then
        demo = true
    else
        mode, seconds = word:match("^%-%-(%a+)=?(%d*)$")
    end
end
local controller =
    Addon.Controller.New(view, { name = "Murgulp", bestScores = bestScores, records = {} }, math.random, difficulty)

io.write("\27[2J\27[?25l")
if demo or mode == "demo" then
    controller:StartDemo()
else
    controller:Open()
end

---Moves the game on by the lines typed, until q or the end of them.
---@param step number seconds per line
---@param prompt string
local function Play(step, prompt)
    while true do
        io.write(prompt)
        io.flush()
        local line = io.read("*l")
        if not line or line == "q" then return end
        local key = line:match("%a")
        if key then controller:Key(key:upper()) end
        controller:Tick(step)
    end
end

if mode == "demo" then
    for _ = 1, (tonumber(seconds) or 120) / FRAME do
        controller:Tick(FRAME)
        if controller.game:State() == "over" then break end
        -- Lua has no sleep.
        local till = os.clock() + FRAME
        repeat
        until os.clock() >= till
    end
elseif mode == "live" then
    Play(FRAME, "")
else
    Play(STEP, "w/a/s/d + Enter, p pause, q quit: ")
end
io.write("\27[?25h\n")
