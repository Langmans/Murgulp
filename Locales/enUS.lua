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

L.DEMO_OPTION = "Demo"
L.DEMO_DESC = "The murloc plays by itself. A key to swim ends it; your own game waits, and the best score stays yours."
L.DEMO = "demo, swim to play yourself"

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
