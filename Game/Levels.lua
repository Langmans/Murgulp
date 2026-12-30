local _, ns = ...

-- How hard each level is. Normal follows the arcade classic, level by level (docs/rules.md); Easy and
-- Hard are made from it. Speeds are shares of full speed, times in seconds.

---@type Addon
local Addon = ns

-- Potions in the classic's maze. Its numbers of potions left are scaled to the maze here.
local CLASSIC_POTIONS = 244

---The speeds from a level on. shielded: the murloc under Divine Shield; the Drinking ones: on its way
---to a potion. phases: in turns the hunters rest in their corners and hunt; after the last one they
---hunt on.
---@type AddonStage[]
local STAGES = {
    {
        from = 1,
        murloc = 0.80,
        drinking = 0.71,
        shielded = 0.90,
        shieldedDrinking = 0.79,
        hunting = 0.75,
        fleeing = 0.50,
        tunnel = 0.40,
        phases = { 7, 20, 7, 20, 5, 20, 5 },
    },
    {
        from = 2,
        murloc = 0.90,
        drinking = 0.79,
        shielded = 0.95,
        shieldedDrinking = 0.83,
        hunting = 0.85,
        fleeing = 0.55,
        tunnel = 0.45,
        phases = { 7, 20, 7, 20, 5, 1033, 1 / 60 },
    },
    {
        from = 5,
        murloc = 1,
        drinking = 0.87,
        shielded = 1,
        shieldedDrinking = 0.87,
        hunting = 0.95,
        fleeing = 0.60,
        tunnel = 0.50,
        phases = { 5, 20, 5, 20, 5, 1037, 1 / 60 },
    },
    {
        from = 21,
        murloc = 0.90,
        drinking = 0.79,
        shielded = 0.90,
        shieldedDrinking = 0.79,
        hunting = 0.95,
        fleeing = 0.60,
        tunnel = 0.50,
        phases = { 5, 20, 5, 20, 5, 1037, 1 / 60 },
    },
}

-- Per level, the last one for every level after it: how long the shield lasts, and with how many
-- potions left the warrior charges.
local SHIELD = { 6, 5, 4, 3, 2, 5, 2, 2, 1, 5, 2, 1, 1, 3, 1, 1, 0, 1, 0 }
local CHARGE = { 20, 30, 40, 40, 40, 50, 50, 50, 60, 60, 60, 80, 80, 80, 100, 100, 100, 100, 120 }

-- ahead: the levels it starts further on. hunters: the level each hunter starts at. hunting, shield: times
-- Normal's. spells: the hunters have their small spells. escapes: and one against the shield.
---@type table<AddonDifficulty, AddonDifficultyRules>
local DIFFICULTIES = {
    easy = { ahead = 0, hunters = 1, hunting = 0.9, shield = 1.5, leastShield = 3, spells = false, escapes = false },
    normal = { ahead = 0, hunters = 1, hunting = 1, shield = 1, leastShield = 0, spells = true, escapes = false },
    nospells = { ahead = 4, hunters = 2, hunting = 1, shield = 1, leastShield = 0, spells = false, escapes = false },
    hard = { ahead = 4, hunters = 2, hunting = 1, shield = 1, leastShield = 0, spells = true, escapes = true },
}

local Levels = {} --[[@as AddonLevels]]
Addon.Levels = Levels

-- In the order to choose from, the hardest last.
Levels.ORDER = { "easy", "normal", "nospells", "hard" }

---@param name string
---@return boolean
function Levels.IsDifficulty(name)
    return DIFFICULTIES[name] ~= nil
end

---@param level number
---@param difficulty AddonDifficulty
---@return AddonRules
function Levels.Rules(level, difficulty)
    local own = DIFFICULTIES[difficulty]
    level = level + own.ahead
    local stage = STAGES[1]
    for _, candidate in ipairs(STAGES) do
        if level >= candidate.from then stage = candidate end
    end
    local maze = Addon.Maze.count
    return {
        stage = stage,
        phases = stage.phases,
        hunting = stage.hunting * own.hunting,
        shield = math.max(SHIELD[math.min(level, #SHIELD)] * own.shield, own.leastShield),
        hunters = own.hunters,
        spells = own.spells,
        escapes = own.escapes,
        charge = CHARGE[math.min(level, #CHARGE)] * (maze.potion + maze.big) / CLASSIC_POTIONS,
    }
end
