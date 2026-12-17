"""Build Pingjiang's 32 px granite and canal edge tiles. Run with Python/Pillow."""
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw

ASSETS = Path(__file__).resolve().parents[1] / "assets"
ATLAS = "pingjiang_stone"
rng = Random(1823)
image = Image.new("RGBA", (256, 160))
pen = ImageDraw.Draw(image)
entries = []
joint, light, wet = "#595f60", "#d2d0c3", "#3f5154"


def tile(x, y, w, h):
    global left, top
    left, top = x*32, y*32
    entries.extend([f"{x}:{y}/size_in_atlas = Vector2i({w}, {h})", f"{x}:{y}/0 = 0"])


def rect(x, y, w, h, color):
    pen.rectangle((left+x, top+y, left+x+w-1, top+y+h-1), fill=color)


def pavers(variant):
    # Long, irregular ash-grey slabs. Courses join at y=0/64; only change
    # middle stones so the half blocks at both ends close across every join.
    tile(0, variant*2, 4, 2)
    rect(0, 0, 128, 64, "#696d6c")
    for y in range(0, 64, 16):
        ends = [0, 23, 74, 108, 128] if y%32 else [0, 48, 88, 128]
        ends[1+(y%32>0)] += rng.randrange(-7, 8)
        for a, b in zip(ends, ends[1:]):
            half = y%32 and a in (0, 108)
            offset = int(not (half and a == 0))
            tint = "#9b9b93" if half else rng.choice(("#a6a59c", "#9d9f98", "#a2a29a", "#949893", "#989a92"))
            rect(a+offset, y+1, b-a-offset, 15, tint)
            rect(a+offset, y+1, b-a-offset, 1, "#b9b8ad")
            for _ in range((b-a)//7):
                x = rng.randrange(a+2, b-5)
                rect(x, y+rng.randrange(3, 15), rng.randrange(1, 5), 1,
                     rng.choice(("#afb0a7", "#8b8f89", "#9b9c94", "#808783")))
            if not half:
                rect(a+1, y+1, rng.randrange(1, 4), 1, "#838681")
                rect(b-2, y+15, 2, 1, "#858883")


def quay(variant):
    tile(4+variant%2, variant//2*2, 1, 2)
    # Water-darkened masonry, staggered courses and a slab cap.
    rect(0, 24, 32, 40, wet)
    for i, y in enumerate((30, 41, 52)):
        for a in ([0, 16] if i==1 else [0]):
            width = 15 if i==1 else 31
            rect(a, y, width, 10, ("#757974", "#676e6b", "#586662")[i])
            rect(a, y, width, 1, "#91958a" if i==0 else "#7d847d")
            for _ in range(width//3):
                rect(a+rng.randrange(width-3), y+rng.randrange(1, 9), rng.randrange(1, 4), 1,
                     rng.choice(("#686e6a", "#858b80", "#515c5b")))
    if variant in (1, 3):
        for _ in range(18):
            rect(rng.randrange(2, 14), rng.randrange(47, 62), rng.randrange(1, 5), 2,
                 rng.choice(("#6f7c58", "#596a54", "#46594b")))
    rect(0, 24, 31, 5, "#9e9e93")
    rect(0, 24, 31, 2, "#c0bfb3")
    # Matching granite parapet and squared posts, with dark open slots.
    for x in (4, 18):
        rect(x, 13, 5, 12, joint)
        rect(x+1, 13, 3, 10, "#a4a49b")
    rect(0, 11, 32, 5, joint)
    rect(0, 11, 32, 2, light)
    rect(0, 13, 32, 2, "#92978e")
    rect(1, 7, 10, 21, joint)
    rect(2, 9, 7, 17, "#aeb0a5")
    rect(3, 11, 2, 13, "#bec0b2")
    rect(0, 4, 12, 6, joint)
    rect(1, 4, 10, 5, "#b2b4a8")
    rect(1, 4, 10, 2, light)


def embankment(east):
    tile(6+east, 0, 1, 3)
    def strip(x, y, w, h, tint):
        rect(32-x-w if east else x, y, w, h, tint)
    strip(0, 0, 32, 96, joint)
    for i in range(3):
        y = i*32
        strip(0, y, 11, 31, "#9da098")
        strip(1, y+3, 2, 25, "#abaea4")
        strip(12, y, 8, 31, "#838983")
        strip(21, y, 6, 31, "#69736a")
        strip(28, y, 4, 32, wet)
        strip(11, y, 8, 31, "#afb0a6")
        strip(12, y, 2, 31, light)
        strip(6, y+2, 17, 21, joint)
        strip(7, y+1, 15, 17, "#bdbeb1")
        strip(7, y+1, 15, 2, light)
        strip(8, y+17, 13, 2, "#96998f")
        strip(16, y+8, 2, 1, "#a2a49a")
        if i != east:
            for _ in range(10):
                strip(rng.randrange(22, 28), y+rng.randrange(19, 29), 2, 3,
                      rng.choice(("#65745b", "#7a825e", "#4b6051")))


def shoulder(east):
    # Pier reveal and ashlar toe, mirrored so approach caps have equal width.
    tile(6+east, 3, 1, 1)
    def strip(x, y, w, h, tint):
        rect(32-x-w if east else x, y, w, h, tint)
    strip(0, 0, 32, 32, joint)
    for y, shift in [(0, 0), (11, 3), (22, 0)]:
        strip(0, y, 11, min(10,32-y), "#98a096")
        strip(0, y, 11, 1, "#a9aca1")
        strip(12, y, 11, min(10,32-y), "#828b82")
        strip(12, y, 11, 1, "#a0a698")
        strip(23, y, 5, min(10,32-y), "#626f65")
        strip(28, y, 4, min(10,32-y), wet)
        strip(6+shift, y+2, 12, 2, "#b4b5a8")
        strip(3+shift, y+8, 13, 1, "#7b847c")
    strip(24, 5, 4, 7, "#535e56")
    strip(24, 16, 4, 8, "#535e56")


def headwall_shadow():
    tile(4, 4, 1, 1)
    # The through-water is still visible below the road cap.
    for y in range(15):
        rect(0, y, 32, 1, (20, 36, 40, max(0, 140-y*9)))
    rect(0, 0, 32, 2, "#959c91")
    rect(0, 2, 32, 2, "#737f75")


if __name__ == "__main__":
    for n in range(2):
        pavers(n)
        embankment(n)
    for n in range(4):
        quay(n)
    for n in range(2):
        shoulder(n)
    headwall_shadow()
    image.save(ASSETS / "art/tilesets" / (ATLAS+".png"), optimize=True)
    lines = ['[gd_resource type="TileSet" format=3]', '',
             f'[ext_resource type="Texture2D" path="res://assets/art/tilesets/{ATLAS}.png" id="1"]', '',
             '[sub_resource type="TileSetAtlasSource" id="Atlas"]', 'texture = ExtResource("1")',
             'texture_region_size = Vector2i(32, 32)', *entries,
             '', '[resource]', 'tile_size = Vector2i(32, 32)', 'sources/0 = SubResource("Atlas")']
    (ASSETS / "tilesets" / (ATLAS+".tres")).write_text("\n".join(lines)+"\n")
