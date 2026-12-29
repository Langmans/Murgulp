-- Packs of pictures and sounds of someone's own, for playing without the game's files: a folder each in
-- tools/desktop/packs, or in the folder packs next to the saved scores. The names are in its README.md.
-- A pack answers what art.lua answers.

local FOLDER = "packs"
local SOUNDS = { "ogg", "wav", "mp3" }

---@param love table
---@return table[] packs
return function(love)
    ---@param name string of the folder
    local function Pack(name)
        local pack = { name = name, own = true }
        local images, sources = {}, {}

        local function Data(file)
            local path = ("%s/%s/%s"):format(FOLDER, name, file)
            local data = love.filesystem.read(path)
            return data and love.filesystem.newFileData(data, file)
        end

        ---@param file string
        ---@param settings string how it goes on past its edges
        local function Image(file, settings)
            if images[file] == nil then
                local data = Data(file .. ".png")
                local fine, pixels = pcall(love.image.newImageData, data)
                images[file] = data and fine and love.graphics.newImage(pixels, { mipmaps = true }) or false
                if images[file] then images[file]:setWrap(settings, settings) end
            end
            return images[file] or nil
        end

        function pack.Icon(icon)
            return Image(icon, "clamp")
        end

        ---It has one board, whichever is chosen.
        function pack.Board(_, part)
            return Image(part == 1 and "wall" or "floor", "repeat")
        end

        ---@param sound string its name without the ending
        ---@param kind string "static" for a short one, "stream" for music
        ---@return table? source
        local function Source(sound, kind)
            for _, ending in ipairs(SOUNDS) do
                local data = Data(sound .. "." .. ending)
                if data then return love.audio.newSource(data, kind) end
            end
        end

        ---The sound of something that happened (Game:Tell).
        ---@param event string
        ---@param volume number?
        function pack.Event(event, volume)
            if sources[event] == nil then sources[event] = Source(event, "static") or false end
            if sources[event] then
                sources[event]:stop()
                sources[event]:setVolume(volume or 1)
                sources[event]:play()
            end
        end

        function pack.Step(volume)
            pack.Event("step", volume)
        end

        function pack.Music()
            return Source("music", "stream")
        end

        return pack
    end

    local packs = {}
    for _, name in ipairs(love.filesystem.getDirectoryItems(FOLDER)) do
        if not name:find(".", 1, true) then packs[#packs + 1] = Pack(name) end
    end
    return packs
end
