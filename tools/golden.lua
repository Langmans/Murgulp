-- Records tests/golden.lua, the games that tests/replay_spec.lua plays over to notice rules that changed.
-- Raise RULES in Game/Replay.lua first. From the repository's root: lua tools/golden.lua

package.path = "./?.lua;" .. package.path
local Addon = require("tools.load")()

local file = assert(io.open("tests/golden.lua", "wb"))
file:write(
    ("-- Made by tools/golden.lua.\nreturn {\n    rules = %d,\n    name = %q,\n"):format(Addon.Replay.RULES, "Murgulp")
)

-- Hunters flee, die and win in them, a level is cleared, and they use their spells, on Hard those against the shield
-- too: most rules have their say. Per difficulty the level it gets to, and how often what has to happen.
local WANTED = {
    { difficulty = "normal", level = 3, spell = 3 },
    { difficulty = "hard", level = 2, spell = 3, escape = 3, trapped = 1 },
}
for _, wanted in ipairs(WANTED) do
    local game, salt, seen = nil, 0, nil
    repeat
        salt, seen = salt + 1, { spell = 0, escape = 0, trapped = 0 }
        game = Addon.Game.New(function(_, event)
            if seen[event] then seen[event] = seen[event] + 1 end
        end, wanted.difficulty, "Murgulp", salt)
        while game:State() ~= "over" do
            if game.steps % 6 == 0 then game:Turn(Addon.Bot.Steer(game) or 1) end
            game:Step()
        end
        local isDone = game.level >= wanted.level
        for event, times in pairs(seen) do
            isDone = isDone and times >= (wanted[event] or 0)
        end
    until isDone
    local entry = "    {\n        score = %d,\n        level = %d,\n        text = %q,\n    },\n"
    file:write(entry:format(game.score, game.level, Addon.Replay.Save(game)))
end
file:write("}\n")
file:close()
