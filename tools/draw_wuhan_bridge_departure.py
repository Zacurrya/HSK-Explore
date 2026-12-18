#!/usr/bin/env python3
"""Draw the original, stylised top-down Wuhan First Bridge departure plate."""
from pathlib import Path
from PIL import Image, ImageDraw


ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/art/cinematics/wuhan/first_bridge_departure.png"
S = 2
W, H = 320, 180
im = Image.new("RGB", (W, H), "#243d43")
d = ImageDraw.Draw(im)


def poly(points, fill, outline=None, width=1):
    points = [(round(x), round(y)) for x, y in points]
    d.polygon(points, fill=fill)
    if outline:
        d.line(points + [points[0]], fill=outline, width=width, joint="curve")


def line(points, fill, width=1):
    d.line([(round(x), round(y)) for x, y in points], fill=fill, width=width, joint="curve")


# The river runs southwest to northeast. The bridge links the northwest bank
# (Hanyang/Tortoise Hill) to the southeast bank (Wuchang/Snake Hill).
d.rectangle((0, 0, W, H), fill="#21383c")
d.polygon([(0, 0), (320, 0), (320, 5), (0, 95)], fill="#405148")
d.polygon([(0, 143), (320, 53), (320, 180), (0, 180)], fill="#3d4a40")
poly([(0, 88), (320, 0), (320, 57), (0, 149)], "#174256")
poly([(0, 95), (320, 7), (320, 49), (0, 137)], "#1d5265")
poly([(0, 109), (320, 21), (320, 35), (0, 123)], "#235b6c")
poly([(0, 78), (320, 0), (320, 8), (0, 96)], "#2c5e6a")
poly([(0, 138), (320, 50), (320, 58), (0, 146)], "#2b6070")

# City blocks follow the banks instead of filling the river with arbitrary grid.
blocks = [
    (8, 10, 28, 24, "#4b594c"), (36, 4, 55, 18, "#535c4b"),
    (18, 34, 39, 49, "#47574b"), (49, 28, 69, 42, "#4e5949"),
    (7, 58, 26, 74, "#4d5b4d"), (35, 58, 53, 74, "#56604d"),
    (61, 50, 79, 64, "#4a5a4b"), (93, 8, 111, 22, "#4d5b4e"),
    (118, 9, 137, 23, "#48584b"), (145, 5, 166, 20, "#4e5a4a"),
    (7, 78, 24, 88, "#4e5b4a"), (51, 77, 71, 86, "#45564a"),
    (166, 118, 185, 131, "#535d4c"), (191, 123, 210, 138, "#4b5949"),
    (218, 111, 237, 126, "#505b49"), (241, 121, 259, 137, "#485849"),
    (267, 113, 286, 130, "#515d4b"), (291, 126, 310, 142, "#495749"),
    (174, 147, 193, 162, "#485949"), (201, 151, 221, 166, "#4d5947"),
    (229, 143, 247, 158, "#4d5a48"), (262, 151, 282, 167, "#52604b"),
    (292, 151, 313, 168, "#4b594a"), (167, 169, 189, 179, "#50604d"),
]
for x1, y1, x2, y2, color in blocks:
    d.rectangle((x1, y1, x2, y2), fill=color)
    d.rectangle((x1+2, y1+2, x2-2, y2-2), fill="#3c4a45")
    d.line((x1+2, y1+2, x2-2, y1+2), fill="#697064")
    for wx in range(x1+4, x2-2, 5):
        d.rectangle((wx, y1+5, wx+1, y1+6), fill="#dfac67")
        if y2-y1 > 11:
            d.rectangle((wx, y2-5, wx+1, y2-4), fill="#c98c58")

# Thin road ribbons trace the old city grid, ending cleanly at the river edge.
for pts in [
    [(0, 31), (28, 31), (41, 37), (55, 37), (66, 45), (93, 45)],
    [(2, 69), (32, 69), (44, 60), (73, 60), (91, 51)],
    [(87, 0), (87, 25), (79, 35), (79, 50)],
    [(157, 103), (181, 111), (192, 108), (208, 115)],
    [(174, 176), (174, 155), (187, 144), (214, 144), (228, 132)],
    [(248, 180), (248, 161), (260, 150)],
    [(286, 176), (286, 150), (300, 140)],
]:
    line(pts, "#b3976c", 2)
    line(pts, "#dbc18b", 1)

# Tortoise Hill: a wooded ridge and a compact communications tower on Hanyang.
poly([(55, 72), (62, 60), (68, 57), (75, 48), (83, 55), (91, 53),
      (100, 62), (105, 67), (103, 75), (83, 79), (65, 80)], "#405b49", "#263f3d")
line([(62, 72), (72, 62), (79, 66), (88, 57), (97, 69)], "#6b7655", 2)
line([(67, 75), (79, 68), (87, 72), (100, 67)], "#52694d", 2)
# The slender mast is a geographic cue, not a scaled model.
line([(80, 60), (81, 43)], "#d8bd80", 2)
line([(77, 47), (84, 47)], "#d8bd80", 1)
line([(78, 52), (83, 52)], "#d8bd80", 1)
poly([(77, 60), (81, 54), (85, 60)], "#bd7154", "#392d32")

# Snake Hill and the five-tier warm roof silhouette of Yellow Crane Tower.
poly([(210, 111), (220, 101), (230, 104), (236, 97), (249, 104),
      (259, 101), (270, 112), (273, 127), (266, 140), (247, 145),
      (227, 139), (215, 129)], "#496046", "#263d39")
line([(218, 119), (230, 113), (238, 119), (247, 110), (260, 118), (267, 116)], "#7d8155", 2)
line([(221, 128), (236, 122), (244, 129), (259, 122), (267, 129)], "#5d704d", 2)
# Pavilion roof, shown as layered eaves from above.
for cx, cy, rx, ry, col in [
    (246, 123, 15, 8, "#bd704b"), (246, 122, 12, 6, "#e0aa60"),
    (246, 121, 9, 4, "#b55743"), (246, 120, 6, 3, "#f0c474"),
]:
    poly([(cx, cy-ry), (cx+rx, cy), (cx, cy+ry), (cx-rx, cy)], col, "#442e35")
d.rectangle((244, 118, 248, 124), fill="#e8ce8b")
d.rectangle((245, 116, 247, 118), fill="#f6dc9c")

# The First Bridge deck: stout piers, double deck edges and repeating steel truss.
A = (111, 27)   # Tortoise Hill / Hanyang
B = (226, 150)  # Snake Hill / Wuchang
dx, dy = B[0]-A[0], B[1]-A[1]
length = (dx*dx+dy*dy) ** 0.5
nx, ny = -dy/length, dx/length

def deck_polygon(width, off=(0, 0)):
    ox, oy = off
    return [(A[0]+ox+nx*width/2, A[1]+oy+ny*width/2),
            (B[0]+ox+nx*width/2, B[1]+oy+ny*width/2),
            (B[0]+ox-nx*width/2, B[1]+oy-ny*width/2),
            (A[0]+ox-nx*width/2, A[1]+oy-ny*width/2)]

poly(deck_polygon(18, (2, 3)), "#142d39")
# Stone approach terraces and landing portals visually tie both hills to the deck.
for P, Q in [(A, (-1, -1)), (B, (1, 1))]:
    x, y = P
    d.ellipse((x-11, y-8, x+11, y+8), fill="#80694f", outline="#d5b77e", width=1)
    d.ellipse((x-6, y-4, x+6, y+4), fill="#3f4e45", outline="#e0ba77", width=1)
poly(deck_polygon(15), "#7d483e", "#392e38", 1)
poly(deck_polygon(10), "#59646a", "#e3bd77", 1)
poly(deck_polygon(6), "#35434b", "#777873", 1)

# A center dash and six substantial original truss bays, all above the roadway.
for t in [i/17 for i in range(1, 17, 2)]:
    x = A[0] + dx*t
    y = A[1] + dy*t
    d.line((round(x-nx*2), round(y-ny*2), round(x+nx*2), round(y+ny*2)), fill="#ead5a0", width=1)
for t in [i/9 for i in range(1, 9)]:
    x = A[0] + dx*t
    y = A[1] + dy*t
    # Piers are visible beneath the rails at the water crossings.
    if 0.18 < t < 0.87:
        d.ellipse((x-4, y-4, x+4, y+4), fill="#31444a", outline="#d7b77c", width=1)
for side in [-1, 1]:
    points = [(A[0]+dx*t+side*nx*7, A[1]+dy*t+side*ny*7) for t in [i/8 for i in range(9)]]
    line(points, "#e4b770", 1)
    for i in range(8):
        p0, p1 = points[i], points[i+1]
        t0, t1 = i/8, (i+1)/8
        # Warm diagonal braces inside the red truss, with alternating slant.
        q0 = (A[0]+dx*t0-side*nx*7, A[1]+dy*t0-side*ny*7)
        q1 = (A[0]+dx*t1+side*nx*7, A[1]+dy*t1+side*ny*7)
        line([p0, q1], "#bd7250", 1)
line([A, B], "#f2d39b", 1)

# A few old-style lamps lead from the southern bridge landing toward the tower.
for x, y in [(226, 152), (232, 158), (238, 164), (244, 169)]:
    d.rectangle((x-1, y-1, x+1, y+1), fill="#f9d187")
    d.point((x, y), fill="#fff1b3")

# Tiny warm window clusters and river glints finish the aerial scale.
for x, y in [(143, 20), (154, 33), (12, 132), (34, 112), (282, 77), (303, 59),
             (174, 90), (195, 101), (265, 31), (280, 40), (105, 125), (136, 118)]:
    if 0 <= x < W and 0 <= y < H:
        d.rectangle((x, y, x+1, y), fill="#a9d4ca")

# Speckled pin lights suggest the city without turning the map into a diagram.
for x, y in [(12, 17), (60, 9), (31, 53), (102, 27), (131, 5), (159, 14),
             (181, 134), (195, 158), (211, 169), (277, 143), (303, 161), (270, 169)]:
    d.point((x, y), fill="#e0b86e")

# Double the native pixel grid to the game's 640 × 360 camera canvas.
im = im.resize((W*S, H*S), Image.Resampling.NEAREST)
OUT.parent.mkdir(parents=True, exist_ok=True)
im.save(OUT)

# Small overhead electric moped, drawn on the same two-pixel palette grid.
MOPED = OUT.with_name("first_bridge_moped.png")
ride = Image.new("RGBA", (28, 40), (0, 0, 0, 0))
r = ImageDraw.Draw(ride)
r.rounded_rectangle((5, 3, 23, 37), radius=6, fill=(16, 29, 35, 145))
r.rounded_rectangle((9, 2, 19, 9), radius=2, fill="#25313a", outline="#111e28")
r.rectangle((12, 1, 16, 4), fill="#fff0b0")
r.line((6, 9, 22, 9), fill="#414951", width=2)
r.line((8, 8, 5, 5), fill="#b9c2b5", width=2)
r.line((20, 8, 23, 5), fill="#b9c2b5", width=2)
r.rounded_rectangle((9, 9, 19, 30), radius=3, fill="#ad5543", outline="#342933", width=1)
r.rectangle((10, 11, 18, 16), fill="#df9860")
r.rectangle((11, 13, 17, 17), fill="#f0c575")
r.rounded_rectangle((10, 18, 18, 26), radius=2, fill="#e6d8ad", outline="#454347")
r.rectangle((10, 27, 18, 31), fill="#4c3939")
r.rounded_rectangle((9, 31, 19, 38), radius=3, fill="#27313a", outline="#111e28")
r.rectangle((12, 34, 16, 37), fill="#ed8158")
ride.save(MOPED)
print(OUT)
print(MOPED)
