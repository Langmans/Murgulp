local _, ns = ...

-- A small state machine: the game is one (ready, playing, dying...) and so is each hunter (home,
-- hunting, fleeing...). A state is a table with any of enter, update and leave, each called with the
-- machine's owner first.

---@type Addon
local Addon = ns

local StateMachine = {} --[[@as AddonStateMachine]]
StateMachine.__index = StateMachine
Addon.StateMachine = StateMachine

---A machine without a state yet: Go picks the first one.
---@param owner table what the states' functions get
---@param states table<string, AddonState>
---@return AddonStateMachine
function StateMachine.New(owner, states)
    return setmetatable({ owner = owner, states = states, time = 0 }, StateMachine) --[[@as AddonStateMachine]]
end

---Leaves the state it is in and enters another, or the same one again.
---@param name string
---@param arg? string|number for the state's enter
function StateMachine:Go(name, arg)
    local old, new = self.states[self.name], self.states[name]
    if old and old.leave then old.leave(self.owner) end
    self.name, self.time = name, 0
    if new.enter then new.enter(self.owner, arg) end
end

---@param dt number seconds
function StateMachine:Update(dt)
    self.time = self.time + dt
    local state = self.states[self.name]
    if state.update then state.update(self.owner, dt, self.time) end
end
