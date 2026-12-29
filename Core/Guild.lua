local _, ns = ...

-- The best scores of the guild, over the guild's addon channel (docs/scores.md). Everyone says what
-- their best scores are; who does not know one yet asks for its game, plays that over, unseen, and only
-- takes the score when it comes out the same.
--
--   H:rules:easy:normal:hard:nospells   hello: my best scores, and please say yours
--   O:rules:easy:normal:hard:nospells   my best scores
--   G:rules:name:difficulty    let me have that game of yours
--   R:rules:score:game         the game, as Replay.Save writes it

---@type Addon
local Addon = ns

-- The scores in the order they are said in: a new one goes last, as older versions count them.
---@type AddonDifficulty[]
local SAID = { "easy", "normal", "hard", "nospells" }

local Guild = {} --[[@as AddonGuild]]
Addon.Guild = Guild

-- Seconds before something is said. What is to be said twice meanwhile is said once.
local HELLO_AFTER, ANSWER_AFTER, ANSWER_SPREAD, GAME_AFTER, LOCKED_AGAIN = 15, 3, 10, 3, 60
-- Of a game that is played over, per frame: a few milliseconds.
local STEPS_PER_FRAME = 200
local LONGEST_GAME = 60000 -- letters

---What is about to be said, by its key.
---@type table<string, true>
local waiting = {}
---Scores whose game came out differently, by name and difficulty: not asked for again.
---@type table<string, number>
local refused = {}
---The games to play over.
---@type AddonClaim[]
local claims = {}
-- Shown while there are any.
local checker = CreateFrame("Frame")
checker:Hide()

---Does something later, once however often it is asked for until then.
---@param key string
---@param seconds number
---@param run fun()
local function Later(key, seconds, run)
    if waiting[key] then return end
    waiting[key] = true
    C_Timer.After(seconds, function()
        waiting[key] = nil
        run()
    end)
end

---The saved scores of the guild the player is in.
---@return table<string, table<string, AddonRecord>>? scores per name and difficulty
local function Scores()
    local name, _, _, realm = GetGuildInfo("player")
    if not name then return end
    local guilds = Addon.db.global.guilds
    local key = name .. "-" .. (realm or GetRealmName())
    guilds[key] = guilds[key] or {}
    return guilds[key]
end

---@param record? AddonRecord
---@return number score 0 for none, or one by other rules
local function Score(record)
    return record and record.rules == Addon.Replay.RULES and record.score or 0
end

---@return boolean
local function IsOn()
    return Addon.db.profile.share and IsInGuild()
end

---@param text string
local function Send(text)
    if not IsOn() or C_ChatInfo.InChatMessagingLockdown() then return end
    Addon:SendCommMessage(Addon.NAME, text, "GUILD", nil, "BULK")
end

---Says the player's best scores, after a while when chat is locked now.
---@param kind "H"|"O"
local function SayScores(kind)
    if C_ChatInfo.InChatMessagingLockdown() then
        Later("O", LOCKED_AGAIN, function()
            SayScores(kind)
        end)
        return
    end
    local text = kind .. ":" .. Addon.Replay.RULES
    for _, difficulty in ipairs(SAID) do
        text = text .. ":" .. Score(Addon.db.char.records[difficulty])
    end
    Send(text)
end

---Says hello, soon.
function Guild.Hello()
    Later("H", HELLO_AFTER, function()
        SayScores("H")
    end)
end

---Says the best scores, soon: after a new one, or to answer a hello.
function Guild.Offer()
    Later("O", ANSWER_AFTER + math.random() * ANSWER_SPREAD, function()
        SayScores("O")
    end)
end

---@param name string
---@param difficulty string
---@param score number
---@return boolean
local function IsNews(name, difficulty, score)
    local scores = Scores()
    if not scores or refused[name .. ":" .. difficulty] == score then return false end
    return score > Score(scores[name] and scores[name][difficulty])
end

---Takes a score whose game came out the same, and remembers the others.
---@param claim AddonClaim
---@param game? AddonGame at its end; nil when it was none
local function Settle(claim, game)
    local scores = Scores()
    if not game or game.score ~= claim.score then
        refused[claim.name .. ":" .. claim.difficulty] = claim.score
    elseif scores and IsNews(claim.name, claim.difficulty, claim.score) then
        scores[claim.name] = scores[claim.name] or {}
        scores[claim.name][claim.difficulty] =
            { score = game.score, level = game.level, rules = Addon.Replay.RULES, replay = claim.replay }
        LibStub("AceConfigRegistry-3.0"):NotifyChange(Addon.NAME)
    end
end

---A frame's part of playing the first game over. Not in a fight.
checker:SetScript("OnUpdate", function()
    if InCombatLockdown() then return end
    local claim = claims[1]
    claim.game = claim.game or Addon.Replay.Load(claim.name, claim.replay)
    local game = claim.game
    if game then
        for _ = 1, STEPS_PER_FRAME do
            if game:IsDone() then break end
            game:Step()
        end
        if not game:IsDone() then return end
    end
    table.remove(claims, 1)
    Settle(claim, game)
    checker:SetShown(#claims > 0)
end)

---What to do with each kind of message.
---@type table<string, fun(name: string, rest: string)>
local HEARD = {
    ---@param name string
    ---@param rest string
    O = function(name, rest)
        local i = 0
        for score in rest:gmatch("%d+") do
            i = i + 1
            local difficulty = SAID[i]
            if difficulty and IsNews(name, difficulty, tonumber(score) or 0) then
                Send(("G:%d:%s:%s"):format(Addon.Replay.RULES, name, difficulty))
            end
        end
    end,
    ---@param _ string
    ---@param rest string
    G = function(_, rest)
        local name, difficulty = rest:match("^([^:]+):(%l+)$")
        if name ~= Addon.controller.store.name or Score(Addon.db.char.records[difficulty]) == 0 then return end
        Later("R" .. difficulty, GAME_AFTER, function()
            local record = Addon.db.char.records[difficulty]
            Send(("R:%d:%d:%s"):format(record.rules, record.score, record.replay))
        end)
    end,
    ---@param name string
    ---@param rest string
    R = function(name, rest)
        local scoreText, replay, difficulty = rest:match("^(%d+):((%l+),.*)$")
        local score = tonumber(scoreText)
        if not score or not replay or not difficulty then return end
        if #rest > LONGEST_GAME or not Addon.Levels.IsDifficulty(difficulty) then return end
        if not IsNews(name, difficulty, score) then return end
        for _, claim in ipairs(claims) do
            if claim.name == name and claim.difficulty == difficulty then return end
        end
        claims[#claims + 1] = { name = name, difficulty = difficulty, score = score, replay = replay }
        checker:Show()
    end,
}
---@param name string
---@param rest string
HEARD.H = function(name, rest)
    HEARD.O(name, rest)
    Guild.Offer()
end

---A message on the addon channel. The name of who sent it comes from the server.
---@param _ string the prefix
---@param text string
---@param channel string
---@param sender string
function Addon:OnGuildMessage(_, text, channel, sender)
    if channel ~= "GUILD" or not IsOn() then return end
    local kind, rules, rest = text:match("^(%u):(%d+):(.*)$")
    -- Without the realm: whose client says it and whose hears it write that differently.
    local name = sender:match("^[^-]+")
    if
        not rest
        or not HEARD[kind]
        or tonumber(rules) ~= Addon.Replay.RULES
        or not name
        or name == Addon.controller.store.name
    then
        return
    end
    HEARD[kind](name, rest)
end

---The scores of a difficulty, the best first, the player's own between them.
---@param difficulty AddonDifficulty
---@return AddonRow[]
function Guild.Rows(difficulty)
    ---@type AddonRow[]
    local rows = {}
    ---@param name string
    ---@param record? AddonRecord
    local function Add(name, record)
        if not record or Score(record) == 0 then return end
        rows[#rows + 1] = { name = name, score = record.score, level = record.level, replay = record.replay }
    end
    local own = Addon.controller.store.name
    Add(own, Addon.db.char.records[difficulty])
    for name, records in pairs(Scores() or {}) do
        if name ~= own then Add(name, records[difficulty]) end
    end
    ---@param a AddonRow
    ---@param b AddonRow
    table.sort(rows, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        return a.name < b.name
    end)
    return rows
end
