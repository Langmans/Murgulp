-- What the window looks and sounds like (UI\Window.lua, UI\Voices.lua).

---@return table client logged in, with the window open
local function opened()
    local client = NewClient():login()
    client.Addon.controller:Open()
    client.played = {}
    return client
end

---Everything a race can say, by its sound kit: which race and what.
local function kits(Voices)
    local all = {}
    for race, voices in pairs(Voices.RACES) do
        for sex, voice in ipairs(voices) do
            for what, kit in pairs(voice) do
                assert.is_nil(all[kit], race .. sex .. what)
                all[kit] = { race = race, what = what }
            end
        end
    end
    return all
end

describe("the sounds", function()
    it("know a man and a woman of every race a class can have", function()
        local Voices = NewClient():login().Addon.Voices
        kits(Voices)
        for _, races in pairs(Voices.CLASSES) do
            for _, race in ipairs(races) do
                assert.are.equal(2, #Voices.RACES[race])
            end
        end
        -- As the game has it: no tauren mage.
        assert.are_not.equal("tauren", table.concat(Voices.CLASSES.mage, " "):match("tauren"))
    end)

    it("are Divine Shield being cast and the murloc's cry, and nothing for its end", function()
        local client = opened()
        client.Addon.controller.game.paused = true
        client.Addon.WindowView:OnEvent("shield")
        assert.are.same({ 1489 }, client.played)
        client:advance(1)
        assert.are.same({ 1489, 417 }, client.played)
        client.Addon.WindowView:OnEvent("shieldEnd")
        client:advance(1)
        assert.are.same({ 1489, 417 }, client.played)
    end)

    it("clink for a coin, not for each when they come fast, and not for discs", function()
        local client = opened()
        client.Addon.controller.game.paused = true
        local Maze, view = client.Addon.Maze, client.Addon.WindowView
        local small, big
        for cell in pairs(client.Addon.controller.game.potions) do
            if Maze.Kind(cell) == "o" then
                big = cell
            else
                small = cell
            end
        end
        client:advance(1)
        client.played = {}
        view:OnEvent("potion", small)
        view:OnEvent("potion", small)
        assert.are.same({ 120 }, client.played)
        client:advance(1)
        view:OnEvent("potion", big)
        assert.are.same({ 120 }, client.played)
        view:OnEvent("potion", small)
        assert.are.same({ 120, 120 }, client.played)
        client:advance(1)
        client.Addon.db.profile.look = "discs"
        view:OnEvent("potion", small)
        assert.are.same({ 120, 120 }, client.played)
    end)

    it("are the murloc's own Mrglglgl as a level begins", function()
        local client = opened()
        client.Addon.WindowView:OnEvent("level")
        assert.are.same({ 416 }, client.played)
    end)

    it("let the murloc gurgle with pleasure over who it caught", function()
        local client = opened()
        client.Addon.controller.game.paused = true
        client.Addon.WindowView:OnEvent("slay", 1)
        assert.are.equal(1, #client.played)
        client:advance(1.5)
        assert.are.equal(2, #client.played)
        assert.are.equal(414, client.played[2])
    end)

    it("are a kobold's, a gnoll's, a centaur's and an ogre's when the player wants creatures", function()
        local client = opened()
        client.Addon.controller.game.paused = true
        local foes = client.Addon:GetOptionsTable().args.general.args.foes
        assert.are.equal("adventurers", foes.get())
        foes.set(nil, "creatures")
        client.Addon.WindowView:OnEvent("level")
        for number, kit in ipairs({ 400, 308, 1043, 314 }) do
            client.played = {}
            client.Addon.WindowView:OnEvent("slay", number)
            assert.are.equal(kit, client.played[1])
        end
        client:advance(2)
        client.played = {}
        client.Addon.WindowView:OnEvent("death", 4)
        client:advance(1)
        -- "You no take candle!"
        assert.are.same({ 420, 694 }, client.played)
    end)

    it("let a slain hunter die with the voice of its race", function()
        local client = opened()
        local Voices = client.Addon.Voices
        local known, view = kits(Voices), client.Addon.WindowView
        for number, kind in ipairs(client.Addon.HunterKinds) do
            for _ = 1, 30 do
                view:OnEvent("level")
                client.played = {}
                view:OnEvent("slay", number)
                local said = known[client.played[1]]
                assert.are.equal("death", said.what)
                assert.is_truthy(
                    (" " .. table.concat(Voices.CLASSES[kind.key], " ") .. " "):find(" " .. said.race .. " ")
                )
            end
        end
    end)

    it("can be names too, for who draws the game with voices of its own", function()
        local client = opened()
        for _, voices in pairs(client.Addon.Voices.RACES) do
            for _, voice in ipairs(voices) do
                voice.laugh, voice.rude, voice.cry = "a voice", "a voice", "a voice"
            end
        end
        client.Addon.controller.game.paused = true
        client.played = {}
        function _G.PlaySound(sound)
            client.played[#client.played + 1] = sound
        end
        client.Addon.WindowView:OnEvent("death", 1)
        client:advance(2)
        assert.are.same({ 420, "a voice" }, client.played)
    end)

    it("let who slew the murloc gloat after its last cry, unless the window is gone", function()
        local client = opened()
        local known, said = kits(client.Addon.Voices), {}
        -- Else the hunters play on meanwhile.
        client.Addon.controller.game.paused = true
        for _ = 1, 60 do
            client.Addon.WindowView:OnEvent("level")
            client.played = {}
            client.Addon.WindowView:OnEvent("death", 4)
            assert.are.same({ 420 }, client.played)
            client:advance(1)
            assert.are.equal(2, #client.played)
            said[known[client.played[2]].what] = true
        end
        assert.are.same({ laugh = true, rude = true, cry = true }, said)
        client.played = {}
        client.Addon.WindowView:OnEvent("death", 1)
        client.Addon.controller:Close()
        client:advance(2)
        assert.are.same({ 420 }, client.played)
    end)

    it("come from the game itself, with the hunter it is about", function()
        local client = opened()
        local game = client.Addon.controller.game
        game.machine:Go("playing")
        local mage = game.hunters[4]
        mage.cell, mage.next = game.player.cell, nil
        mage.machine:Go("fleeing")
        client.played = {}
        game:Meet(mage)
        assert.are.equal("death", kits(client.Addon.Voices)[client.played[1]].what)
        mage.machine:Go("hunting")
        game:Meet(mage)
        assert.are.equal(420, client.played[2])
    end)

    it("can be switched off", function()
        local client = opened()
        local sounds = client.Addon:GetOptionsTable().args.general.args.sounds
        assert.is_true(sounds.get())
        sounds.set(nil, false)
        for _, event in ipairs({ "shield", "death", "slay", "cleared", "extraLife" }) do
            client.Addon.WindowView:OnEvent(event, 1)
        end
        client:advance(2)
        assert.are.same({}, client.played)
    end)
end)

describe("the figures", function()
    local function draw(client)
        local controller = client.Addon.controller
        client.Addon.WindowView:Draw(controller.game, 0)
        return client.Addon.WindowView
    end

    ---Each the first race its class can have that is still free, or the last; the mage's first is undead.
    local function cast(client, race, sex)
        client.Addon.Voices.Cast(function(n)
            return n == 2 and (sex or 1) or (race == "last" and n or 1)
        end)
    end

    it("are faces in a ring of the class's colour, a man's or a woman's of the race drawn", function()
        local client = opened()
        cast(client, "first", 2)
        local mage = draw(client).hunters[4]
        assert.are.equal("Interface\\Icons\\Achievement_Character_Undead_Female", mage.icon.texture)
        assert.is_true(mage.body.color[3] > 0.9)
        cast(client, "first", 1)
        assert.are.equal("Interface\\Icons\\Achievement_Character_Undead_Male", draw(client).hunters[4].icon.texture)
    end)

    it("are of four races, never two of the same", function()
        local client = opened()
        local Voices = client.Addon.Voices
        for _ = 1, 200 do
            Voices.Cast(math.random)
            local seen = {}
            for _, face in ipairs(Voices.faces) do
                local race = face:match("^%a+")
                assert.is_nil(seen[race], race)
                seen[race] = true
            end
        end
    end)

    it("move among coins, or among discs when the player wants plain ones", function()
        local client = opened()
        local look = client.Addon:GetOptionsTable().args.general.args.look
        local Maze, view = client.Addon.Maze, client.Addon.WindowView
        local function small()
            for cell, potion in pairs(view.potions) do
                if Maze.Kind(cell) == "." then return potion end
            end
        end
        local size = small():GetWidth()
        assert.are.equal("Interface\\MoneyFrame\\UI-GoldIcon", small().texture)
        look.set(nil, "discs")
        assert.are.equal("Interface\\Buttons\\WHITE8X8", small().texture)
        assert.is_true(small():GetWidth() < size)
        look.set(nil, "races")
        assert.are.equal("Interface\\MoneyFrame\\UI-GoldIcon", small().texture)
        client.atlases = { ["coin-gold"] = true }
        look.set(nil, "classes")
        assert.are.equal("coin-gold", small().atlas)
        look.set(nil, "discs")
        assert.are.same({ 0, 1, 0, 1 }, small().texCoord)
    end)

    it("cuts every figure and coin round once, also in the levels after the first", function()
        local client = opened()
        local controller, view = client.Addon.controller, client.Addon.WindowView
        controller.game:StartLevel(2)
        local round = { view.shield, view.murloc.body, view.murloc.icon, view.hunters[1].class.icon }
        for _, potion in pairs(view.potions) do
            round[#round + 1] = potion
        end
        for _, texture in ipairs(round) do
            assert.are.equal(1, #texture.masks)
            assert.are.equal("Interface\\CharacterFrame\\TempPortraitAlphaMask", texture.masks[1].texture)
            assert.are.equal(texture, texture.masks[1].covers)
        end
    end)

    it("can lose the murloc, or freeze, and a power has its icon and its sound", function()
        local client = opened()
        local game, view = client.Addon.controller.game, client.Addon.WindowView
        draw(client)
        assert.is_false(view.power.body:IsShown())
        for number, kind in ipairs(client.Addon.Powers.ORDER) do
            game.power = { kind = kind, cell = 30, time = 5, progress = 0, dir = 2 }
            draw(client)
            assert.is_true(view.power.icon:IsShown())
            assert.are.equal("Interface\\Icons\\" .. view.ICONS[kind], view.power.icon.texture)
            client.played = {}
            client.Addon.Voices.Play("take", number)
            assert.are.equal(1, #client.played)
        end
        -- It blinks before it goes.
        game.power.time = 0.1
        draw(client)
        assert.is_false(view.power.icon:IsShown())
        game.power, game.haste, game.freeze, game.vanish, game.ward = nil, 1, 1, 1, true
        local hunters = draw(client).hunters
        assert.are.same(view.COLORS.freeze[1], hunters[1].body.color[1])
        assert.are.same(view.COLORS.haste[1], view.murloc.body.color[1])
        assert.is_true(view.murloc.icon.alpha < 1)
        assert.is_true(view.shield:IsShown())
        client.played = {}
        client.Addon.Voices.Play("ward", 1)
        assert.are.same({ 39 }, client.played)
    end)

    it("are creatures when the player wants those, who have no class's icon", function()
        local client = opened()
        client.Addon.db.profile.foes = "creatures"
        cast(client, "first")
        for _, look in ipairs({ "races", "classes" }) do
            client.Addon.db.profile.look = look
            local hunters = draw(client).hunters
            assert.are.equal("Interface\\Icons\\Achievement_Reputation_Ogre", hunters[1].icon.texture)
            assert.are.equal("Interface\\Icons\\INV_Misc_Head_Kobold_01", hunters[4].icon.texture)
        end
        client.Addon.db.profile.foes = "adventurers"
        cast(client, "first")
        assert.are.equal("Interface\\Icons\\ClassIcon_Mage", draw(client).hunters[4].icon.texture)
    end)

    it("have a file or an atlas for every race", function()
        local client = opened()
        local Voices, ICONS = client.Addon.Voices, client.Addon.WindowView.ICONS
        for race in pairs(Voices.RACES) do
            for sex = 1, 2 do
                assert.is_truthy(ICONS[race .. sex], race)
            end
        end
    end)

    it("take the Skyborne's face from the atlas, and the class's icon when the client has none", function()
        local client = opened()
        client.atlases = { ["raceicon128-skyborne-male"] = true }
        cast(client, "last")
        local icon = draw(client).hunters[1].icon
        assert.are.equal("raceicon128-skyborne-male", icon.atlas)
        client.atlases = {}
        cast(client, "first")
        draw(client)
        cast(client, "last")
        assert.are.equal("Interface\\Icons\\ClassIcon_Warrior", draw(client).hunters[1].icon.texture)
    end)

    it("are the classes' icons when the player likes those better; the murloc looks where it moves", function()
        local client = opened()
        client.Addon.db.profile.look = "classes"
        local view = draw(client)
        assert.are.equal("Interface\\Icons\\INV_Misc_Head_Murloc_01", view.murloc.icon.texture)
        assert.are.equal("Interface\\Icons\\ClassIcon_Mage", view.hunters[4].icon.texture)
        assert.is_true(view.murloc.icon.shown)
        assert.is_false(view.murloc.eye.shown)
        local game = client.Addon.controller.game
        game.player.dir = game.Maze.LEFT
        local left = draw(client).murloc.icon.texCoord
        -- The icon itself looks right.
        assert.is_true(left[1] > left[2])
        game.player.dir = game.Maze.RIGHT
        local right = draw(client).murloc.icon.texCoord
        assert.are.equal(left[1], right[2])
        assert.are.equal(left[2], right[1])
        -- Up and down it keeps looking the way it did.
        game.player.dir = game.Maze.UP
        assert.are.same(right, draw(client).murloc.icon.texCoord)
    end)

    it("turn into sheep when they flee, and grey and faint once slain", function()
        local client = opened()
        client.Addon.db.profile.look = "classes"
        local hunter = client.Addon.controller.game.hunters[1]
        hunter.machine:Go("fleeing")
        local icon = draw(client).hunters[1].icon
        assert.are.equal("Interface\\Icons\\Spell_Nature_Polymorph", icon.texture)
        hunter.machine:Go("spirit")
        draw(client)
        assert.are.equal("Interface\\Icons\\ClassIcon_Warrior", icon.texture)
        assert.is_true(icon.desaturated)
        assert.is_true(icon.alpha < 1)
        hunter.machine:Go("hunting")
        draw(client)
        assert.is_false(icon.desaturated)
        assert.are.equal(1, icon.alpha)
    end)

    it("have their class's icon small beside a face, and as sheep their face as well", function()
        local client = opened()
        cast(client, "first")
        local hunter = client.Addon.controller.game.hunters[4]
        local mage = draw(client).hunters[4]
        ---The small icons it has now, without the folder.
        local function badges(state)
            hunter.machine:Go(state)
            draw(client)
            local function name(badge)
                assert.are.equal(badge.icon.shown, badge.ring.shown)
                return badge.icon.shown and badge.icon.texture:match("[^\\]+$") or "-"
            end
            return name(mage.race) .. " " .. name(mage.class)
        end
        assert.are.equal("- ClassIcon_Mage", badges("hunting"))
        assert.are.equal("Achievement_Character_Undead_Male ClassIcon_Mage", badges("fleeing"))
        assert.is_true(mage.class.icon:GetCenter() > mage.icon:GetCenter())
        assert.is_true(mage.race.icon:GetCenter() < mage.icon:GetCenter())
        assert.are.equal("- ClassIcon_Mage", badges("spirit"))
        assert.is_true(mage.class.icon.alpha < 1)
        -- The icon says the class already, but not of a sheep.
        client.Addon.db.profile.look = "classes"
        assert.are.equal("- -", badges("hunting"))
        assert.are.equal("- ClassIcon_Mage", badges("fleeing"))
        -- A creature has no class.
        client.Addon.db.profile.foes = "creatures"
        cast(client, "first")
        assert.are.equal("INV_Misc_Head_Kobold_01 -", badges("fleeing"))
        assert.are.equal("- -", badges("hunting"))
        client.Addon.db.profile.look = "discs"
        assert.are.equal("- -", badges("fleeing"))
    end)

    it("chase and flee around the icon of Divine Shield, which is what it gives", function()
        local client = opened()
        local Maze, view = client.Addon.Maze, client.Addon.WindowView
        for cell, potion in pairs(view.potions) do
            if Maze.Kind(cell) == "o" then
                assert.are.equal("Interface\\Icons\\Spell_Holy_DivineIntervention", potion.texture)
            end
        end
    end)

    it("are plain discs with an eye when the player likes that better", function()
        local client = opened()
        local look = client.Addon:GetOptionsTable().args.general.args.look
        assert.are.equal("races", look.get())
        assert.are.same({ "races", "classes", "discs" }, look.sorting)
        look.set(nil, "discs")
        local view = draw(client)
        assert.is_false(view.murloc.icon.shown)
        assert.is_true(view.murloc.eye.shown)
        assert.is_false(view.hunters[2].icon.shown)
        assert.is_true(view.hunters[2].eye.shown)
    end)
end)

describe("the board", function()
    local WHITE = "Interface\\Buttons\\WHITE8X8"
    ---Everything drawn of the board, by its texture.
    local function drawn(client)
        local byTexture = {}
        for texture in pairs(client.Addon.Boards.pool.active) do
            local list = byTexture[texture.texture] or {}
            byTexture[texture.texture] = list
            list[#list + 1] = texture
        end
        return byTexture
    end

    ---The part of the maze these textures cover, in cells.
    local function area(textures, CELL)
        local sum = 0
        for _, texture in ipairs(textures) do
            sum = sum + texture:GetWidth() * texture:GetHeight() / CELL / CELL
        end
        return sum
    end

    it("is of stone, whose pattern goes on from one wall into the next", function()
        local client = opened()
        local Boards, CELL, Maze = client.Addon.Boards, client.Addon.WindowView.CELL, client.Addon.Maze
        local all = drawn(client)
        local wall, floor = Boards.STONES.blackfathom.wall, Boards.STONES.blackfathom.floor
        assert.are.equal(1, #all[floor])
        assert.are.equal(Maze.WIDTH * Maze.HEIGHT, area(all[floor], CELL))
        local walls = 0
        for cell = 1, Maze.WIDTH * Maze.HEIGHT do
            if Maze.Kind(cell) == "#" then walls = walls + 1 end
        end
        assert.are.equal(walls, area(all[wall], CELL))
        for _, texture in ipairs(all[wall]) do
            local _, _, _, x, y = texture:GetPoint()
            local left, right, top, bottom = unpack(texture.texCoord)
            local size = Boards.REPEAT * CELL
            assert.is_near(x / size, left, 1e-9)
            assert.is_near(-y / size, top, 1e-9)
            assert.is_near(texture:GetWidth() / size, right - left, 1e-9)
            assert.is_near(texture:GetHeight() / size, bottom - top, 1e-9)
            assert.are.equal("REPEAT", texture.wrap)
        end
    end)

    it("is another at once when the player chooses it, without more textures each time", function()
        local client = opened()
        local Boards, option = client.Addon.Boards, client.Addon:GetOptionsTable().args.general.args.board
        assert.are.equal("blackfathom", option.get())
        for _, name in ipairs(option.sorting) do
            assert.is_string(option.values[name])
            assert.is_true(name == "plain" or Boards.STONES[name] ~= nil or Boards.TALL[name] ~= nil)
        end
        option.set(nil, "sunkentemple")
        assert.is_nil(drawn(client)[Boards.STONES.blackfathom.wall])
        assert.is_truthy(drawn(client)[Boards.STONES.sunkentemple.wall])
        option.set(nil, "plain")
        local all = drawn(client)
        assert.is_truthy(all[WHITE])
        assert.is_nil(next(all, next(all)))
        for _, texture in ipairs(all[WHITE]) do
            assert.are.same({ 0, 1, 0, 1 }, texture.texCoord)
        end
        option.set(nil, "sunkentemple")
        local made = #Boards.pool.free
        option.set(nil, "plain")
        option.set(nil, "sunkentemple")
        assert.are.equal(made, #Boards.pool.free)
    end)

    it("can be chosen before the window was ever open", function()
        local client = NewClient():login()
        client.Addon:GetOptionsTable().args.general.args.board.set(nil, "stranglethorn")
        client.Addon.controller:Open()
        assert.is_truthy(drawn(client)[client.Addon.Boards.STONES.stranglethorn.floor])
    end)
end)

describe("a hunter close behind", function()
    ---A window with the warrior so many cells to the right of the murloc, which moves to the left.
    local function chased(cells)
        local client = opened()
        local game = client.Addon.controller.game
        game.machine:Go("playing")
        game.player.dir, game.paused = game.Maze.LEFT, false
        local x, y = game.Maze.Position(game.player.cell)
        for i, hunter in ipairs(game.hunters) do
            hunter.machine:Go(i == 1 and "hunting" or "home")
        end
        game.hunters[1].cell, game.hunters[1].next = game.Maze.Index(x + cells, y), nil
        client.Addon.Voices.Cast(function()
            return 1
        end)
        client.played = {}
        -- Drawn only, so nobody moves.
        local function watch(seconds)
            for _ = 1, seconds * 10 do
                client:advance(0.1)
                client.Addon.WindowView:Draw(game, 0)
            end
        end
        client.Addon.WindowView.frame.scripts.OnUpdate = nil
        return client, game, watch
    end

    it("mocks a murloc that moves away from it, and not again at once", function()
        local human = { [6923] = true, [6919] = true }
        local client, _, watch = chased(3)
        watch(0.5)
        assert.are.same({}, client.played)
        watch(1)
        assert.are.equal(1, #client.played)
        assert.is_true(human[client.played[1]])
        watch(6)
        assert.are.equal(1, #client.played)
        watch(12)
        assert.is_true(#client.played >= 2)
    end)

    it("lets itself be heard as it comes near, once, and not again at once", function()
        local human = { [6923] = true, [6919] = true }
        local client, game, watch = chased(9)
        -- The murloc looks its way, so this is no mocking.
        game.player.dir = game.Maze.RIGHT
        watch(1)
        assert.are.same({}, client.played)
        local far = game.hunters[1].cell
        game.hunters[1].cell = game.player.cell + 4
        watch(1)
        assert.are.equal(1, #client.played)
        assert.is_true(human[client.played[1]])
        -- It goes and comes back.
        for _ = 1, 2 do
            game.hunters[1].cell = far
            watch(1)
            game.hunters[1].cell = game.player.cell + 4
            watch(1)
        end
        assert.are.equal(1, #client.played)
        game.hunters[1].cell = far
        watch(15)
        game.hunters[1].cell = game.player.cell + 4
        watch(1)
        assert.are.equal(2, #client.played)
    end)

    it("says nothing when it is far, or the murloc comes at it, or the game is paused, or it flees", function()
        local client, _, watch = chased(6)
        watch(3)
        assert.are.same({}, client.played)
        local game
        client, game, watch = chased(3)
        game.player.dir = game.Maze.RIGHT
        watch(3)
        assert.are.same({}, client.played)
        game.player.dir, game.paused = game.Maze.LEFT, true
        watch(3)
        assert.are.same({}, client.played)
        game.paused = false
        game.hunters[1].machine:Go("fleeing")
        watch(3)
        assert.are.same({}, client.played)
        client.Addon.db.profile.sounds = false
        game.hunters[1].machine:Go("hunting")
        watch(3)
        assert.are.same({}, client.played)
    end)
end)

describe("the cow", function()
    local ART = "Interface\\AddOns\\" .. TOC_NAME .. "\\Art\\"

    ---@return table client with the window open, as the cow
    ---@return table general the options
    local function cow()
        local client = opened()
        local general = client.Addon:GetOptionsTable().args.general.args
        general.theme.set(nil, "cow")
        client.Addon.controller.game.paused = true
        client.played = {}
        return client, general
    end

    local function draw(client)
        client.Addon.WindowView:Draw(client.Addon.controller.game, 0)
        return client.Addon.WindowView
    end

    it("is who the player becomes at once, in a church, and the murloc again in its cave", function()
        local client, general = cow()
        assert.are.equal("church", general.board.get())
        assert.are.equal(ART .. "cow", draw(client).murloc.icon.texture)
        local faces = {}
        for i, hunter in ipairs(client.Addon.WindowView.hunters) do
            faces[i] = client.Addon.Voices.faces[i]
            assert.are.equal(ART .. faces[i], hunter.icon.texture)
            assert.is_false(hunter.class.icon.shown)
        end
        assert.are.equal("assassin", faces[2])
        general.theme.set(nil, "murloc")
        assert.are.equal("blackfathom", general.board.get())
        local view = draw(client)
        assert.are.equal("Interface\\Icons\\INV_Misc_Head_Murloc_01", view.murloc.icon.texture)
        assert.is_truthy(view.hunters[1].icon.texture:find("^Interface\\Icons\\") or view.hunters[1].icon.atlas)
    end)

    it("is a king while the shrine works, looks where it moves, and is hunted by chickens", function()
        local client = cow()
        local game = client.Addon.controller.game
        game.shield, game.player.dir = 5, game.Maze.LEFT
        game.hunters[2].machine:Go("fleeing")
        local view = draw(client)
        assert.are.equal(ART .. "king", view.murloc.icon.texture)
        assert.are.same({ 1, 0, 0, 1 }, view.murloc.icon.texCoord)
        assert.are.equal(ART .. "chicken", view.hunters[2].icon.texture)
        assert.are.equal(ART .. "assassin", view.hunters[2].race.icon.texture)
    end)

    it("finds a shrine in the church, and a leg in the field", function()
        local client, general = cow()
        local Maze, view = client.Addon.Maze, client.Addon.WindowView
        local function big()
            for cell, potion in pairs(view.potions) do
                if Maze.Kind(cell) == "o" then return potion.texture end
            end
        end
        assert.are.equal(ART .. "shrine", big())
        general.board.set(nil, "field")
        assert.are.equal(ART .. "leg", big())
    end)

    it("moos where the murloc cries, and its hunters keep a voice", function()
        local client = cow()
        local view, played = client.Addon.WindowView, {}
        for _, event in ipairs({ "level", "shield", "slay", "death" }) do
            client.played = {}
            view:OnEvent(event, 1)
            client:advance(1)
            played[event] = client.played
        end
        assert.is_truthy(played.level[1]:find("^moo%-level%-[12]%.ogg$"))
        assert.are.equal(1489, played.shield[1])
        assert.is_truthy(played.shield[2]:find("^moo%-cry"))
        assert.are.equal("number", type(played.slay[1]))
        assert.is_truthy(played.slay[2]:find("^moo%-gurgle"))
        assert.is_truthy(played.death[1]:find("^moo%-death"))
        assert.are.equal("number", type(played.death[2]))
    end)

    it("has a picture and a voice for everyone who can hunt it", function()
        local client = cow()
        local Addon, count = client.Addon, 0
        local theme = Addon.Themes.Get()
        for _, foes in ipairs({ "adventurers", "creatures" }) do
            for _, kind in ipairs(Addon.HunterKinds) do
                for _, one in ipairs(theme[foes][kind.key]) do
                    assert.is_truthy(Addon.Voices.RACES[one.race][one.sex].rude, one.picture)
                    assert.is_truthy(Addon.Themes.Picture(one.picture))
                    assert(io.open("Art/" .. one.picture .. ".tga")):close()
                    count = count + 1
                end
            end
        end
        assert.are.equal(12, count)
    end)

    it("has walls of its own size, as light as they were painted", function()
        local client, general = cow()
        for _, board in ipairs({ "church", "field" }) do
            general.board.set(nil, board)
            local found = 0
            for part in pairs(client.Addon.Boards.pool.active) do
                if part.texture == ART .. board .. "-floor" then
                    found = found + 1
                    assert.are.same({ 1, 1, 1, 1 }, part.color)
                    -- Twice as tall as it is wide.
                    local size = client.Addon.Boards.REPEAT * client.Addon.WindowView.CELL
                    assert.is_near(part:GetHeight() / size / 2, part.texCoord[4], 1e-9)
                end
            end
            assert.are.equal(1, found)
        end
    end)
end)

describe("a hunter that uses its spell", function()
    local SPELLS = {
        { icon = "Ability_Warrior_ShieldWall", kit = 3660 },
        { icon = "Ability_Vanish", kit = 3324 },
        { icon = "Ability_Whirlwind", kit = 1484 },
        { icon = "Spell_Frost_Frost", kit = 2559 },
    }

    it("is the icon of the spell in a ring of its own, with its face beside it; a rogue is hard to see", function()
        local client = opened()
        local Addon = client.Addon
        local view, game = Addon.WindowView, Addon.controller.game
        game.paused, game.shield = true, 60
        for i, spell in ipairs(SPELLS) do
            Addon.Voices.faces[i] = "orc1"
            game.hunters[i].machine:Go("escape")
            view:Draw(game, 0)
            local figure = view.hunters[i]
            assert.are.equal("Interface\\Icons\\" .. spell.icon, figure.icon.texture)
            assert.is_true(figure.race.icon.shown)
            assert.are.equal(view.COLORS.escape[1], figure.body.color[1])
            assert.are.equal(i == 2, (figure.body.color[4] or 1) < 1)
        end
    end)

    it("is heard: the spell, and no in the voice of its race; a creature laughs", function()
        for _, foes in ipairs({ "adventurers", "creatures" }) do
            local client = opened()
            local Addon = client.Addon
            Addon.db.profile.foes = foes
            Addon.WindowView:OnEvent("level")
            for i, spell in ipairs(SPELLS) do
                client.played = {}
                Addon.WindowView:OnEvent("escape", i)
                client:advance(1)
                assert.are.equal(spell.kit, client.played[1])
                assert.are.equal("number", type(client.played[2]))
            end
        end
    end)

    it("is something to brag about, half of the time: a laugh, a chicken, something rude or a cry", function()
        local client = opened()
        local Addon = client.Addon
        Addon.controller.game.paused = true
        local whats, said, quiet = {}, {}, 0
        for _, voices in pairs(Addon.Voices.RACES) do
            for _, voice in ipairs(voices) do
                for what, kit in pairs(voice) do
                    whats[kit] = what
                end
            end
        end
        for _ = 1, 200 do
            client.played = {}
            Addon.WindowView:OnEvent("escape", 1)
            client:advance(1)
            assert.are.equal(2, #client.played)
            client:advance(1)
            local taunt = client.played[3]
            if taunt then
                said[whats[taunt]] = true
            else
                quiet = quiet + 1
            end
        end
        assert.are.same({ laugh = true, chicken = true, rude = true, cry = true }, said)
        assert.is_true(quiet > 50 and quiet < 150)
    end)

    it("has a no for every race and sex", function()
        for race, voices in pairs(opened().Addon.Voices.RACES) do
            for sex = 1, 2 do
                assert.are.equal("number", type(voices[sex].no), race .. sex)
            end
        end
    end)
end)

describe("a hunter's own level", function()
    it("is at its bottom right, in gold as the level begins with which it went up, and not with discs", function()
        local client = opened()
        local view, game = client.Addon.WindowView, client.Addon.controller.game
        game:StartLevel(2)
        view:Draw(game, 0)
        for i, hunter in ipairs(view.hunters) do
            assert.are.equal(game.hunters[i].level, tonumber(hunter.level.text))
            assert.is_true(hunter.level.shown and hunter.levelRing.shown)
            local x, y = hunter.level:GetCenter()
            local middleX, middleY = hunter.icon:GetCenter()
            assert.is_true(x > middleX and y < middleY)
            local gold = view.COLORS[i == game.leveled and "big" or "warning"]
            assert.are.same(gold, { hunter.level.textColor[1], hunter.level.textColor[2], hunter.level.textColor[3] })
        end
        game.machine:Go("playing")
        view:Draw(game, 0)
        assert.are.equal(view.COLORS.warning[3], view.hunters[game.leveled].level.textColor[3])
        client.Addon.db.profile.look = "discs"
        view:Draw(game, 0)
        assert.is_false(view.hunters[1].level.shown or view.hunters[1].levelRing.shown)
    end)
end)

describe("a small spell", function()
    local SMALL = {
        { icon = "Ability_Warrior_Charge", kit = 3330 },
        { icon = "Ability_Rogue_Sprint", kit = 3339 },
        { icon = "Spell_Frost_FreezingBreath", kit = 358889 },
        { icon = "Spell_Arcane_Blink", kit = 3226 },
    }

    it("is a small icon at the hunter's bottom left while it works, and is heard", function()
        local client = opened()
        local view, game = client.Addon.WindowView, client.Addon.controller.game
        game.paused = true
        for i, spell in ipairs(SMALL) do
            local badge = view.hunters[i].spell
            view:Draw(game, 0)
            assert.is_false(badge.icon.shown)
            game.hunters[i].casting = 1
            view:Draw(game, 0)
            assert.are.equal("Interface\\Icons\\" .. spell.icon, badge.icon.texture)
            assert.is_true(badge.icon.shown and badge.ring.shown)
            assert.is_true(badge.icon:GetCenter() < view.hunters[i].icon:GetCenter())
            client.played = {}
            view:OnEvent("spell", i)
            assert.are.same({ spell.kit }, client.played)
        end
    end)

    it("that is a trap lies in the maze, blinks before it goes, and turns the murloc's ring cold", function()
        local client = opened()
        local Addon = client.Addon
        local view, game = Addon.WindowView, Addon.controller.game
        game.paused = true
        view:Draw(game, 0)
        assert.is_false(view.trap.icon.shown)
        game.trap = { cell = Addon.Maze.Index(2, 2), time = 5, progress = 0, dir = 2 }
        view:Draw(game, 0)
        assert.is_true(view.trap.icon.shown)
        assert.are.equal("Interface\\Icons\\Spell_Frost_FreezingBreath", view.trap.icon.texture)
        game.trap.time = 0.4
        view:Draw(game, 0)
        assert.is_false(view.trap.icon.shown)
        game.slowed = 1
        view:Draw(game, 0)
        assert.are.equal(view.COLORS.freeze[1], view.murloc.body.color[1])
        client.played = {}
        view:OnEvent("trapped")
        assert.are.same({ 29 }, client.played)
    end)
end)
