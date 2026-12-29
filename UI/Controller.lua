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

local Controller = {} --[[@as AddonController]]
Controller.__index = Controller
Addon.Controller = Controller

---@param view AddonView
---@param store AddonGlobal where the best score is kept
---@param random fun(n: number): number
---@return AddonController
function Controller.New(view, store, random)
    return setmetatable({ view = view, store = store, random = random, shown = false }, Controller) --[[@as AddonController]]
end

function Controller:NewGame()
    self.game = Addon.Game.New(function(game, event, cell)
        self:OnGameEvent(game, event, cell)
    end, self.random)
end

---@param game AddonGame
---@param event AddonGameEvent
---@param cell? number
function Controller:OnGameEvent(game, event, cell)
    if event == "level" then
        self.view:ShowLevel(game)
    elseif event == "potion" and cell then
        self.view:TakePotion(cell)
    elseif event == "over" then
        self:KeepBest()
    end
    self.view:OnEvent(event)
end

---Keeps the score when it is the best one; without a game there is nothing to keep.
function Controller:KeepBest()
    if not self.game then return end
    self.store.best = math.max(self.store.best, self.game.score)
end

---Shows the game: the one that was put away, paused, else a new one.
function Controller:Open()
    self.shown = true
    self.view:SetShown(true, self)
    if not self.game then self:NewGame() end
    self:Tick(0)
end

---Puts the game away, paused.
function Controller:Close()
    self.shown = false
    self.game.paused = true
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
    if not dir or self.game.paused or self.game:State() == "over" then return false end
    self.game:Turn(dir)
    return true
end

---A frame: the game moves on by the time that passed, and is drawn.
---@param elapsed number
function Controller:Tick(elapsed)
    self.game:Advance(elapsed)
    self.view:Draw(self.game, math.max(self.store.best, self.game.score))
end
