-- Records tests/golden.lua, the games that tests/replay_spec.lua plays over to notice rules that changed.
-- Raise RULES in Game/Replay.lua first. From the repository's root: lua tools/golden.lua

package.path = "./?.lua;" .. package.path
local Addon = require("tools.load")()

local file = assert(io.open("tests/golden.lua", "wb"))
file:write(
    ("-- Made by tools/golden.lua.\nreturn {\n    rules = %d,\n    name = %q,\n"):format(Addon.Replay.RULES, "Murgulp")
)

-- Hunters flee, die and win in them, and a level is cleared; on Hard they use their spells too: most rules have
-- their say.
for difficulty, least in pairs({ normal = 3, hard = 2 }) do
    local game, salt, escapes = nil, 0, 0
    repeat
        salt, escapes = salt + 1, 0
        game = Addon.Game.New(function(_, event)
            if event == "escape" then escapes = escapes + 1 end
        end, difficulty, "Murgulp", salt)
        while game:State() ~= "over" do
            if game.steps % 6 == 0 then game:Turn(Addon.Bot.Steer(game) or 1) end
            game:Step()
        end
    until game.level >= least and (difficulty == "normal" or escapes >= 3)
    local entry = "    {\n        score = %d,\n        level = %d,\n        text = %q,\n    },\n"
    file:write(entry:format(game.score, game.level, Addon.Replay.Save(game)))
end
file:write("}\n")
file:close()
