# The rules

Normal has the speeds and times of the arcade classic, as Jamey Pittman
measured them in his dossier on it. They are in `Game/Levels.lua`.

## Speeds

In shares of full speed, which is 7.5 cells a second here.

| Level | Murloc | Drinking | With bubble | Adventurers | Fleeing | In the tunnel |
|---|---|---|---|---|---|---|
| 1 | 80% | 71% | 90% | 75% | 50% | 40% |
| 2 - 4 | 90% | 79% | 95% | 85% | 55% | 45% |
| 5 - 20 | 100% | 87% | 100% | 95% | 60% | 50% |
| 21 and up | 90% | 79% | 90% | 95% | 60% | 50% |

Drinking potions makes the murloc slower than the adventurers, so they catch up. Where the potions are
gone, it gets away.

## The bubble

| Level | 1 | 2 | 3 | 4 | 5 | 6 | 7 - 8 | 9 | 10 | 11 | 12 - 13 | 14 | 15 - 16 | 17 | 18 | 19 and up |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Seconds | 6 | 5 | 4 | 3 | 2 | 5 | 2 | 1 | 5 | 2 | 1 | 3 | 1 | - | 1 | - |

Without a bubble the adventurers only turn round.

## Rest and hunt

The adventurers rest in their corners and hunt in turns, and turn round at every change.

| Level | Rest | Hunt | Rest | Hunt | Rest | Hunt | Rest | Hunt |
|---|---|---|---|---|---|---|---|---|
| 1 | 7 s | 20 s | 7 s | 20 s | 5 s | 20 s | 5 s | on |
| 2 - 4 | 7 s | 20 s | 7 s | 20 s | 5 s | 1033 s | a blink | on |
| 5 and up | 5 s | 20 s | 5 s | 20 s | 5 s | 1037 s | a blink | on |

## The warrior's charge

With few potions left the warrior gets 5% of full speed faster and no longer rests; with half of those
left, 5% more. On level 1 that is at 14 potions, on level 19 and up at 86: the classic's numbers, scaled
to the 176 potions here.

## Easy and Hard

- **Easy:** Normal, with adventurers that hunt at 90% of their speed, and a bubble that lasts half as
  long again and always at least 3 seconds.
- **Hard:** Normal from level 5 on. The first level is still called level 1.

## What differs from the classic

- The maze is smaller, and so are the speeds in cells.
- The adventurers leave the house after 1, 4 and 7 seconds; in the classic it depends on what was eaten.
- There is no bonus fruit.
- In the classic a few crossings are closed to ghosts going up, and an ambush goes wrong when the player
  faces up. Not here.
