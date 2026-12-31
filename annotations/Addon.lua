---@meta
-- The addon's own types, for the language server only: not in the .toc.

---@class Addon: AceAddon, AceComm-3.0, AceConsole-3.0, AceEvent-3.0
---@field L table<string, string> the texts in the client's language
---@field NAME string the folder's name
---@field SLASH_ALIAS string the slash command's short name
---@field isEra boolean Classic Era rather than WoW: Forever
---@field db AddonDB
---@field StateMachine AddonStateMachine
---@field Maze AddonMaze
---@field Levels AddonLevels
---@field HunterKinds AddonHunterKind[]
---@field HunterStates table<string, AddonHunterState>
---@field Powers AddonPowers
---@field Spells AddonSpells
---@field Game AddonGame
---@field Replay AddonReplay
---@field Bot AddonBot
---@field Guild AddonGuild
---@field View AddonView
---@field Voices AddonVoices
---@field Themes AddonThemes
---@field Random fun(n: number): number
---@field Controller AddonController
---@field WindowView AddonWindowView
---@field Boards AddonBoards
---@field controller AddonController the one of the window
---@field TELL_ORDER AddonTell[]
---@field TellCleared fun(game: AddonGame)
---@field DevOptions? fun(self: Addon): table only in a copy straight from the repository

---@class AddonDB: AceDBObject-3.0
---@field profile AddonProfile
---@field global AddonGlobal
---@field char AddonChar

---@class AddonChar
---@field records table<string, AddonRecord> the best game per difficulty

---@class AddonProfile
---@field difficulty AddonDifficulty
---@field share boolean the best scores with the guild
---@field theme AddonThemeName who the player is
---@field look AddonLook
---@field board string one of Boards.ORDER
---@field foes AddonFoes
---@field sounds boolean
---@field tell AddonTell whom to tell about a cleared level

---@alias AddonTell "nobody"|"guild"|"group"|"emote"

---@class AddonGlobal
---@field bestScores table<AddonDifficulty, number>
---@field guilds table<string, table<string, table<string, AddonRecord>>> per guild, name and difficulty
---@field dev? AddonDevData

---@class AddonDevData
---@field on boolean the dev screenshots are switched on
---@field shots table<string, string> when each kind was shot, which finds its screenshot

---@class AddonRecord
---@field score number
---@field level number
---@field rules number Replay.RULES of the game
---@field replay string the game itself, as text

---@class AddonClaim
---@field name string who says so
---@field difficulty string
---@field score number
---@field replay string
---@field game? AddonGame while it is played over

---@class AddonRow
---@field name string
---@field score number
---@field level number
---@field replay string

---@class AddonGuild
---@field Hello fun()
---@field Offer fun()
---@field Rows fun(difficulty: AddonDifficulty): AddonRow[]

---@class AddonStore
---@field name string the player's
---@field bestScores table<AddonDifficulty, number>
---@field records table<string, AddonRecord> per difficulty

---@class AddonWatched
---@field name string whose game it is
---@field replay string

---@class AddonCommand
---@field args string what it takes, for the list
---@field help string what it does
---@field run fun(rest: string)

---@class AddonState
---@field enter? fun(owner: any, arg?: string|number)
---@field update? fun(owner: any, dt: number, time: number)
---@field leave? fun(owner: any)

---@class AddonStateMachine
---@field owner table
---@field states table<string, AddonState>
---@field name string the state it is in
---@field time number seconds in it
---@field New fun(owner: table, states: table<string, AddonState>): AddonStateMachine
---@field Go fun(self: AddonStateMachine, name: string, arg?: string|number)
---@field Update fun(self: AddonStateMachine, dt: number)

---@class AddonMaze
---@field WIDTH number
---@field HEIGHT number
---@field UP number
---@field LEFT number
---@field DOWN number
---@field RIGHT number
---@field DX number[] per direction
---@field DY number[] per direction
---@field START number the murloc's cell
---@field EXIT number the cell outside the door
---@field HOME number the middle of the house
---@field count { potion: number, big: number }
---@field toExit table<number, number> steps from each cell
---@field toHome table<number, number> steps from each cell
---@field Index fun(x: number, y: number): number
---@field Position fun(cell: number): number, number
---@field Kind fun(cell: number): string
---@field Distance fun(from: number, to: number): number
---@field Next fun(cell: number, dir: number): number?
---@field Opposite fun(dir: number): number
---@field IsOpen fun(cell: number?): boolean

---@alias AddonDifficulty "easy"|"normal"|"nospells"|"hard"

---@class AddonStage
---@field from number the first level
---@field murloc number
---@field drinking number
---@field shielded number
---@field shieldedDrinking number
---@field hunting number
---@field fleeing number
---@field tunnel number
---@field phases number[]

---@class AddonDifficultyRules
---@field ahead number
---@field hunters number
---@field hunting number
---@field shield number
---@field leastShield number seconds
---@field spells boolean
---@field escapes boolean

---@class AddonRules
---@field stage AddonStage
---@field phases number[]
---@field hunting number
---@field shield number seconds
---@field charge number potions left
---@field hunters number the level each hunter starts at
---@field spells boolean whether the hunters have their small spells
---@field escapes boolean whether the hunters have a spell against the shield

---@class AddonLevels
---@field ORDER AddonDifficulty[]
---@field IsDifficulty fun(name: string): boolean
---@field Rules fun(level: number, difficulty: AddonDifficulty): AddonRules

---@alias AddonGameEvent "level"|"potion"|"shield"|"shieldEnd"|"escape"|"slay"|"death"|"extraLife"|"cleared"|"over"|"power"|"powerGone"|"take"|"ward"|"levelUp"|"spell"|"trapped"

---@class AddonActor
---@field cell number where it is, or comes from
---@field next? number the cell it goes to
---@field progress number how far, 0 to 1
---@field dir number

---@class AddonPlayer: AddonActor
---@field wanted? number the direction asked for
---@field game AddonGame

---@class AddonHunterKind
---@field key string
---@field cornerX number where it rests
---@field cornerY number
---@field wait number seconds in the house at the start
---@field escape "hunts"|"flees"|"stands" what it does while its spell against the shield works
---@field target fun(game: AddonGame, hunter: AddonHunter): number, number

---@class AddonHunterState
---@field enter? fun(hunter: AddonHunter)
---@field update? fun(hunter: AddonHunter, dt: number, time: number)
---@field leave? fun(hunter: AddonHunter)
---@field steer? fun(hunter: AddonHunter): number?

---@class AddonHunter: AddonActor
---@field game AddonGame
---@field kind AddonHunterKind
---@field number number its place in Game.hunters
---@field machine AddonStateMachine
---@field wait number seconds to stay in the house
---@field slain boolean during this shield
---@field escaped boolean whether it used its spell on this level
---@field escapeAt? number seconds after it began to flee
---@field level number its own
---@field ready number seconds until its small spell is ready
---@field casting number seconds the small spell still works, or is to be seen

---@class AddonGame
---@field Maze AddonMaze
---@field listener fun(game: AddonGame, event: AddonGameEvent, which?: number)
---@field name string the player's
---@field salt number
---@field chance number what the next draw is made from
---@field steps number done
---@field turns number[] a step and a direction in turns
---@field script? number[] the turns of a recorded game
---@field at number where it is in them
---@field last? number the last step of a recorded game
---@field machine AddonStateMachine
---@field difficulty AddonDifficulty
---@field rules AddonRules of this level
---@field level number
---@field score number
---@field lives number
---@field paused boolean
---@field behind number seconds not played yet
---@field left number potions left
---@field potions table<number, string>
---@field player AddonPlayer
---@field hunters AddonHunter[]
---@field shield number seconds of it left
---@field slain number hunters, during this shield
---@field power? AddonPower the one that lies in the maze
---@field powerAt number the next one comes with so many potions left
---@field took? AddonPowerKind the one taken last, since the round began
---@field tookTime number seconds since
---@field haste number seconds of it left
---@field freeze number seconds of it left
---@field vanish number seconds of it left
---@field ward boolean the next hit does nothing
---@field leveled? number the hunter that went up with this level
---@field trap? AddonTrap the one that lies in the maze
---@field slowed number seconds the murloc is still slow from one
---@field phase number
---@field phaseTime number
---@field New fun(listener: (fun(game: AddonGame, event: AddonGameEvent, which?: number)), difficulty: AddonDifficulty, name: string, salt: number): AddonGame
---@field Random fun(self: AddonGame, n: number): number
---@field IsDone fun(self: AddonGame): boolean
---@field Step fun(self: AddonGame)
---@field Tell fun(self: AddonGame, event: AddonGameEvent, which?: number)
---@field State fun(self: AddonGame): string
---@field StartLevel fun(self: AddonGame, level: number)
---@field PlaceAll fun(self: AddonGame)
---@field IsScattering fun(self: AddonGame): boolean
---@field ShieldTime fun(self: AddonGame): number
---@field Charge fun(self: AddonGame, hunter: AddonHunter): number
---@field PlayerSpeed fun(self: AddonGame): number
---@field HunterSpeed fun(self: AddonGame, hunter: AddonHunter): number
---@field Where fun(self: AddonGame, actor: AddonActor): number, number
---@field Turn fun(self: AddonGame, dir: number)
---@field AddScore fun(self: AddonGame, points: number)
---@field Drink fun(self: AddonGame)
---@field StartShield fun(self: AddonGame)
---@field EndShield fun(self: AddonGame)
---@field IsIce fun(self: AddonGame, cell?: number): boolean
---@field Bump fun(self: AddonGame)
---@field UpdateTimers fun(self: AddonGame, dt: number)
---@field Meet fun(self: AddonGame, hunter: AddonHunter)
---@field Slay fun(self: AddonGame, hunter: AddonHunter)
---@field Play fun(self: AddonGame, dt: number)
---@field Advance fun(self: AddonGame, elapsed: number)

---@alias AddonPowerKind "haste"|"freeze"|"blast"|"vanish"|"ward"

---@class AddonPower: AddonActor
---@field kind AddonPowerKind
---@field time number seconds until it is gone

---@class AddonTrap: AddonActor
---@field time number seconds until it is gone

---@class AddonSpell
---@field use fun(hunter: AddonHunter, dir: number): boolean
---@field lasts number seconds
---@field speed number times its own

---@class AddonSpells
---@field SLOW number times the murloc's speed
---@field Try fun(hunter: AddonHunter, dir: number): boolean
---@field Speed fun(hunter: AddonHunter): number
---@field Clear fun(game: AddonGame)
---@field Update fun(game: AddonGame, dt: number)

---@class AddonPowers
---@field ORDER AddonPowerKind[]
---@field Clear fun(game: AddonGame)
---@field Start fun(game: AddonGame)
---@field Count fun(game: AddonGame)
---@field Update fun(game: AddonGame, dt: number)

---@class AddonReplay
---@field RULES number
---@field Save fun(game: AddonGame): string
---@field Load fun(name: string, text: string, listener?: fun(game: AddonGame, event: AddonGameEvent, which?: number)): AddonGame?

---@class AddonBot
---@field Steer fun(game: AddonGame): number?

---@class AddonView
---@field New fun(view: table): AddonView
---@field SetShown fun(self: AddonView, shown: boolean, controller: AddonController)
---@field ShowLevel fun(self: AddonView, game: AddonGame, kind?: "demo"|"watch")
---@field TakePotion fun(self: AddonView, cell: number)
---@field OnEvent fun(self: AddonView, event: AddonGameEvent, which?: number)
---@field Draw fun(self: AddonView, game: AddonGame, best: number)
---@field Message fun(game: AddonGame): string

---@class AddonVoice
---@field laugh number sound kits
---@field chicken number
---@field death number
---@field rude? number
---@field cry? number
---@field no? number

---@class AddonCreature: AddonVoice
---@field name string its face, a key of ICONS

---@class AddonVoices
---@field CREATURES table<string, AddonCreature> per kind of hunter
---@field hasClasses boolean
---@field RACES table<string, AddonVoice[]> a man and a woman of each
---@field CLASSES table<string, string[]> the races a kind of hunter can be
---@field faces string[]
---@field Cast fun(random: fun(n: number): number)
---@field Recast fun()
---@field Play fun(event: AddonGameEvent, which?: number)
---@field Watch fun(game: AddonGame)

---@alias AddonFoes "adventurers"|"creatures"
---@alias AddonLook "races"|"classes"|"discs"

---@alias AddonThemeName "murloc"|"cow"

---@class AddonThemeFigure
---@field picture string in Art/
---@field race string whose voice it has
---@field sex number

---@class AddonTheme
---@field icons table<string, string> by the name of what the murloc has there: a picture in Art/
---@field sounds table<string, string> the same for sounds
---@field adventurers table<string, AddonThemeFigure[]> per kind of hunter who it can be
---@field creatures table<string, AddonThemeFigure[]>

---@class AddonThemes
---@field ORDER AddonThemeName[]
---@field BOARDS table<string, string>
---@field TAKES number how many there are of each sound
---@field Get fun(): AddonTheme?
---@field Path fun(name: string): string
---@field Picture fun(name: string): string?

---@class AddonStone
---@field wall number|string a file of the game, or a path
---@field floor number|string

---@class AddonBoards
---@field REPEAT number
---@field ORDER string[]
---@field STONES table<string, AddonStone>
---@field PAINTED string[]
---@field TALL table<string, number[]> of the painted ones, the wall and the floor
---@field pool ObjectPool
---@field Draw fun(parent: Frame)

---@class AddonFigure
---@field body Texture the disc, or the ring around the icon
---@field icon Texture
---@field shows? string the icon it has now, a key of ICONS
---@field mirrored boolean
---@field eye Texture

---@class AddonHunterFigure: AddonFigure
---@field class AddonBadge at its top right
---@field race AddonBadge at its top left
---@field spell AddonBadge at its bottom left
---@field level FontString at its bottom right
---@field levelRing Texture

---@class AddonBadge who a hunter is, small
---@field icon Texture
---@field ring Texture
---@field shows? string a key of ICONS

---@class AddonWindowView: AddonView
---@field COLORS table<string, number[]>
---@field CELL number the size of a cell
---@field ICONS table<string, string>
---@field RING_SIZE number in cells
---@field ICON_SIZE number in cells
---@field BADGE_SIZE number in cells
---@field BADGE_RING number in cells
---@field BADGE_AWAY number in cells
---@field Badges fun(hunter: AddonHunter, icon: string, face: string): string?, string?
---@field ApplyLook fun(self: AddonWindowView)
---@field held? boolean whether the game has the keys it is played with, not the character
---@field HoldKeys fun(self: AddonWindowView, held: boolean)
---@field Build fun(self: AddonWindowView, controller: AddonController)
---@field frame Frame
---@field board Frame
---@field title FontString
---@field score FontString
---@field best FontString
---@field lives FontString
---@field level FontString
---@field message FontString
---@field drops ObjectPool
---@field bigs ObjectPool
---@field potions table<number, Texture>
---@field shield Texture
---@field murloc AddonFigure
---@field power AddonFigure
---@field trap AddonFigure
---@field hunters AddonHunterFigure[]

---@class AddonController
---@field DIRECTIONS table<string, number> per key to move, where to
---@field view AddonView
---@field store AddonStore
---@field random fun(n: number): number
---@field difficulty AddonDifficulty of the next new game
---@field shown boolean
---@field game AddonGame nil until it opens, and after a change of difficulty while it is away
---@field New fun(view: AddonView, store: AddonStore, random: (fun(n: number): number), difficulty: AddonDifficulty): AddonController
---@field NewGame fun(self: AddonController)
---@field OnGameEvent fun(self: AddonController, game: AddonGame, event: AddonGameEvent, which?: number)
---@field SetDifficulty fun(self: AddonController, difficulty: AddonDifficulty)
---@field Best fun(self: AddonController): number
---@field demo boolean it plays by itself
---@field own? AddonGame the player's, put aside for the demo
---@field botTime number seconds since the bot looked
---@field OnCleared? fun(game: AddonGame) told when the player cleared a level
---@field watched? AddonWatched the recorded game the demo shows
---@field overTime number seconds since the end of a demo's game
---@field OnRecord? fun() told when there is a new best game
---@field StartDemo fun(self: AddonController, watched?: AddonWatched)
---@field EndDemo fun(self: AddonController)
---@field TakeOver fun(self: AddonController, dir?: number)
---@field PlayDemo fun(self: AddonController, elapsed: number)
---@field KeepBest fun(self: AddonController)
---@field Open fun(self: AddonController)
---@field Close fun(self: AddonController)
---@field Pause fun(self: AddonController)
---@field Key fun(self: AddonController, key: string): boolean
---@field Tick fun(self: AddonController, elapsed: number)
