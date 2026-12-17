# Suzhou: a view through the moon gate

The court and pond are the two existing Suzhou stops, not Shanghai’s Yu Garden.
The entrance is deliberately open. A single lotus through the round gate foreshadows
the pond; the screen wall hides most of the next room. The stone path then bends
around an inlet, opens onto the timber fish terrace, and crosses a narrow branch
of the pond on a low stone bridge. The far pavilion and covered walk are scenery.
The terrace, near bank and east end of the bridge are walkable.

The reference is the contrast between the open eastern section of Zhuozheng Yuan
and the central garden arranged around water, winding paths and framed views.
See the [Suzhou municipal garden profile](https://english.suzhou.gov.cn/szsenglish/szyllm/201611/33c53150ce8949d290a5092266502da4.shtml)
and the [UNESCO/ICOMOS dossier](https://whc.unesco.org/document/154344).
The plan is compressed for the existing chapter route, not an exact survey or
a claim that the market and canal directly adjoin this entrance. The ornamental
stone, wisteria, lattice and pavilion are original pixel assets.

## Native authoring

- Edit `day_suzhou_garden.tscn` (640 × 384) or `day_suzhou_pond.tscn` (896 × 480)
  in `scenes/chapter_03_suzhou/`. The authored nodes are the source at runtime.
  Keep feet collision rectangles aligned with the top of the steps and shores.
  Lin Tao now follows the walked path rather than cutting straight over water.
- Keep the entrance chevron on the stairs, separate from the visitor’s orange
  bubble. The original interaction points, return spawns, market and canal links
  remain intact. The visitor has the original hanfu sprite and a 38 × 57 footprint.
- `assets/tilesets/suzhou_garden.tres` source 0: nearest, 32 px, no margin or
  spacing. The JSON next to the PNG maps each tile name to [column,row,width,height]
  in cells. Rows 0–1 are surfaces, rails, steps and decks; 2–4 are bank, turf
  and pea-gravel boundaries. Add 1/2/4/8 for filled NW/NE/SE/SW corners; slot
  0 is a scatter detail, not an empty tile. Row 5 holds plaster, caps and roof
  pieces. Later rows contain intact fixtures and bridge parts. No collision is
  baked into reusable art. Alter scene blockers when moving features.
- To rebuild reference geometry explicitly, use the staging commands below.
  Pillow is only needed for the first command. Inspect the staged assets and
  copy any desired changes into `assets/` **before** rebuilding the scenes.
  The scene tool reads the checked-in index, preserves the current spawn,
  objective and exit sections, and exports to another directory. Compare the
  result with local edits; do not blindly overwrite hand-adjusted art or shapes.

```sh
stage=$(mktemp -d)
python3 tools/paint_suzhou_garden.py --out "$stage/assets"
python3 tools/build_suzhou_garden.py --out "$stage/scenes"
```

## Regression and visual checks

```sh
for touch in 0 1; do
  PHONE=$touch PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/suzhou_garden.gd
done
```

To capture the route on a display, replace `--headless` with
`--rendering-method gl_compatibility --audio-driver Dummy` and supply a
writable `SNAP=/path/to/prefix-` for each run. The second run uses simulated
touch at 844 × 390, not a physical handset. The test drives the journey scene,
keyboard or virtual stick, click or touch paths, visitor and entrance,
请问/入口, pond observation and 正在, bridge both ways, terrace return, market
return and canal exit. It checks both characters against authored blockers.

The original 640 × 360 views repeated one wall strip, used a rectangular
pool and obscured the companion with exit labels. Matched desktop and
phone-sized frames were inspected after the change. Review caught a second
roofline behind the gate, tree roots extending into water and stray ripples
over stone near the southern shore. The final frames separate the canopy
from the roof, keep ripples within the bank, and leave the stairs and
visitor targets distinct. The atlas check covered 119 regions, 380 occupied
cells, a clear gate opening and 5 × 5 repeats of 20 opaque materials.
