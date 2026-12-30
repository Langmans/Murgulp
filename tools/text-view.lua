-- A view of the game as text, for outside the game client: a character per cell. The same interface as
-- the addon's window (UI/View.lua), given to the same controller.
--
--   # wall   . potion   o big potion   M murloc (U with Divine Shield)
--   W R H N  warrior, rogue, hunter, mage   f one that flees   " a spirit   x a trap

local LETTERS = { warrior = "W", rogue = "R", hunter = "H", mage = "N" }
local COLORS = {
    ["#"] = "36",
    ["."] = "31",
    ["o"] = "93",
    M = "92",
    U = "30;103",
    W = "33",
    R = "93",
    H = "32",
    N = "96",
    f = "94",
    x = "96",
    ['"'] = "90",
}

---@param Addon table the addon's namespace
---@param write fun(text: string) gets a whole frame
---@param color boolean? with the colours of a terminal
---@return table view
return function(Addon, write, color)
    local Maze = Addon.Maze
    local view = Addon.View.New({ potions = {}, events = {} })

    function view:ShowLevel(game)
        self.potions = {}
        for cell in pairs(game.potions) do
            self.potions[cell] = Maze.Kind(cell)
        end
    end

    function view:TakePotion(cell)
        self.potions[cell] = nil
    end

    function view:OnEvent(event)
        self.events[#self.events + 1] = event
    end

    function view:Draw(game, best)
        local chars = {}
        for cell = 1, Maze.WIDTH * Maze.HEIGHT do
            local kind = Maze.Kind(cell)
            chars[cell] = self.potions[cell] or ((kind == "#" or kind == "-") and kind) or " "
        end
        local function put(actor, char)
            local x, y = game:Where(actor)
            local column = (math.floor(x + 0.5) - 1) % Maze.WIDTH + 1
            chars[Maze.Index(column, math.floor(y + 0.5))] = char
        end
        if game.trap then put(game.trap, "x") end
        for _, hunter in ipairs(game.hunters) do
            local state = hunter.machine.name
            put(hunter, state == "fleeing" and "f" or state == "spirit" and '"' or LETTERS[hunter.kind.key])
        end
        put(game.player, game.shield > 0 and "U" or "M")

        local lines = { ("Score %d  Best %d  Lives %d  Level %d"):format(game.score, best, game.lives, game.level) }
        for y = 1, Maze.HEIGHT do
            local row = {}
            for x = 1, Maze.WIDTH do
                local char = chars[Maze.Index(x, y)]
                if color then
                    -- Two characters wide, which is about square in a terminal.
                    local cell = char == "#" and "##" or char .. " "
                    row[x] = COLORS[char] and ("\27[%sm%s\27[0m"):format(COLORS[char], cell) or cell
                else
                    row[x] = char
                end
            end
            lines[#lines + 1] = table.concat(row)
        end
        lines[#lines + 1] = self.Message(game)
        write(table.concat(lines, "\n") .. "\n")
    end

    return view
end
