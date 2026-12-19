"""Build the two co-registered Hanzi thumbnail atlases and their cue index.

Artwork uses a 48px logical canvas. The ink comes from the exact Fusion Pixel
SC font used by PinyinLine, never from our own approximation of a character.
Run at the repository root with Python and Pillow. Existing assets are not
overwritten unless --replace is supplied.
"""
from argparse import ArgumentParser
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont
import hanzi_picture_studies as studies
import hanzi_picture_neighbourhood as neighbourhood

ROOT = Path(__file__).resolve().parents[1]
ASSET = ROOT / "assets/art/ui/hanzi"
CATALOG = ROOT / "assets/data/hanzi_mnemonics.json"
FONT = ROOT / "assets/art/ui/fonts/fusion/hanzi.otf"
W = 48
TILE = 96
COLS = 4
INK = "#fff2cd"
RIM = "#252335"

# The memory aids are original and intentionally distinct from character history.
# Keep atlas slots append-only; snippets can be found by their exact character.
ENTRIES = [
    ("女", "nǚ", "woman; female", "Dancer’s turn", "Picture a dancer turning with arms spread. Follow the crossing strokes below her arms.",
     "A rose-clad dancer with arms stretched across the top stroke; her turning legs follow the lower crossover.", "dancer", 24),
    ("人", "rén", "person", "One long stride", "The two falling strokes look like a person’s legs mid-stride.",
     "A teal-coated walker above two strokes that angle apart like two legs.", "walker", 24),
    ("大", "dà", "big", "As wide as this", "The long horizontal stroke is someone stretching both arms to show how big.",
     "A person in a blue top holding their arms wide; the horizontal stroke runs from hand to hand.", "big", 24),
    ("小", "xiǎo", "small", "A tiny seedling", "Picture a short seedling with two little leaves beside its stem.",
     "A tiny green seedling and two leaves sit around the central hooked stroke and its two side strokes.", "small", 24),
    ("木", "mù", "wood; tree", "Tree and branches", "See the upright stroke as a trunk and the strokes spreading to either side as branches.",
     "A leafy tree whose trunk and branching limbs align with the strokes.", "tree", 24),
    ("山", "shān", "mountain", "Three peaks", "The middle peak is the tallest. The bottom stroke joins the three.",
     "Three misty mountain peaks, tallest in the middle, with the character’s base joining them.", "mountain", 24),
    ("水", "shuǐ", "water", "Stream and splashes", "Trace the main stream down the centre. See smaller splashes to its sides.",
     "A blue stream running down the centre and splashing outward on both sides of the glyph.", "water", 24),
    ("火", "huǒ", "fire", "A crackling flame", "The long strokes spread toward the base of a flame; the short marks are sparks.",
     "An amber campfire with sparks near the two short outside strokes.", "fire", 24),
    ("日", "rì", "sun; day", "Sun over the horizon", "Imagine a sun in a tall window. The single inner line is the horizon.",
     "A gold sun in a tall window; the character’s single inside bar follows the horizon line.", "sun", 24),
    ("月", "yuè", "moon; month", "Moon at night", "Picture a moon at night; notice the two short bars inside the character.",
     "A blue-violet night sky with a crescent, stars and the two interior bars of the character left unobscured.", "moon", 24),
    ("口", "kǒu", "mouth; opening", "An open mouth", "The empty centre is an open mouth. No line goes across the inside.",
     "Rosy lips frame a dark open mouth inside the square outline; the centre has no stroke.", "mouth", 24),
    ("亻", "", "person component", "Person at the left", "The person component fits into a narrow strip on the left of another character.",
     "A small teal figure is aligned with the narrow strokes, leaving space on the right.", "person_side", 17),
    ("氵", "", "water component", "Three drops at the left", "Three marks like drops fit down the left side of another character.",
     "Blue water droplets sit behind the character’s three separate marks on the left.", "water_side", 17),
    ("中", "zhōng", "middle; centre", "Exactly in the middle", "The upright line goes straight through the middle of the box.",
     "A central plumb line drops through the middle of a bronze square frame.", "middle", 24),
    ("入", "rù", "enter", "Through the doorway", "Think of two strokes meeting near the top of an entrance. Notice the little top lead-in compared with the person character.",
     "Two angled strokes stand against an open doorway, with the small top-left lead-in clearly visible.", "enter", 24),
    ("明", "míng", "bright; clear", "Sun beside moon", "The sun is on the left and the moon is on the right. Together, picture a bright sky.",
     "A bright gold sun on the left and violet moon on the right, aligned with the character’s two parts.", "bright", 24),
]


def render_art(kind: str) -> Image.Image:
    i = Image.new("RGBA", (W, W))
    draw = ImageDraw.Draw(i)
    p = draw.polygon

    def line(points, fill, width=1):
        draw.line(points, fill=fill, width=width)

    def rect(bounds, fill):
        draw.rectangle(bounds, fill=fill)

    def star(x, y, main="#fae7ab", dim="#c08379"):
        line((x - 2, y, x + 2, y), dim)
        line((x, y - 2, x, y + 2), dim)
        rect((x, y, x, y), main)

    def stage(ground="#48394c", light="#6c4d59"):
        p([(3,37),(9,34),(37,34),(44,38),(41,41),(8,42)], ground)
        line((8,40,17,40), light); line((28,38,40,38), light)
        rect((10,43,20,43), ground); rect((32,42,36,42), ground)

    def head(x, y, hair="#352a39", skin="#e4aa7c"):
        p([(x-4,y-2),(x-2,y-4),(x+2,y-4),(x+4,y-2),(x+4,y+2),(x+2,y+4),(x-2,y+4),(x-4,y+1)], hair)
        p([(x-2,y),(x+1,y-2),(x+3,y-1),(x+3,y+1),(x+4,y+1),(x+2,y+3),(x-1,y+3)], skin)
        rect((x+1,y,x+1,y), "#4d323d")

    def ember(x, y):
        rect((x,y,x+1,y+1), "#d87754"); rect((x+1,y,x+1,y), "#ffc065")

    if kind == "dancer":
        stage("#473040", "#804254")
        p([(6,21),(8,17),(17,18),(22,14),(27,16),(32,18),(42,16),(43,18),(33,23),(29,22),(26,21),(29,27),(37,34),(34,38),(27,33),(21,31),(16,36),(9,37),(9,35),(16,30),(20,25),(20,20),(14,23),(8,23)], "#a74467")
        p([(19,16),(23,16),(29,18),(34,20),(31,21),(26,20),(25,24),(28,28),(32,31),(27,32),(22,29),(18,32),(15,32),(19,27),(21,22),(20,19),(16,21),(13,20)], "#df7584")
        p([(22,24),(25,24),(25,27),(22,28),(20,28)], "#f29c91")
        rect((4,19,7,21), "#e8ad82"); rect((41,16,44,18), "#e8ad82")
        head(23, 11)
        rect((18,6,21,8), "#36283a")
        rect((20,7,22,7), "#d77887")
        line((7,28,5,27,3,25), "#a7586d")
        line((38,27,42,25,44,22), "#c26981")
        star(33,8); star(10,11, "#efa697", "#9d566f")
    elif kind in ("walker", "person_side", "big"):
        stage("#324754", "#3e6462")
        if kind == "big":
            p([(4,22),(7,19),(17,20),(21,16),(27,16),(31,20),(41,19),(44,21),(42,23),(31,25),(28,24),(29,28),(25,29),(22,28),(19,29),(19,24),(16,25),(7,23)], "#4c8196")
            p([(21,18),(26,18),(29,21),(27,26),(20,26),(19,22)], "#6cadb0")
            rect((3,20,7,22), "#e3a87f"); rect((41,20,45,22), "#e3a87f")
            line((7,32,10,32,10,26), "#586f87"); line((40,26,40,32,43,32), "#586f87")
            head(24, 12)
            line((22,28,15,35,10,36), "#61718e", 3); line((26,28,33,35,38,36), "#61718e", 3)
            star(34,10, "#f2d6a4", "#69869d")
        else:
            x = 25 if kind == "walker" else 17
            head(x+2, 10)
            line((x-2,16,x-6,23,x-9,24), "#519286", 3)
            line((x+2,16,x+6,21,x+9,19), "#76ad9d", 3)
            p([(x-3,15),(x+2,14),(x+5,17),(x+4,22),(x,25),(x-4,24)], "#458178")
            line((x-2,17,x-1,20,x-3,23), "#75ac9c", 2)
            line((x,24,x-4,30,x-10,36,x-14,36), "#526c7f", 4)
            line((x+1,24,x+6,30,x+10,35,x+13,34), "#849196", 3)
            rect((x-14,35,x-9,37), "#413a4a"); rect((x+9,34,x+14,36), "#413a4a")
            line((6,22,10,22), "#658778"); line((5,25,8,25), "#475d64")
            if kind == "person_side":
                line((33,12,38,12,38,34,33,34), "#49677a")
                rect((33,20,35,21), "#567d84"); rect((33,26,35,27), "#567d84")
    elif kind == "small":
        stage("#354a42","#589067")
        p([(10,31),(8,26),(13,23),(20,24),(24,29),(29,24),(36,23),(39,26),(36,31),(29,31),(24,34),(18,32)], "#44795a")
        p([(11,25),(15,24),(20,26),(21,28),(17,28)], "#80b173")
        p([(27,27),(31,24),(36,24),(37,26),(32,29),(28,29)], "#93bf73")
        line((24,14,24,24,23,35), "#a4bd67", 3)
        rect((19,35,27,36), "#907458"); rect((12,37,15,38), "#7d7359")
        star(32,12, "#e7d69c", "#759166"); star(13,16, "#b6d282", "#688957")
    elif kind == "tree":
        stage("#324c48","#497962")
        p([(6,23),(7,16),(11,13),(16,13),(17,9),(24,6),(31,7),(32,10),(37,11),(41,16),(41,22),(37,25),(31,26),(25,23),(18,26),(13,26)], "#3c755c")
        p([(8,18),(13,15),(18,16),(19,11),(25,9),(30,10),(33,13),(37,13),(39,17),(35,20),(30,18),(25,20),(17,19),(13,22),(8,21)], "#669f6e")
        p([(13,16),(19,16),(20,13),(24,12),(28,13),(29,15),(25,17),(21,16),(19,19)], "#a3bf78")
        line((23,12,23,31,21,39), "#8b6151", 5)
        line((12,19,18,23,23,27,31,22,35,19), "#a37858", 3)
        line((11,34,17,31,23,26,31,32,37,34), "#6c5a53", 2)
        rect((11,13,14,14), "#86a967"); rect((33,11,35,12), "#779d69")
    elif kind == "mountain":
        p([(3,34),(3,28),(9,27),(13,19),(17,22),(20,17),(24,9),(27,12),(31,22),(35,17),(41,26),(45,27),(46,36),(38,39),(12,39)], "#496b7d")
        p([(5,33),(9,28),(13,21),(16,26),(20,20),(24,10),(28,17),(29,24),(35,18),(39,26),(44,30),(45,36),(37,37),(11,38)], "#688f9b")
        p([(20,20),(24,10),(28,17),(26,16),(24,20),(23,17)], "#bec6b0")
        p([(33,21),(35,18),(38,23),(36,22),(35,24)], "#b7c2b2")
        line((5,35,10,35,12,37,21,37), "#9fb9b4", 2)
        line((30,34,39,34,42,36,45,36), "#91b0ae", 2)
        rect((6,41,23,41), "#476971"); rect((30,41,40,41), "#476971")
    elif kind in ("water", "water_side"):
        if kind == "water":
            p([(20,5),(29,5),(27,10),(29,16),(32,19),(31,23),(34,28),(33,31),(39,35),(43,36),(43,40),(31,42),(17,42),(6,40),(10,35),(15,34),(18,29),(18,24),(13,20),(7,18),(8,15),(16,15),(19,18),(22,18),(24,13)], "#38677d")
            p([(23,7),(26,6),(25,14),(27,17),(28,24),(30,28),(28,32),(32,36),(39,37),(40,39),(33,40),(18,40),(15,39),(20,35),(22,31),(21,23),(24,19),(25,15)], "#4c9baf")
            line((25,11,26,16,24,22,24,29,25,33,32,38), "#92ccbd", 2)
            line((11,17,15,17,18,21), "#76b4b3", 2)
            line((37,15,33,19,32,20), "#7ebabb", 2)
            line((6,37,12,37,15,35), "#81babe")
            rect((35,13,37,14), "#528695"); rect((9,26,11,27), "#5f9eab")
        else:
            p([(9,8),(25,8),(27,15),(24,25),(27,37),(22,41),(9,38),(5,28),(8,19)], "#345a72")
            for x, y in [(17,17),(15,24),(19,32)]:
                p([(x,y-5),(x+3,y-1),(x+3,y+2),(x+1,y+4),(x-2,y+3),(x-3,y+1),(x-1,y-2)], "#59a5b4")
                rect((x-1,y,x,y+1), "#9ccdc5")
            line((33,12,38,12,38,34,33,34), "#426777")
    elif kind == "fire":
        stage("#513839", "#7d4d40")
        line((11,38,36,31), "#674c45", 4); line((11,31,36,38), "#7c4d3e", 4)
        p([(9,34),(8,28),(13,24),(15,28),(18,22),(17,18),(20,12),(23,7),(25,10),(26,16),(29,21),(32,19),(34,14),(36,18),(35,25),(39,29),(38,35),(34,38),(14,38)], "#b75444")
        p([(13,33),(15,29),(18,30),(22,22),(21,17),(23,13),(26,21),(29,25),(33,22),(33,27),(36,31),(34,35),(30,38),(17,37)], "#e38850")
        p([(20,36),(18,32),(22,33),(25,24),(28,29),(31,30),(29,35),(27,37)], "#f4b659")
        ember(9,21); ember(7,15); ember(35,9); ember(39,20); ember(16,7)
    elif kind in ("sun", "moon", "bright"):
        if kind == "sun":
            p([(12,13),(19,8),(30,8),(37,13),(39,25),(36,33),(31,37),(15,38),(10,32),(8,24)], "#935e50")
            p([(17,15),(22,12),(29,12),(35,17),(36,24),(32,31),(27,34),(19,32),(14,27),(14,20)], "#d39352")
            p([(20,17),(27,15),(32,19),(32,23),(16,23),(17,20)], "#f5bf6c")
            line((9,26,16,26,19,29,31,29,34,27,40,27), "#a66a5a", 2)
            line((24,2,24,7), "#c4855b", 2); line((5,14,9,16), "#c4855b", 2)
            line((38,15,42,11), "#dc9b60", 2); rect((41,24,44,25), "#aa735d")
            rect((13,39,34,40), "#663f44"); rect((19,42,31,42), "#71505b")
        elif kind == "moon":
            p([(15,7),(31,7),(39,13),(41,27),(38,35),(32,39),(13,39),(7,32),(7,22),(10,14)], "#384668")
            p([(24,9),(30,10),(36,14),(39,22),(38,28),(33,34),(25,36),(19,34),(17,31),(24,32),(29,29),(31,25),(30,20),(26,16),(22,14),(18,14)], "#7484aa")
            p([(28,11),(34,14),(37,20),(37,25),(34,29),(34,22),(30,17),(26,14),(24,13)], "#b4bdd2")
            star(10,14, "#d6ddcd", "#8494a9"); star(41,12, "#c6c3dc", "#857fa5")
            star(11,33, "#c6c3dc", "#857fa5"); rect((35,39,39,39), "#556586")
            rect((32,42,36,42), "#495978"); rect((16,42,24,42), "#536888")
        else:
            p([(5,19),(6,12),(10,8),(16,8),(21,12),(21,34),(16,39),(10,39),(5,35)], "#885d56")
            p([(22,12),(29,7),(37,7),(43,12),(43,35),(38,39),(27,39),(22,34)], "#455472")
            p([(8,20),(12,16),(17,16),(21,20),(20,25),(17,28),(11,28),(8,25)], "#dba267")
            p([(33,13),(38,17),(39,24),(36,30),(30,32),(26,29),(31,28),(34,24),(34,20),(31,16),(28,16)], "#879bc1")
            star(10,10, "#f7d992", "#a47865"); star(39,9,"#c5d3d5", "#7b85a1")
    elif kind == "mouth":
        p([(4,23),(10,20),(17,17),(24,18),(30,17),(38,20),(44,24),(37,29),(32,33),(18,34),(11,30)], "#9b5768")
        p([(8,24),(15,22),(22,22),(26,21),(34,21),(40,24),(34,29),(29,31),(19,31),(12,29)], "#54364d")
        p([(10,22),(19,18),(24,19),(30,18),(37,21),(35,22),(27,21),(23,22),(15,22)], "#d88486")
        p([(16,30),(19,28),(28,28),(33,30),(30,33),(20,33)], "#bd707a")
        line((6,36,16,36), "#6c4c62"); line((33,36,41,36), "#6c4c62")
        star(40,13, "#f1b5a7", "#926474")
    elif kind == "middle":
        p([(11,12),(38,12),(41,16),(41,34),(38,37),(10,37),(7,33),(7,16)], "#775d56")
        p([(14,16),(34,16),(37,19),(37,30),(34,33),(14,33),(11,30),(11,19)], "#a78662")
        p([(16,18),(32,18),(34,21),(34,28),(32,30),(16,30),(14,28),(14,21)], "#695661")
        line((24,6,24,39), "#a3c0ac", 2)
        p([(22,39),(24,44),(26,39)], "#8fae9e")
        rect((16,12,31,12), "#c5986a"); rect((21,6,26,7), "#73a896")
        star(6,12, "#edd1a3", "#946d64")
    elif kind == "enter":
        p([(4,38),(4,18),(7,17),(7,10),(12,7),(35,7),(39,10),(39,17),(43,20),(43,38)], "#584557")
        p([(9,38),(9,16),(14,12),(33,12),(38,16),(38,38),(33,38),(33,18),(15,18),(15,38)], "#aa735d")
        p([(15,19),(33,19),(33,37),(37,40),(11,40),(15,37)], "#3e5664")
        p([(18,27),(30,27),(33,38),(38,41),(9,41),(16,37)], "#657f80")
        line((6,39,14,39,18,38), "#ad9277"); line((29,38,34,39,42,39), "#ad9277")
        rect((21,40,26,41), "#a7a38c"); rect((14,9,32,10), "#c78c6a")
    else:
        raise ValueError(kind)
    return i


def render_glyph(char: str, x: int) -> Image.Image:
    font = ImageFont.truetype(FONT, 12)
    ink = Image.new("L", (24, 24))
    ImageDraw.Draw(ink).text((4, 2), char, font=font, fill=255)
    binary = ink.point(lambda px: 255 if px >= 128 else 0)
    box = binary.getbbox()
    if not box:
        raise ValueError(f"Empty glyph for {char!r}")
    glyph = binary.crop(box)
    width, height = glyph.size
    glyph = glyph.resize((width * 2, height * 2), Image.Resampling.NEAREST)
    x = x - width
    y = 26 - height
    out = Image.new("RGBA", (W, W))
    # One logical-pixel contrast edge; no non-font pixels enter the solid ink.
    for ox, oy in [(0,-1), (1,0), (0,1), (-1,0)]:
        out.paste(RIM, (x + ox, y + oy, x + ox + glyph.width, y + oy + glyph.height), glyph)
    out.paste(INK, (x, y, x + glyph.width, y + glyph.height), glyph)
    return out


def main() -> None:
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--replace", action="store_true")
    args = parser.parse_args()
    paths = [ASSET / "mnemonic_glyphs.png", ASSET / "mnemonic_art.png", CATALOG]
    if not args.replace and any(p.exists() for p in paths):
        parser.error("Existing artwork left intact. Add --replace to rebuild.")
    ASSET.mkdir(parents=True, exist_ok=True)
    all_entries = ENTRIES + studies.ENTRIES + neighbourhood.ENTRIES
    assert len(set(x[0] for x in all_entries)) == len(all_entries), "Every form has one slot"
    shape = (TILE * COLS, TILE * ((len(all_entries) + COLS - 1) // COLS))
    glyphs = Image.new("RGBA", shape)
    art = Image.new("RGBA", shape)
    index = {
        "version": 1,
        "label": "Memory picture, not character history",
        "glyph_atlas": "res://assets/art/ui/hanzi/mnemonic_glyphs.png",
        "art_atlas": "res://assets/art/ui/hanzi/mnemonic_art.png",
        "entries": {},
    }
    for n, (char, pinyin, meaning, title, cue, alt, art_id, x) in enumerate(all_entries):
        px, py = n % COLS * TILE, n // COLS * TILE
        glyphs.paste(render_glyph(char, x).resize((TILE, TILE), Image.Resampling.NEAREST), (px, py))
        if char in neighbourhood.PARTS:
            painting = neighbourhood.render(char,render_art,studies.render)
        elif char in studies.PARTS:
            painting = studies.render(char,render_art)
        else:
            painting = render_art(art_id)
        art.paste(painting.resize((TILE, TILE), Image.Resampling.NEAREST), (px, py))
        index["entries"][char] = dict(codepoint=f"U+{ord(char):04X}", pinyin=pinyin, meaning=meaning,
                                      title=title, cue=cue, alt=alt, region=[px, py, TILE, TILE])
        for anchors in [studies.PARTS, neighbourhood.PARTS]:
            if char in anchors:
                index["entries"][char]["shape_anchors"] = anchors[char]
        if char == "妹":
            index["entries"][char]["inspect_also"] = ["女", "未"]
    glyphs.save(paths[0], optimize=True)
    art.save(paths[1], optimize=True)
    CATALOG.write_text(json.dumps(index, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
