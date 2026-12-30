local _, ns = ...

-- What the window lets hear: the game client's own sounds, by their sound kits. Every level each hunter
-- is someone else: a man or a woman of a race its class can have, with the voice of that race. The view
-- draws the lots, not the game, so a recorded game plays the same (docs/scores.md).

---@type Addon
local Addon = ns
---@type AddonMaze
local Maze = Addon.Maze

local Voices = {} --[[@as AddonVoices]]
Addon.Voices = Voices

-- Seconds after Divine Shield is cast before the murloc's own cry, and after a hunter's before the murloc is
-- pleased with itself. It has no laugh; the gurgle it makes to itself comes nearest.
local CRY_AFTER, GURGLE_AFTER = 0.35, 0.7
-- The clink of a coin, and the least seconds between two: they are eaten ten a second.
local COIN, COIN_AGAIN = 120, 0.25
-- Seconds after the murloc's last cry before who slew it has something to say.
local GLOAT_AFTER = 0.9
-- A hunter this near, in cells, mocks a murloc that has swum away from it for so many seconds; then
-- nobody does for a while, by chance up to MOCK_SPREAD longer.
local MOCK_RANGE, MOCK_AFTER, MOCK_AGAIN, MOCK_SPREAD = 4, 1, 8, 6
-- One that comes this near is heard, unless one was just now; and it can be again once it has been this far.
local NEAR, FAR = 5, 7

-- Sound kits: the murloc that has seen you, as a level begins, Divine Shield, the murloc's death, what the client
-- plays for a level and a quest, and the murloc's cry and gurgle.
---@type table<string, number>
local SOUNDS = { level = 416, shield = 1489, death = 420, extraLife = 888, cleared = 878, cry = 417, gurgle = 414 }

-- Per kind of hunter its spell against the shield, as that sounds in the game (SpellVisualKitEffect).
---@type table<string, number>
local SPELLS = { warrior = 3660, rogue = 3324, hunter = 1484, mage = 2559 }
-- The same for its small spell: Charge, Sprint, Frost Trap and Blink; and Freezing Trap when it goes off.
---@type table<string, number>
local SMALL_SPELLS = { warrior = 3330, rogue = 3339, hunter = 358889, mage = 3226 }
local TRAPPED = 29
-- Per power, in the order of Powers.ORDER, that of the spell it looks like: Sprint, Frost Nova, Goblin Sapper Charge,
-- Vanish and Power Word: Shield; and that shield when it breaks.
local POWERS, BROKEN = { 3339, 3076, 3077, 3324, 2562 }, 39
-- Seconds after its spell before a hunter says no.
local NO_AFTER = 0.5
-- And before it brags, half of the time, and with what.
local TAUNT_AFTER = 1.6
---@type string[]
local TAUNTS = { "laugh", "chicken", "rude", "cry" }

-- Sound kits per race, the man's then the woman's: /lol, /chicken, /rude, /cry, /no and dying. The client's own tables have
-- them (EmotesTextSound, CreatureSoundData). The gnome woman's /rude is a dwarf there, so she has none.
Voices.RACES = {
    human = {
        { laugh = 6923, chicken = 6919, rude = 2679, cry = 6921, no = 6165, death = 2944 },
        { laugh = 6918, chicken = 6914, rude = 2691, cry = 6916, no = 6137, death = 2940 },
    },
    orc = {
        { laugh = 6943, chicken = 6939, rude = 2703, cry = 6941, no = 6363, death = 1322 },
        { laugh = 6938, chicken = 6934, rude = 2715, cry = 6936, no = 6354, death = 213 },
    },
    dwarf = {
        { laugh = 6903, chicken = 6899, rude = 2727, cry = 6901, no = 6110, death = 2932 },
        { laugh = 6894, chicken = 6896, rude = 2739, cry = 6895, no = 6100, death = 2928 },
    },
    nightElf = {
        { laugh = 6933, chicken = 6929, rude = 2751, cry = 6931, no = 6183, death = 2959 },
        { laugh = 6928, chicken = 6924, rude = 2763, cry = 6926, no = 6174, death = 2936 },
    },
    undead = {
        { laugh = 6974, chicken = 6970, rude = 2775, cry = 6972, no = 6417, death = 1318 },
        { laugh = 6969, chicken = 6965, rude = 2787, cry = 6967, no = 6408, death = 1364 },
    },
    tauren = {
        { laugh = 6953, chicken = 6949, rude = 2800, cry = 6951, no = 6381, death = 1356 },
        { laugh = 6948, chicken = 6944, rude = 2812, cry = 6946, no = 6372, death = 229 },
    },
    gnome = {
        { laugh = 6913, chicken = 6909, rude = 2837, cry = 6911, no = 6128, death = 3278 },
        { laugh = 6908, chicken = 6904, cry = 6906, no = 6119, death = 3272 },
    },
    troll = {
        { laugh = 6963, chicken = 6959, rude = 2861, cry = 6961, no = 6399, death = 3310 },
        { laugh = 6958, chicken = 6954, rude = 2873, cry = 6956, no = 6390, death = 3304 },
    },
    skyborne = {
        { laugh = 357323, chicken = 357271, rude = 357329, cry = 357273, no = 357324, death = 354617 },
        { laugh = 356874, chicken = 356822, rude = 356880, cry = 356824, no = 356875, death = 354610 },
    },
}

-- The races each class can have in WoW: Forever (CharBaseInfo).
Voices.CLASSES = {
    warrior = { "human", "orc", "dwarf", "nightElf", "undead", "tauren", "gnome", "troll", "skyborne" },
    rogue = { "human", "orc", "dwarf", "nightElf", "undead", "gnome", "troll", "skyborne" },
    hunter = { "human", "orc", "dwarf", "nightElf", "tauren", "troll", "skyborne" },
    mage = { "human", "orc", "undead", "gnome", "troll", "skyborne" },
}

-- Who hunts when the player wants creatures instead, per kind of hunter: its face, and the kits of its cries. The
-- kobold's is "You no take candle!".
---@type table<string, AddonCreature>
Voices.CREATURES = {
    warrior = { name = "ogre", laugh = 396, chicken = 397, death = 400 },
    rogue = { name = "gnoll", laugh = 1015, chicken = 306, death = 308 },
    hunter = { name = "centaur", laugh = 1044, chicken = 1040, death = 1043 },
    mage = { name = "kobold", laugh = 694, chicken = 694, death = 314 },
}

-- Whether the hunters of this level are of a class, so the class's icon fits them.
Voices.hasClasses = true

-- The faces of this level, per hunter: a creature, or a race and 1 for a man or 2 for a woman.
---@type string[]
Voices.faces = {}

---The voices of this level, per hunter.
---@type AddonVoice[]
local cast = {}

---Draws a race that none of the others has, as long as there is one.
---@param races string[]
---@param taken table<string, boolean> gets the new one too
---@param random fun(n: number): number
---@return string
local function DrawRace(races, taken, random)
    local free = {}
    for _, race in ipairs(races) do
        if not taken[race] then free[#free + 1] = race end
    end
    local from = free[1] and free or races
    local race = from[random(#from)]
    taken[race] = true
    return race
end

-- The theme this level's hunters are of.
local castTheme ---@type AddonThemeName?

---Draws who the hunters are.
---@param random fun(n: number): number
function Voices.Cast(random)
    local profile = Addon.db.profile --[[@as AddonProfile]]
    local theme, foes = Addon.Themes.Get(), profile.foes
    castTheme = profile.theme
    Voices.hasClasses = not theme and foes ~= "creatures"
    local taken = {}
    for i, kind in ipairs(Addon.HunterKinds) do
        if theme then
            local list = (foes == "creatures" and theme.creatures or theme.adventurers)[kind.key]
            local one = list[random(#list)]
            Voices.faces[i], cast[i] = one.picture, Voices.RACES[one.race][one.sex]
        elseif Voices.hasClasses then
            local race, sex = DrawRace(Voices.CLASSES[kind.key], taken, random), random(2)
            cast[i], Voices.faces[i] = Voices.RACES[race][sex], race .. sex
        else
            local creature = Voices.CREATURES[kind.key]
            cast[i], Voices.faces[i] = creature, creature.name
        end
    end
end

---Draws them again when the player has become someone else since.
function Voices.Recast()
    if castTheme ~= Addon.db.profile.theme then Voices.Cast(Addon.Random) end
end

---A sound of the player's own, or of the theme.
---@param name string a key of SOUNDS
local function PlayOwn(name)
    local theme = Addon.Themes.Get()
    local file = theme and theme.sounds[name]
    if file then
        PlaySoundFile(Addon.Themes.Path(("%s-%d.ogg"):format(file, math.random(Addon.Themes.TAKES))), "SFX")
    else
        PlaySound(SOUNDS[name])
    end
end

---@param sound number|string a key of SOUNDS, or a sound kit; who draws the game by itself can have names for those
---@param seconds number
local function PlayLater(sound, seconds)
    C_Timer.After(seconds, function()
        if not Addon.controller.shown then return end
        if SOUNDS[sound] then
            PlayOwn(sound --[[@as string]])
        else
            PlaySound(sound --[[@as number]])
        end
    end)
end

local nextCoin = 0

---A small potion is a coin, unless the player wants plain discs.
---@param cell number
local function PlayCoin(cell)
    local now = GetTime()
    if now < nextCoin or Maze.Kind(cell) == "o" or Addon.db.profile.look == "discs" then return end
    nextCoin = now + COIN_AGAIN
    PlaySound(COIN)
end

---The sound of an event, if it has one.
---@param event AddonGameEvent
---@param which? number the cell of a potion, or the number of the hunter or the power it is about
function Voices.Play(event, which)
    if not Addon.db.profile.sounds then return end
    if SOUNDS[event] then PlayOwn(event) end
    if event == "potion" then
        PlayCoin(which --[[@as number]])
        return
    end
    if event == "take" then
        PlaySound(POWERS[which])
        return
    end
    if event == "ward" then PlaySound(BROKEN) end
    if event == "trapped" then PlaySound(TRAPPED) end
    if event == "shield" then PlayLater("cry", CRY_AFTER) end
    local voice = which and cast[which]
    if not voice then return end
    if event == "slay" then
        PlaySound(voice.death)
        PlayLater("gurgle", GURGLE_AFTER)
    elseif event == "spell" then
        PlaySound(SMALL_SPELLS[Addon.HunterKinds[which].key])
    elseif event == "escape" then
        PlaySound(SPELLS[Addon.HunterKinds[which].key])
        PlayLater(voice.no or voice.laugh, NO_AFTER)
        if math.random(2) == 1 then PlayLater(voice[TAUNTS[math.random(#TAUNTS)]] or voice.laugh, TAUNT_AFTER) end
    elseif event == "death" then
        -- A creature only laughs.
        local mood = math.random(3)
        PlayLater(mood == 1 and voice.rude or mood == 2 and voice.cry or voice.laugh, GLOAT_AFTER)
    end
end

---Whether the murloc moves away from a hunter that is close.
---@param game AddonGame
---@param hunter AddonHunter
---@return boolean
local function RunsFrom(game, hunter)
    local player = game.player
    if hunter.machine.name ~= "hunting" or Maze.Distance(player.cell, hunter.cell) > MOCK_RANGE then return false end
    local x, y = Maze.Position(player.cell)
    local hunterX, hunterY = Maze.Position(hunter.cell)
    local across, down = x - hunterX, y - hunterY
    return across * Maze.DX[player.dir] + down * Maze.DY[player.dir] > 0
end

---The hunter the murloc runs from, since when, and until when nobody mocks it.
local chaser ---@type number?
local since, quietUntil = 0, 0
---Per hunter whether it was far a moment ago.
---@type table<number, boolean>
local wasFar = {}

---@param voice AddonVoice
local function Speak(voice)
    PlaySound(math.random(2) == 1 and voice.laugh or voice.chicken)
    quietUntil = GetTime() + MOCK_AGAIN + math.random() * MOCK_SPREAD
end

---Lets a hunter be heard as it comes near.
---@param game AddonGame
local function Lurk(game)
    for number, hunter in ipairs(game.hunters) do
        local distance = Maze.Distance(game.player.cell, hunter.cell)
        if distance >= FAR then
            wasFar[number] = true
        elseif distance <= NEAR and wasFar[number] then
            wasFar[number] = false
            if hunter.machine.name == "hunting" and GetTime() >= quietUntil then Speak(cast[number]) end
        end
    end
end

---Looks, every frame, whether a hunter has something to say about a murloc that runs.
---@param game AddonGame
function Voices.Watch(game)
    if not Addon.db.profile.sounds or game.paused or game:State() ~= "playing" then
        chaser = nil
        for number in pairs(wasFar) do
            wasFar[number] = false
        end
        return
    end
    Lurk(game)
    local now = GetTime()
    if chaser and RunsFrom(game, game.hunters[chaser]) then
        if now - since < MOCK_AFTER or now < quietUntil then return end
        Speak(cast[chaser])
        return
    end
    chaser = nil
    for number, hunter in ipairs(game.hunters) do
        if RunsFrom(game, hunter) then
            chaser, since = number, now
            return
        end
    end
end
