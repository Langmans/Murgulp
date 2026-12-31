# Murgulp

[![CI](https://github.com/Langmans/Murgulp/actions/workflows/ci.yml/badge.svg)](https://github.com/Langmans/Murgulp/actions/workflows/ci.yml)
![Coverage](https://img.shields.io/badge/coverage-100%25-brightgreen)
![WoW Forever](https://img.shields.io/badge/WoW-Forever%20(16001)-c79c6e)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

> [!NOTE]
> **Inspiration:** my brother. I was telling him about the addons I make, and that people build minigames in World of Warcraft
> too. Then he asked whether that old arcade game was in it yet, the one with the maze, the dots and the four ghosts. We could
> not find one, so now there is a murloc.

A maze game with a murloc, in a window in World of Warcraft: slurp up all the gold while four
adventurers hunt you. Divine Shield lies there four times: for a few seconds they flee, and you can catch
them.

![The maze: the murloc in its bubble, and adventurers fleeing from it](docs/game.svg)

## Playing

`/gulp` (or `/murgulp`) opens the game and puts it away, paused.

| Key | |
|---|---|
| Arrows or W A S D | move |
| P | pause, go on, or a new game |
| Tab | the game plays by itself, and back |
| Esc | close |

`/gulp demo`, or Tab, lets the murloc play by itself. Tab or a key to move ends the demo; your own game waits
for you, and your best score stays yours.

Your character stands still while you play, and walks again when the game is paused. Every other key keeps
doing what it does. In a fight the game pauses and closes by itself.

| Adventurer | Hunts by |
|---|---|
| Warrior (brown) | charging straight at you |
| Rogue (yellow) | cutting you off from ahead |
| Hunter (green) | coming from the other side than the warrior |
| Mage (blue) | keeping at range: close by, he backs off to his corner |

In a ring of that colour is a face, with the class's icon small beside it; a sheep on the run has both small: every level each of them is someone else, a man or a woman of a race the class can have, four different races, with
that race's voice: now and then you hear them come near, close behind a murloc that moves away they laugh or do the chicken, whoever slays you laughs, is
rude about it or cries for you, not meaning it, and slain they die as that race does.

Or have creatures hunt you, in the same four ways: an ogre, a gnoll, a centaur, and a kobold who does not want you
to take his candle (`/gulp options`).

Each has a level of its own, the number at the bottom right of its face. With every level you clear one of the four goes up,
by chance: its number is gold as the next level begins, and it is a little faster. From level 2 on it has a small spell,
which comes back sooner with every level after that. You see its icon at the bottom left of the face, and hear it:

| Adventurer | Spell | |
|---|---|---|
| Warrior | Charge | a dash at you when he sees you down the corridor |
| Rogue | Sprint | faster for a moment, when you are far away |
| Hunter | Frost Trap | lies there for ten seconds, and slows you for a moment; not in your bubble |
| Mage | Blink | three cells ahead at once, never right beside you |

Not on Easy, nor on Hard without spells.

### Or a cow

`/gulp options`, *Who you are*: a cow in a church, hunted by a barbarian, a paladin, an assassin, an amazon, a druid, a
sorceress, a necromancer or a warlock; or with *Creatures* by a doom knight and three more of his kind. A shrine makes the
cow a king, and them chickens. The field, the other board that comes with it, has a leg for a shrine. The rules are the same.

![The cow as a king in the church, and the heroes as chickens](docs/cow.svg)

A coin is 10 points, Divine Shield 50. Adventurers caught in one bubble are worth 200, 400, 800 and 1600.
Now and then a power lies where the coins are gone. It is there for ten seconds, blinks before it goes, and is worth 100:

| Power | |
|---|---|
| Sprint | you are faster for 6 seconds |
| Frost Nova | they stand still for 4 seconds, and who you touch then is slain |
| Goblin Sapper Charge | everyone within 8 cells is slain at once |
| Vanish | for 6 seconds they do not know where you are |
| Power Word: Shield | the next hit does nothing, and whoever gave it goes home |

At 10000 points you get a life. The levels get faster, and the bubble gets shorter.

`/gulp options` has the difficulty, each with its own best score:

| Difficulty | |
|---|---|
| Easy | Normal with slower adventurers and a longer bubble |
| Normal | the speeds and times of the arcade classic, and the small spells |
| Hard, no spells | starts as fast as Normal's level 5, and they have no spells at all |
| Hard | starts as fast as Normal's level 5, they have their small spells at once, and one against the bubble |

On Hard an adventurer that flees may save itself, once a level, for three seconds: the icon of its spell in an orange ring.
The warrior hunts on behind Shield Wall, the rogue vanishes and hunts on too, the hunter cannot be touched in Deterrence, and
the mage stands in his Ice Block, where you cannot pass. As long as it lasts neither of you can slay the other, and half of them brag about it.

There too: who you are, the face of everyone's race, the icon of their class, or plain coloured discs, the stone of the
maze (Blackfathom Deeps, the Sunken Temple, Stranglethorn, the Wailing Caverns, the painted church and field, or plain), and the sounds on or off. And: tell your guild, your group or everyone near about each level you clear, in one chat message.
It is off until you choose whom.

`/gulp scores` lists the best scores of guild members who have the addon too, per difficulty. Each has a
button to watch that game. A score only counts after your own addon has played its game over and got the
same score: [how that works](docs/scores.md). The switch on that page leaves you out of it.

[The rules](docs/rules.md) has the numbers, and what differs from the classic.

## On your desktop

The same game also runs in a window of its own, without World of Warcraft, with music and a choice of themes:
[Omnomnibus](https://github.com/Langmans/Omnomnibus).

## Technical

Three parts that know little of each other:

- **Model** (`Game/`): the rules, as state machines: one for the game, one per hunter. It never calls the
  game client.
- **View** (`UI/View.lua`): what a view has to be able to do. `UI/Window.lua` is the one in the game.
- **Controller** (`UI/Controller.lua`): keys and time to the model, what happens to the view.

So the game also runs without World of Warcraft: in [a window of its own](https://github.com/Langmans/Omnomnibus), and with a view
that draws text:

```
.\tools\play.ps1 hard       live on the keys, in a Windows terminal; Q or Esc stops
.\tools\play.ps1 -Demo      plays by itself, until you press a key to move
lua tools/play.lua          w, a, s or d and Enter
lua tools/drawing.lua <icons> <stone>   draws docs/game.svg, the first picture above, with the icons (.tga) of a folder
lua tools/drawing.lua cow   draws docs/cow.svg
```

## The cow's pictures and sounds

The pictures in `Art/` were painted for Murgulp by [Z-Image Turbo](https://huggingface.co/Tongyi-MAI/Z-Image-Turbo), an open
model under the Apache 2.0 license; [the words for each](https://github.com/Langmans/Omnomnibus/blob/main/tools/painted.py)
are in Omnomnibus, and `tools/cow.py` makes them into what the game reads. The cow you hear was recorded by
[JarredGibb](https://freesound.org/people/JarredGibb/) and shared on Freesound under
[CC0](https://creativecommons.org/publicdomain/zero/1.0/); her hunters have the voices of the game's own races.

## Development

- `.lua\bin\lua.exe tests\check.lua`: StyLua, WoW Lua LS (type coverage must be 100%), then the
  specs with line coverage (must be 100%). `test --filter=x` for a partial run, `format` to
  format, `libs` to fetch `Libs\` from the `.pkgmeta` externals. Without `.lua\` yet, run
  `tests\setup-lua.ps1`; with `-Path ..\.lua` several repositories beside each other share one,
  as `..\.lua\bin\lua.exe`.
- Every name the game sees is made from the folder name (`Addon.NAME`, `Addon.Global`);
  `tests/names_spec.lua` loads the addon as "Tester" to prove it.
- In a copy straight from the repository, General → Development switches on screenshots of
  the moments the in-game checks look at (`Core/Dev.lua`).

## License

MIT. The libraries it brings keep [their own](https://github.com/Langmans/Murgulp/blob/main/Licenses/README.md).
