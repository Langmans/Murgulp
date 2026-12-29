-- Records tests/golden.lua, the game that tests/replay_spec.lua plays over to notice rules that changed.
-- Raise RULES in Game/Replay.lua first. From the repository's root: lua tools/golden.lua

package.path = "./?.lua;" .. package.path
local Addon = require("tools.load")()

-- Hunters flee, die and win in it, and a level is cleared: most rules have their say.
local game
local salt = 0
repeat
    salt = salt + 1
    game = Addon.Game.New(function() end, "normal", "Murgulp", salt)
    while game:State() ~= "over" do
        if game.steps % 6 == 0 then game:Turn(Addon.Bot.Steer(game) or 1) end
        game:Step()
    end
until game.level >= 3

local file = assert(io.open("tests/golden.lua", "wb"))
file:write(
    ("-- Made by tools/golden.lua.\nreturn {\n    rules = %d,\n    name = %q,\n    score = %d,\n    level = %d,\n"):format(
        Addon.Replay.RULES,
        game.name,
        game.score,
        game.level
    )
)
file:write(("    text = %q,\n}\n"):format(Addon.Replay.Save(game)))
file:close()
