local _, ns = ...

-- What a view is: everything the controller asks of one, each doing nothing here. A view is made with
-- View.New and has its own version of what it shows; how that looks is up to the view. The addon's own
-- is the window (Window.lua); tools/text-view.lua draws the same game as text.

---@type Addon
local Addon = ns
local L = Addon.L

-- For so many seconds the view says which power was taken.
local TOOK_SHOWN = 1.2

local View = {} --[[@as AddonView]]
View.__index = View
Addon.View = View

---@param view table its own methods
---@return AddonView
function View.New(view)
    return setmetatable(view, View) --[[@as AddonView]]
end

---Shows or hides the whole view. The controller comes along for the player's keys and the time.
---@param shown boolean
---@param controller AddonController
function View:SetShown(shown, controller) end

---A level begins, or another game comes in its place: the potions are the ones the game has now.
---@param game AddonGame
---@param kind? "demo"|"watch" it plays by itself, or is a recorded one
function View:ShowLevel(game, kind) end

---A potion was drunk.
---@param cell number
function View:TakePotion(cell) end

---Something happened: a moment for a sound or an effect.
---@param event AddonGameEvent
---@param which? number the cell of a potion or a power, the number of the power that was taken, or that of the hunter
function View:OnEvent(event, which) end

---Draws what moves and changes, once per frame.
---@param game AddonGame
---@param best number the best score so far
function View:Draw(game, best) end

---What to say across the maze.
---@param game AddonGame
---@return string text "" while playing and nothing happens
function View.Message(game)
    local state = game:State()
    if state == "over" then return L.OVER end
    if game.paused then return L.PAUSED end
    if state == "ready" then return L.READY end
    if state == "cleared" then return L.CLEARED:format(game.level + 1) end
    if game.took and game.tookTime < TOOK_SHOWN then return L[game.took] end
    return ""
end
