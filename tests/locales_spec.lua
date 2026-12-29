-- The translations (Locales/): each has every string, and fits where the English one does.

local LANGUAGES = { "deDE", "esES", "frFR", "koKR", "ruRU" }

---The strings a locale file gives.
local function read(locale)
    local strings = {}
    local env = setmetatable({
        LibStub = function()
            return {
                NewLocale = function()
                    return strings
                end,
            }
        end,
    }, { __index = _G })
    setfenv(assert(loadfile("Locales/" .. locale .. ".lua")), env)("Murgulp")
    return strings
end

---What has to be the same in a translation, in its order: %s and its like.
local function marks(text)
    local found = {}
    for mark in text:gmatch("%%.") do
        found[#found + 1] = mark
    end
    return found
end

describe("a translation", function()
    local english = read("enUS")

    it("has every string and no others, with the same placeholders in the same order", function()
        for _, locale in ipairs(LANGUAGES) do
            local strings = read(locale)
            for key, text in pairs(english) do
                assert.is_string(strings[key], locale .. " lacks " .. key)
                assert.are.same(marks(text), marks(strings[key]), locale .. " " .. key)
            end
            for key in pairs(strings) do
                assert.is_string(english[key], locale .. " has " .. key .. ", which is gone")
            end
        end
    end)

    it("fits in a chat message", function()
        for _, locale in ipairs(LANGUAGES) do
            local strings = read(locale)
            local difficulty = strings.normal
            for _, key in ipairs({ "TELL_CHAT", "TELL_EMOTE" }) do
                assert.is_true(#strings[key]:format(99, "Murgulp", difficulty, 9999999) <= 255, locale .. key)
            end
        end
    end)

    it("is what the addon speaks on a client in that language, and English on any other", function()
        local said = { itIT = "Easy", esMX = read("esES").easy }
        for _, locale in ipairs(LANGUAGES) do
            said[locale] = read(locale).easy
        end
        for locale, easy in pairs(said) do
            local client = NewClient({ locale = locale }):login()
            local options = client.Addon:GetOptionsTable().args.general.args
            assert.are.equal(easy, options.difficulty.values.easy, locale)
            client.Addon.controller:Open()
            assert.are.same({}, client.errors)
        end
    end)

    it("can be changed outside the game client, in the texts everyone has already", function()
        local Addon = dofile("tools/load.lua")()
        local L = Addon.L
        Addon.SetLocale("deDE")
        assert.are.equal(read("deDE").easy, L.easy)
        Addon.SetLocale("enUS")
        assert.are.equal("Easy", L.easy)
    end)
end)
