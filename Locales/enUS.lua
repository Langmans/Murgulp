local addonName = ...

-- English, the default: a missing translation falls back to these.
local L = LibStub("AceLocale-3.0"):NewLocale(addonName, "enUS", true)

L.GENERAL = "General"
L.HELP_OPTIONS = "opens or closes the options"
L.HELP_DEMO = "shows how the game plays by itself, or closes it"
L.HELP_PLAY = "opens or closes the game (so does the command by itself)"

L.DIFFICULTY = "Difficulty"
L.DIFFICULTY_DESC = "Normal goes by the rules of the arcade classic. Easy has slower adventurers and a longer "
    .. "Divine Shield, Hard starts as fast as Normal's level 5. Each has its own best score. Another "
    .. "difficulty starts a new game."
L.easy = "Easy"
L.normal = "Normal"
L.hard = "Hard"

L.LOOK = "Look"
L.LOOK_DESC = "The adventurers with the face of their race or the icon of their class, in a ring of their class's colour, or "
    .. "everyone as a plain coloured disc."
L.races = "Faces of their race"
L.classes = "Icons of their class"
L.discs = "Plain discs"
L.SOUNDS = "Sounds"
L.SOUNDS_DESC = "The murloc's cries and the adventurers' voices, as loud as the game's own sound effects. Who they are "
    .. "changes with every level."

L.TELL = "Tell about a cleared level"
L.TELL_DESC = "Sends one chat message for every level you clear. Never for a demo."
L.nobody = "Nobody"
L.guild = "Guild"
L.group = "Party or raid"
L.emote = "Everyone near (emote)"
L.TELL_CHAT = "Mrglglgl! I cleared level %d of %s (%s) with %d points."
L.TELL_EMOTE = "has cleared level %d of %s (%s) with %d points. Mrglglgl!"

L.DEMO_OPTION = "Demo"
L.DEMO_DESC = "The murloc plays by itself. A key to swim ends it; your own game waits, and the best score stays yours."
L.WATCHING = "%s's game (%s)"
L.DEMO = "demo, swim to play yourself"

L.HELP_SCORES = "shows the best scores of your guild"
L.SCORES = "Guild scores"
L.SCORE_ROW = "%d. %s: %d points, level %d"
L.NO_SCORES = "No scores yet."
L.WATCH = "Watch"
L.WATCH_DESC = "Plays the game of %s over in the window."
L.SHARE = "Share best scores with your guild"
L.SHARE_DESC = "With guild members who have the addon too. A score only counts after its game has been played over and "
    .. "came out the same. Off: yours stay with you, and no new ones come in."

L.SCORE = "Score %d"
L.BEST = "Best %d"
L.LIVES = "Lives %d"
L.LEVEL = "Level %d"
L.READY = "Mrglglgl!"
L.CLEARED = "All gone! Level %d..."
L.PAUSED = "Paused - P to go on"
L.OVER = "You were slain - P for a new game"
L.KEYS = "Arrows or WASD: swim   P: pause   Esc: close"

L.FIGHT = "Paused for the fight: type %s to go on."
L.NOT_IN_COMBAT = "Not in combat."
