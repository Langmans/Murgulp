-- Plays the game by itself, not very well: to the nearest potion, round the hunters that hunt.

---@param Addon table
---@return fun(game: table): number? dir where to go now
return function(Addon)
    local Maze = Addon.Maze

    ---Whether a cell is on or right beside a hunter that hunts.
    local function danger(game, cell)
        local x, y = Maze.Position(cell)
        for _, hunter in ipairs(game.hunters) do
            local hunterX, hunterY = game:Where(hunter)
            if hunter.machine.name == "hunting" and math.abs(x - hunterX) + math.abs(y - hunterY) < 2.5 then
                return true
            end
        end
        return false
    end

    return function(game)
        local start = game.player.next or game.player.cell
        local first, queue, at = { [start] = 0 }, { start }, 1
        while queue[at] do
            local cell = queue[at]
            at = at + 1
            if game.potions[cell] and first[cell] ~= 0 then return first[cell] end
            for dir = 1, 4 do
                local next = Maze.Next(cell, dir)
                if Maze.IsOpen(next) and not first[next] and not danger(game, next) then
                    first[next] = first[cell] == 0 and dir or first[cell]
                    queue[#queue + 1] = next
                end
            end
        end
    end
end
