local addonName, ns = ...

-- The options, in the game's own AddOns settings and in a window of their own (`options` of the
-- slash command): the general page, then Profiles.

---@type Addon
local Addon = ns
local L = Addon.L

-- The entries of AceDBOptions' own Profiles page. AceDBOptions hands every addon the same args
-- table, and other addons write into it, so only these are copied.
local PROFILE_OPTIONS = {
    "desc",
    "descreset",
    "reset",
    "current",
    "choosedesc",
    "new",
    "choose",
    "copydesc",
    "copyfrom",
    "deldesc",
    "delete",
}

-- The options' own window: the size it opens at and the least it can be dragged to. AceGUI's
-- frames are shared between addons, so its own least size comes back when the window closes.
local WINDOW_WIDTH, WINDOW_HEIGHT = 560, 520
local MIN_WIDTH, MIN_HEIGHT = 460, 400
local ACEGUI_MIN_WIDTH, ACEGUI_MIN_HEIGHT = 400, 200

-- The AceGUI frames the window has been on, each hooked once.
---@type table<Frame, true>
local hookedFrames = {}

---Gives a frame the window closed on back AceGUI's own least size.
---@param frame Frame
local function ResetBounds(frame)
    frame:SetResizeBounds(ACEGUI_MIN_WIDTH, ACEGUI_MIN_HEIGHT)
end

---The Profiles page: AceDBOptions' group with a copy of only its own entries.
---@return table
local function ProfileOptions()
    local shared = LibStub("AceDBOptions-3.0"):GetOptionsTable(Addon.db)
    -- GetOptionsTable always sets args.
    local sharedArgs = shared.args --[[@as table<string, AceConfig.OptionsTable>]]
    ---@type table<string, AceConfig.OptionsTable>
    local args = {}
    for _, key in ipairs(PROFILE_OPTIONS) do
        args[key] = sharedArgs[key]
    end
    return { type = "group", name = shared.name, desc = shared.desc, handler = shared.handler, order = 100, args = args }
end

---A list to choose one setting of the profile from.
---@param key string of the setting
---@param name string
---@param desc string
---@param order number
---@param choices string[] in order; each is also the key of its text
---@param After? fun(value: string) what else comes with it
---@return AceConfig.OptionsTable
local function Choice(key, name, desc, order, choices, After)
    ---@type table<string, string>
    local values = {}
    for _, choice in ipairs(choices) do
        values[choice] = L[choice]
    end
    return {
        type = "select",
        name = name,
        desc = desc,
        order = order,
        values = values,
        sorting = choices,
        get = function()
            return Addon.db.profile[key] --[[@as string]]
        end,
        ---@param _ table
        ---@param value string
        set = function(_, value)
            Addon.db.profile[key] = value
            if After then After(value) end
            Addon:ApplyProfile()
        end,
    }
end

-- In the order to choose from.
---@type AddonLook[]
local LOOKS = { "races", "classes", "discs" }
local FOES = { "adventurers", "creatures" }

---The boards to choose from, in their order: the view's files come after this one.
---@return string[]
local function BoardNames()
    ---@type string[]
    local names = {}
    for _, list in ipairs({ Addon.Boards.ORDER, Addon.Boards.PAINTED }) do
        for _, board in ipairs(list) do
            names[#names + 1] = board
        end
    end
    return names
end

---Whoever the player becomes brings a board along.
---@param theme string
local function BringBoard(theme)
    Addon.db.profile.board = Addon.Themes.BOARDS[theme]
end

-- As many scores as the page shows per difficulty.
local ROWS = 10

---The scores of a difficulty, each with a button to watch its game.
---@param difficulty AddonDifficulty
---@param order number
---@return table
local function ScoreGroup(difficulty, order)
    ---@type table<string, AceConfig.OptionsTable>
    local args = {}
    for i, row in ipairs(Addon.Guild.Rows(difficulty)) do
        if i > ROWS then break end
        args["row" .. i] = {
            type = "description",
            name = L.SCORE_ROW:format(i, row.name, row.score, row.level),
            width = 1.6,
            order = 2 * i,
        }
        args["watch" .. i] = {
            type = "execute",
            name = L.WATCH,
            desc = L.WATCH_DESC:format(row.name),
            width = 0.6,
            order = 2 * i + 1,
            func = function()
                Addon:Watch(row.name, row.replay)
            end,
        }
    end
    if not next(args) then args.none = { type = "description", name = L.NO_SCORES, order = 1 } end
    return { type = "group", inline = true, name = L[difficulty], order = order, args = args }
end

---The page of the guild's scores.
---@return table
local function ScoreOptions()
    ---@type table<string, table>
    local args = {
        share = {
            type = "toggle",
            name = L.SHARE,
            desc = L.SHARE_DESC,
            width = "full",
            order = 1,
            get = function()
                return Addon.db.profile.share
            end,
            ---@param _ table
            ---@param value boolean
            set = function(_, value)
                Addon.db.profile.share = value
                if value then Addon.Guild.Hello() end
            end,
        },
    }
    for i, difficulty in ipairs(Addon.Levels.ORDER) do
        -- The hardest first.
        args[difficulty] = ScoreGroup(difficulty, 10 - i)
    end
    return { type = "group", name = L.SCORES, order = 2, args = args }
end

---@return table
function Addon:GetOptionsTable()
    return {
        type = "group",
        name = addonName,
        childGroups = "tab",
        args = {
            general = {
                type = "group",
                name = L.GENERAL,
                order = 1,
                args = {
                    desc = { type = "description", name = C_AddOns.GetAddOnMetadata(Addon.NAME, "Notes"), order = 1 },
                    difficulty = Choice("difficulty", L.DIFFICULTY, L.DIFFICULTY_DESC, 2, Addon.Levels.ORDER),
                    theme = Choice("theme", L.THEME, L.THEME_DESC, 2.05, Addon.Themes.ORDER, BringBoard),
                    look = Choice("look", L.LOOK, L.LOOK_DESC, 2.1, LOOKS),
                    board = Choice("board", L.BOARD, L.BOARD_DESC, 2.12, BoardNames()),
                    foes = Choice("foes", L.FOES, L.FOES_DESC, 2.15, FOES),
                    sounds = {
                        type = "toggle",
                        name = L.SOUNDS,
                        desc = L.SOUNDS_DESC,
                        order = 2.2,
                        get = function()
                            return Addon.db.profile.sounds
                        end,
                        ---@param _ table
                        ---@param value boolean
                        set = function(_, value)
                            Addon.db.profile.sounds = value
                        end,
                    },
                    tell = Choice("tell", L.TELL, L.TELL_DESC, 3, Addon.TELL_ORDER),
                    demo = {
                        type = "execute",
                        name = L.DEMO_OPTION,
                        desc = L.DEMO_DESC,
                        order = 4,
                        func = function()
                            Addon:ToggleDemo()
                        end,
                    },
                    -- Only in a copy straight from the repository (Core\Dev.lua).
                    dev = Addon.DevOptions and Addon:DevOptions() or nil,
                },
            },
            scores = ScoreOptions(),
            profiles = ProfileOptions(),
        },
    }
end

function Addon:SetupOptions()
    LibStub("AceConfig-3.0"):RegisterOptionsTable(addonName, function()
        return self:GetOptionsTable()
    end)
    local dialog = LibStub("AceConfigDialog-3.0")
    dialog:SetDefaultSize(addonName, WINDOW_WIDTH, WINDOW_HEIGHT)
    dialog:AddToBlizOptions(addonName, addonName, nil, "general")
    -- Every other tab becomes a page under it, in the window's order.
    ---@type table<string, { name: string, order: number }>
    local tabs = self:GetOptionsTable().args
    ---@type string[]
    local keys = {}
    for key in pairs(tabs) do
        if key ~= "general" then keys[#keys + 1] = key end
    end
    ---@param a string
    ---@param b string
    table.sort(keys, function(a, b)
        return tabs[a].order < tabs[b].order
    end)
    for _, key in ipairs(keys) do
        dialog:AddToBlizOptions(addonName, tabs[key].name, addonName, key)
    end
end

---Opens the options in their own window, which can be moved and resized, or closes it when open.
function Addon:OpenOptions()
    local dialog = LibStub("AceConfigDialog-3.0")
    if dialog.OpenFrames[addonName] then
        dialog:Close(addonName)
        return
    end
    dialog:Open(addonName)
    local frame = dialog.OpenFrames[addonName].frame --[[@as Frame]]
    frame:SetResizeBounds(MIN_WIDTH, MIN_HEIGHT)
    if not hookedFrames[frame] then
        hookedFrames[frame] = true
        frame:HookScript("OnHide", ResetBounds)
    end
end

---Opens the options at the scores.
function Addon:OpenScores()
    local dialog = LibStub("AceConfigDialog-3.0")
    if not dialog.OpenFrames[addonName] then self:OpenOptions() end
    dialog:SelectGroup(addonName, "scores")
end
