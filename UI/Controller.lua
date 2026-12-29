local _, ns = ...

-- The controller: takes the player's keys and the time to the game (the model), and what happens in the
-- game to the view. It knows neither the rules nor how anything looks.

---@type Addon
local Addon = ns
---@type AddonMaze
local Maze = Addon.Maze

---@type table<string, number>
local DIRECTIONS = {
    UP = Maze.UP,
    LEFT = Maze.LEFT,
    DOWN = Maze.DOWN,
    RIGHT = Maze.RIGHT,
    W = Maze.UP,
    A = Maze.LEFT,
    S = Maze.DOWN,
    D = Maze.RIGHT,
}

-- The demo: seconds between two looks of the bot, and before the next game after the last life.
local BOT_EVERY, DEMO_AGAIN = 0.1, 3

local Controller = {} --[[@as AddonController]]
Controller.__index = Controller
Addon.Controller = Controller

---@param view AddonView
---@param store AddonGlobal where the best scores are kept
---@param random fun(n: number): number
---@param difficulty AddonDifficulty
---@return AddonController
function Controller.New(view, store, random, difficulty)
    local controller = { view = view, store = store, random = random, difficulty = difficulty }
    controller.shown, controller.demo, controller.botTime = false, false, 0
    return setmetatable(controller, Controller) --[[@as AddonController]]
end

function Controller:NewGame()
    self.game = Addon.Game.New(function(game, event, cell)
        self:OnGameEvent(game, event, cell)
    end, self.random, self.difficulty)
end

---Lets the game play by itself. The player's own game is put aside.
function Controller:StartDemo()
    if not self.demo then
        self:KeepBest()
        self.demo, self.own = true, self.game
    end
    self.game = nil --[[@as AddonGame]]
    if self.shown then
        self:NewGame()
    else
        self:Open()
    end
end

---Ends the demo, back to the player's own game when that is not over.
function Controller:EndDemo()
    local own = self.own
    self.demo, self.own = false, nil
    self.game = (own and own:State() ~= "over" and own or nil) --[[@as AddonGame]]
end

---A key to swim during the demo: the player takes over, with the own game, paused, or a new one.
---@param dir number
function Controller:TakeOver(dir)
    self:EndDemo()
    if self.game then
        self.game.paused = true
        self.view:ShowLevel(self.game, false)
    else
        self:NewGame()
        self.game:Turn(dir)
    end
end

---Another difficulty takes a new game: at once and paused when the game is shown, else when it opens.
---@param difficulty AddonDifficulty
function Controller:SetDifficulty(difficulty)
    if difficulty == self.difficulty then return end
    self:KeepBest()
    self.difficulty = difficulty
    self.game = nil --[[@as AddonGame]]
    self.own = nil
    if not self.shown then return end
    self:NewGame()
    self.game.paused = true
end

---The best score at the game's difficulty, the one going on counted too, but not a demo's.
---@return number
function Controller:Best()
    local best = self.store.bestScores[self.game.difficulty]
    return self.demo and best or math.max(best, self.game.score)
end

---@param game AddonGame
---@param event AddonGameEvent
---@param cell? number
function Controller:OnGameEvent(game, event, cell)
    if event == "level" then
        self.view:ShowLevel(game, self.demo)
    elseif event == "potion" and cell then
        self.view:TakePotion(cell)
    elseif event == "cleared" and self.OnCleared and not self.demo then
        self.OnCleared(game)
    elseif event == "over" then
        self:KeepBest()
    end
    self.view:OnEvent(event)
end

---Keeps the score when it is the best one; without a game there is nothing to keep.
function Controller:KeepBest()
    if not self.game then return end
    self.store.bestScores[self.game.difficulty] = self:Best()
end

---Shows the game: the one that was put away, paused, else a new one.
function Controller:Open()
    self.shown = true
    self.view:SetShown(true, self)
    if not self.game then self:NewGame() end
    self:Tick(0)
end

---Puts the game away, paused; a demo ends.
function Controller:Close()
    self.shown = false
    if self.demo then self:EndDemo() end
    if self.game then self.game.paused = true end
    self:KeepBest()
    self.view:SetShown(false, self)
end

---Pauses or goes on; after the last life, a new game.
function Controller:Pause()
    if self.game:State() == "over" then
        self:NewGame()
    else
        self.game.paused = not self.game.paused
    end
end

---A key the player pressed. While the game is paused or over, the keys to move are not the game's.
---@param key string as the game client names it
---@return boolean used
function Controller:Key(key)
    if key == "ESCAPE" then
        self:Close()
        return true
    elseif key == "P" then
        self:Pause()
        return true
    end
    local dir = DIRECTIONS[key]
    if dir and self.demo then
        self:TakeOver(dir)
        return true
    end
    if not dir or self.game.paused or self.game:State() == "over" then return false end
    self.game:Turn(dir)
    return true
end

---The demo's part of a frame: the bot steers, and after the last life the next game begins.
---@param elapsed number
function Controller:PlayDemo(elapsed)
    local game = self.game
    if game:State() == "over" then
        if game.machine.time >= DEMO_AGAIN then self:NewGame() end
        return
    end
    self.botTime = self.botTime + elapsed
    if game.paused or self.botTime < BOT_EVERY then return end
    self.botTime = 0
    local dir = Addon.Bot.Steer(game)
    if dir then game:Turn(dir) end
end

---A frame: the game moves on by the time that passed, and is drawn.
---@param elapsed number
function Controller:Tick(elapsed)
    if self.demo then self:PlayDemo(elapsed) end
    self.game:Advance(elapsed)
    self.view:Draw(self.game, self:Best())
end
