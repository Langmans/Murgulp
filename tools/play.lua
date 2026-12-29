-- The game in a terminal, without World of Warcraft. From the repository's root:
--
--   lua tools/play.lua          w, a, s or d and Enter moves the game on a quarter of a second in that
--                               direction, Enter alone goes straight on, q stops
--   lua tools/play.lua --demo   plays by itself, up to two minutes; --demo=10 for ten seconds
--
-- Plain Lua cannot see a key without Enter, so by hand it goes in steps.

package.path = "./?.lua;" .. package.path
local Addon = require("tools.load")()
local STEP = 0.25

math.randomseed(os.time())
local view = require("tools.text-view")(Addon, function(text)
    io.write("\27[H\27[2J", text)
    io.flush()
end, true)
local controller = Addon.Controller.New(view, { best = 0 }, math.random)

local demo = (arg[1] or ""):match("^%-%-demo=?(%d*)$")
if demo then
    local bot, frame = require("tools.bot")(Addon), 0.05
    controller:Open()
    for _ = 1, (tonumber(demo) or 120) / frame do
        local dir = bot(controller.game)
        if dir then controller.game:Turn(dir) end
        controller:Tick(frame)
        if controller.game:State() == "over" then break end
        -- Lua has no sleep.
        local till = os.clock() + frame
        repeat
        until os.clock() >= till
    end
    return
end

controller:Open()
while true do
    io.write("w/a/s/d + Enter, p pause, q quit: ")
    local line = io.read("*l")
    if not line or line == "q" then break end
    if line ~= "" then controller:Key(line:sub(1, 1):upper()) end
    controller:Tick(STEP)
end
