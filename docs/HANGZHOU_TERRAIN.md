# Hangzhou terrain first pass

Two playable location layouts on the 32 px grid:

- **West Lake promenade:** stone quays, a central causeway and an added pedestrian crossing over the western channel. Native willow sprites and bank planting separate the water from the walkway. The bridge is a compressed invention, not a surveyed copy of Su Causeway or one of its crossings. [West Lake Cultural Landscape, UNESCO](https://whc.unesco.org/en/list/1334/).
- **Longjing tea village:** hillside rows, paver and earth routes, two slope buildings, an outdoor tea-drying counter and a paved tasting courtyard. The village is an original composite inspired by the West Lake Longjing growing area, not a surveyed street map. [Longjing plantations, Hangzhou municipal government](https://eng.hangzhou.gov.cn/col/col811217/art/2026/art_63d33b1af02c4e5485f46fc0b915f0fa.html).

`Objectives/LongjingTeaCheckpoint` (ID `hangzhou.longjing_tea`) is an editable stand point in the courtyard, not an encounter. Existing speaker identifiers, arrival coordinates and destinations are unchanged. Transit/quest wiring, guesthouse, tea shop and arrival interiors are outside this pass.

## Editing

Open `west_lake_walk.tscn` or `longjing_tea_village.tscn`. Open the instanced `Environment/Terrain` subscene directly to paint its named TileMapLayers. The old colored guides are retained hidden. Use the location's `Walkable` and `Collisions` groups to make any route edits physical, including shifts to the crossing rail or bank. The water does not need a runtime overlay.

The atlas `assets/art/tilesets/hangzhou_native.png` is a 16 × 8 grid with no gutter. `hangzhou_native_index.json` maps each named tile to its atlas coordinate; side masks are ordered N,E,S,W, with separate concave corners. Terrain tiles are opaque. Shore edges, rails, roofs, windows, steps, tea hedges and other overlays use actual transparency as appropriate. The two-cell willow is a separate cutout sprite. To redraw the atlas from source, run `python3 tools/draw_hangzhou_tiles.py` (Pillow). To reconstruct **missing** terrain parts, open `tools/generate_hangzhou_terrain.gd` in Godot and use File → Run. It never overwrites a saved terrain part or works at runtime.

From the project directory:

```sh
XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/hangzhou_terrain.gd
```

This verifies both native scenes, terrain coverage, tile IDs, the bridge and its impassable banks, the tea checkpoint marker, story-objective reachability and the chapter links. It does not play the full chapter story.
