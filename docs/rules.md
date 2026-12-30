# The rules

Normal has the speeds and times of the arcade classic, as Jamey Pittman measured them in
[his dossier on it](https://pacman.holenet.info/). They are in `Game/Levels.lua`. Under each part is where in the dossier it comes from.

## Points

A coin is 10, Divine Shield 50, and those caught in one bubble 200, 400, 800 and 1600.

Source: [The Basics](https://pacman.holenet.info/#CH2_The_Basics).

## Who goes where

| Adventurer | Goes for | Source |
|---|---|---|
| Warrior | where the murloc is | [the first ghost](https://pacman.holenet.info/#CH4_Blinky) |
| Rogue | four cells ahead of it | [the second](https://pacman.holenet.info/#CH4_Pinky) |
| Hunter | two cells ahead of it, and as far again on the other side of that than the warrior is | [the third](https://pacman.holenet.info/#CH4_Inky) |
| Mage | the murloc, but close by his own corner | [the fourth](https://pacman.holenet.info/#CH4_Clyde) |

Fleeing they go anywhere, by chance ([Frightening Behavior](https://pacman.holenet.info/#CH2_Frightening_Behavior)).

## Speeds

In shares of full speed, which is 7.5 cells a second here.

| Level | Murloc | Drinking | With bubble | Adventurers | Fleeing | In the tunnel |
|---|---|---|---|---|---|---|
| 1 | 80% | 71% | 90% | 75% | 50% | 40% |
| 2 - 4 | 90% | 79% | 95% | 85% | 55% | 45% |
| 5 - 20 | 100% | 87% | 100% | 95% | 60% | 50% |
| 21 and up | 90% | 79% | 90% | 95% | 60% | 50% |

Swallowing coins makes the murloc slower than the adventurers, so they catch up. Where the coins are
gone, it gets away.

Source: [table A.1, Level Specifications](https://pacman.holenet.info/#LvlSpecs), and [Speed](https://pacman.holenet.info/#CH2_Speed).

## The bubble

| Level | 1 | 2 | 3 | 4 | 5 | 6 | 7 - 8 | 9 | 10 | 11 | 12 - 13 | 14 | 15 - 16 | 17 | 18 | 19 and up |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Seconds | 6 | 5 | 4 | 3 | 2 | 5 | 2 | 1 | 5 | 2 | 1 | 3 | 1 | - | 1 | - |

Without a bubble the adventurers only turn round.

Source: [table A.1](https://pacman.holenet.info/#LvlSpecs), its times for frightened ghosts.

## Rest and hunt

The adventurers rest in their corners and hunt in turns, and turn round at every change.

| Level | Rest | Hunt | Rest | Hunt | Rest | Hunt | Rest | Hunt |
|---|---|---|---|---|---|---|---|---|
| 1 | 7 s | 20 s | 7 s | 20 s | 5 s | 20 s | 5 s | on |
| 2 - 4 | 7 s | 20 s | 7 s | 20 s | 5 s | 1033 s | a blink | on |
| 5 and up | 5 s | 20 s | 5 s | 20 s | 5 s | 1037 s | a blink | on |

Source: [Scatter, Chase, Repeat](https://pacman.holenet.info/#CH2_Scatter_Chase_Repeat).

## The warrior's charge

With few coins left the warrior gets 5% of full speed faster and no longer rests; with half of those
left, 5% more. On level 1 that is at 14 coins, on level 19 and up at 86: the classic's numbers, scaled
to the 176 coins and shields here.

Source: [table A.1](https://pacman.holenet.info/#LvlSpecs), and [the first ghost](https://pacman.holenet.info/#CH4_Blinky).

## Powers

These are our own, on every difficulty. After 36 to 60 coins one of the five appears, by chance which and where: in a cell without its
coin, at least 5 cells from the murloc. It lies there for 10 seconds, and is worth 100 points. There is one at a time; the next
one waits for as many coins again. They are in `Game/Powers.lua`.

| Power | What it does | How long |
|---|---|---|
| Sprint | the murloc has 130% of its speed | 6 s |
| Frost Nova | the adventurers stand still, and are slain when the murloc touches them | 4 s |
| Goblin Sapper Charge | slays every adventurer outside the house within 8 cells, counted along the paths of a maze without walls | at once |
| Vanish | the adventurers go anywhere, by chance; whom they run into is still slain | 6 s |
| Power Word: Shield | takes one hit; who gave it goes home, for no points | until that hit, or the next round |

Slain by a power they are worth 200, 400, 800 and 1600 too. A death ends whatever still works.

## The adventurers' own levels

Our own as well, on every difficulty. Each adventurer begins at level 1, and on Hard at 2. With every level the murloc clears
one of the four goes up, by chance. Each level gained adds 1% of full speed to how fast it hunts, up to 4%. A death
changes nothing.

### The small spells

From its level 2 on an adventurer that hunts uses its spell as soon as it is ready and of use, on Normal and Hard. It is ready 5
seconds after a round begins, and again after 14 seconds at level 2, 12 at level 3, 10 at level 4 and 8 from level 5 on. They are
in `Game/Spells.lua`; far and near are counted along the paths of a maze without walls.

| Adventurer | Spell | When | What it does |
|---|---|---|---|
| Warrior | Charge | the murloc is 3 to 8 cells ahead in his corridor | 140% of his speed for 0.8 s |
| Rogue | Sprint | it is at least 5 cells away | 125% of his speed for 1.5 s |
| Hunter | Frost Trap | it is at least 5 cells away, and no trap lies there | lies in his cell for 10 s; the murloc that steps in has 70% of its speed for 1.5 s, and with the bubble nothing happens |
| Mage | Blink | the three cells ahead are open, and he lands at least 6 cells from it and not in the tunnel | he is there at once |

`Game/Bot.lua` played 250 games of each with and without the levels and the small spells. On Normal it scored 5161 rather than
5187, and cleared the first level in 85% of the games both ways. On Hard it scored 2453 rather than 2560, and cleared the first
level in 20% rather than 24%, which may be chance. It seldom gets past the third level, so how much they matter after that was not measured.

## Easy and Hard

These are our own too.

- **Easy:** Normal, with adventurers that hunt at 90% of their speed and have no spells, and a bubble that lasts half as
  long again and always at least 3 seconds.
- **Hard:** Normal from level 5 on. The first level is still called level 1. And the adventurers have a spell
  against the bubble.
- **Hard, no spells:** Hard without those spells and without the small ones.

### The spells against the bubble

How much they matter was measured before there were powers and small spells: a bot that looks 2.5 seconds ahead played 420 games of Hard, and the same 420 without
the spells. Without them it scored 10% more (95% certain: 2 to 18%), as it caught 13.0 adventurers a game rather than 11.2.
How far it got hardly changed: it cleared the first level in 92% of the games rather than 90%, and the third in 36% rather
than 31%, differences that may be chance. So they cost points more than lives, and each of the two has its own best score.

On Hard one in three adventurers that begin to flee uses its spell, 0.3 to 0.8 seconds later. It works for three seconds, or
until the bubble bursts, and comes back with the next level. While it works the murloc does not slay that adventurer, and it
does not slay the murloc. When the bubble has not burst by then, the adventurer flees again.

| Adventurer | Spell | Meanwhile |
|---|---|---|
| Warrior | Shield Wall | hunts, at its speed for that |
| Rogue | Vanish | the same, and is hard to see |
| Hunter | Deterrence | flees on |
| Mage | Ice Block | stands still, and is a wall to the murloc |

## What differs from the classic

- The maze is smaller, and so are the speeds in cells: 7.5 a second at full speed, not the 75.76 pixels, or
  about 9.5 cells, of [table A.1](https://pacman.holenet.info/#LvlSpecs).
- The adventurers leave the house after 1, 4 and 7 seconds; in the classic it depends on what was eaten
  ([Home Sweet Home](https://pacman.holenet.info/#CH2_Home_Sweet_Home)).
- The mage backs off within 6 cells, not 8 ([the fourth ghost](https://pacman.holenet.info/#CH4_Clyde)).
- The adventurers have [levels and small spells of their own](#the-adventurers-own-levels).
- In place of the bonus fruit there are [powers](#powers).
- In the classic a few crossings are closed to ghosts going up, and an ambush goes wrong when the player
  faces up ([Areas To Exploit](https://pacman.holenet.info/#CH2_Areas_To_Exploit), [the second ghost](https://pacman.holenet.info/#CH4_Pinky)). Not here.
