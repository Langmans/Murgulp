# In a window of its own

The same game without World of Warcraft, in a window on your desktop. It runs in
[LÖVE](https://love2d.org), a free engine for games in Lua: install it, or unpack its zip in a folder `.love`
in this repository. Then, on Windows, from the repository's folder:

```powershell
.\tools\desktop.ps1 hard     # easy, normal (as it is without a word) or hard
.\tools\desktop.ps1 -Demo    # plays by itself, until you press a key to swim
```

![The game in its window](desktop.jpg)

| Key | |
|---|---|
| Arrows, W A S D | swim |
| P | pause; it also pauses when you go to another window |
| 1 2 3 | a new game on Easy, Normal or Hard |
| Tab | the demo, and back |
| L | faces, the icons of the classes, or discs |
| B | the board: Blackfathom Deeps, the Sunken Temple, Stranglethorn, the Wailing Caverns, or plain |
| F | who hunts you: adventurers or creatures |
| T | the next [pack](../tools/desktop/packs/README.md) |
| M | sounds off and on |
| N | music off and on |
| Esc | stop |

The best scores are kept per difficulty, and the look, the board, the sounds and the music as you left them.
Guild scores need the game's own chat, so they are only in the addon.

## Icons, stones and sounds

They are Blizzard's, so they are not in this repository and may not be handed on. With WoW: Forever on your
computer, the first start takes the 175 files it needs out of your own installation, which takes a second or
two, and keeps them in `.art`. Nothing is downloaded and nothing in the game's folder is changed. When the game
is not found by itself: `.\tools\desktop.ps1 -WoW "D:\Games\World of Warcraft"`.

Without the game you play with plain discs, or with a [pack](../tools/desktop/packs/README.md): a folder with
pictures and sounds of your own.

## How it is made

| File | What it does |
|---|---|
| `tools/desktop/main.lua` | the window, the keys and the saved scores |
| `tools/desktop/view.lua` | draws: the same interface as the addon's window ([UI/View.lua](../UI/View.lua)) |
| `tools/desktop/fetch`, `casc.lua` | take the files of `files.txt` out of the installed game |
| `tools/desktop/art.lua`, `blp.lua` | the icons, stones and sounds of the game |
| `tools/desktop/packs.lua` | the packs |

How those files are put together:

- the storage of an installed game: [CASC](https://wowdev.wiki/CASC) on wowdev.wiki;
- its pictures: [BLP](https://wowdev.wiki/BLP) on wowdev.wiki, and Microsoft's
  [Block Compression](https://learn.microsoft.com/en-us/windows/win32/direct3d10/d3d10-graphics-programming-guide-resources-block-compression)
  for the blocks of 4 by 4;
- which number is which file: the [community listfile](https://github.com/wowdev/wow-listfile);
- which sound belongs to which sound kit: the client's own tables, on [wago.tools](https://wago.tools/db2/SoundKitEntry).
