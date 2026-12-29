"""Makes Art/ of the pictures and sounds that Murgulp Desktop has of its own for its theme Diablo II.

    python tools/cow.py <folder of Murgulp-Desktop>

How those were painted: tools/painted.py there. The cow is JarredGibb's, on Freesound under CC0: tools/moos.py there.
The game reads .tga, with sides that are a power of two.
"""

import pathlib
import shutil
import sys

from PIL import Image

FACE, STONE = 64, 256
FACES = (
    "cow", "king", "chicken", "shrine", "leg",
    "barbarian", "paladin", "assassin", "amazon", "druid", "sorceress", "necromancer", "warlock",
    "doomknight", "venomlord", "oblivionknight", "stormcaster",
)
# How light each stone is made: the game itself can only darken.
STONES = {"church-wall": 0.95, "church-floor": 0.8, "field-wall": 0.9, "field-floor": 1.0}
SOUNDS = [f"moo-{what}-{n}.ogg" for what in ("level", "cry", "gurgle", "death") for n in (1, 2)]


def main():
    painted, art = pathlib.Path(sys.argv[1]) / "painted" / "diablo2", pathlib.Path("Art")
    art.mkdir(exist_ok=True)
    for name in FACES:
        Image.open(painted / f"{name}.png").convert("RGBA").resize((FACE, FACE), Image.LANCZOS).save(art / f"{name}.tga")
    for name, light in STONES.items():
        stone = Image.open(painted / f"{name}.jpg").convert("RGB")
        # How much taller than wide it is, is in UI/Themes.lua.
        print(name, round(stone.height / stone.width, 3))
        size = (STONE, STONE * (2 if stone.height > 1.5 * stone.width else 1))
        stone.resize(size, Image.LANCZOS).point(lambda v: min(255, int(v * light))).save(art / f"{name}.tga")
    for name in SOUNDS:
        shutil.copyfile(painted / name, art / name)


main()
