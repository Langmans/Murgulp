-- The model, the view interface and the controller, loaded by plain Lua 5.1 without a game client. Run
-- from the repository's root.

local FILES = {
    "Locales/enUS.lua",
    "Game/StateMachine.lua",
    "Game/Maze.lua",
    "Game/Hunters.lua",
    "Game/Levels.lua",
    "Game/Game.lua",
    "Game/Replay.lua",
    "Game/Bot.lua",
    "UI/View.lua",
    "UI/Controller.lua",
    "UI/Voices.lua",
    -- Only its colours and icons are of use here.
    "UI/Window.lua",
}

---@return table Addon the namespace the files filled
return function()
    local Addon = { L = {} }
    -- All the locale file asks of AceLocale.
    local env = setmetatable({
        LibStub = function()
            return {
                NewLocale = function()
                    return Addon.L
                end,
            }
        end,
    }, { __index = _G })
    for _, file in ipairs(FILES) do
        setfenv(assert(loadfile(file)), env)("Murgulp", Addon)
    end
    return Addon
end
