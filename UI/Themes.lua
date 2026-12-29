local _, ns = ...

-- Who the player is: the murloc, or a cow among the heroes of another world, with a church for a maze. What a theme
-- does not have of its own is the murloc's. Its pictures and sounds are in Art/ (tools/cow.py).

---@type Addon
local Addon = ns

local Themes = {
    ORDER = { "murloc", "cow" },
    -- The board that comes with each.
    BOARDS = { murloc = "blackfathom", cow = "church" },
} --[[@as AddonThemes]]
Addon.Themes = Themes

---@type AddonTheme
local COW = {
    icons = { murloc = "cow", king = "king", fleeing = "chicken", big = "shrine" },
    -- Each as many times as TAKES says.
    sounds = { level = "moo-level", cry = "moo-cry", gurgle = "moo-gurgle", death = "moo-death" },
    -- Per kind of hunter who it can be: a picture, and the race and sex whose voice it has.
    adventurers = {
        warrior = { { picture = "barbarian", race = "orc", sex = 1 }, { picture = "paladin", race = "human", sex = 1 } },
        rogue = { { picture = "assassin", race = "undead", sex = 2 } },
        hunter = { { picture = "amazon", race = "nightElf", sex = 2 }, { picture = "druid", race = "dwarf", sex = 1 } },
        mage = {
            { picture = "sorceress", race = "human", sex = 2 },
            { picture = "necromancer", race = "undead", sex = 1 },
            { picture = "warlock", race = "troll", sex = 1 },
        },
    },
    creatures = {
        warrior = { { picture = "doomknight", race = "orc", sex = 1 } },
        rogue = { { picture = "venomlord", race = "troll", sex = 1 } },
        hunter = { { picture = "oblivionknight", race = "undead", sex = 1 } },
        mage = { { picture = "stormcaster", race = "tauren", sex = 1 } },
    },
}
Themes.TAKES = 2

-- In a field lies the leg that opens the way to the cows.
local FIELD_BIG = "leg"

---@type table<string, true> what is a picture in Art/
local isOwn = { [FIELD_BIG] = true }
for _, icon in pairs(COW.icons) do
    isOwn[icon] = true
end
for _, foes in ipairs({ COW.adventurers, COW.creatures }) do
    for _, list in pairs(foes) do
        for _, one in ipairs(list) do
            isOwn[one.picture] = true
        end
    end
end

---@return AddonTheme? theme nil for the murloc
function Themes.Get()
    return Addon.db.profile.theme == "cow" and COW or nil
end

---A file in Art/, as the game wants it.
---@param name string
---@return string
function Themes.Path(name)
    return "Interface\\AddOns\\" .. Addon.NAME .. "\\Art\\" .. name
end

---The picture a theme has of its own.
---@param name string a figure, or a key of the window's ICONS
---@return string? path nil when the game's own icon is shown
function Themes.Picture(name)
    local theme = Themes.Get()
    if theme and name == "big" and Addon.db.profile.board == "field" then
        name = FIELD_BIG
    elseif theme then
        name = theme.icons[name] or name
    end
    return isOwn[name] and Themes.Path(name) or nil
end
