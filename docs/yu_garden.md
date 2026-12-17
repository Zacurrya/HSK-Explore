# Yu Garden: building the courts

This is a compressed walking route, not a surveyed floor plan. Keep the arrival
pond, Mr Wu and all six story stop IDs in `day_garden`. The northern sequence
picks out the hall and hill from [Yu Garden's Sansui district](https://www.yugarden.com.cn/Page/WxyGarden/introduce-detail1.html);
the sculpted ridge draws on the [Dianchun district](https://www.yugarden.com.cn/Page/WxyGarden/introduce-detail3.html).
The pond galleries and bends follow the [Huijing district](https://www.yugarden.com.cn/Page/WxyGarden/introduce-detail4.html).
The white walls, dark pan tiles, [autumn ginkgo](https://english.shanghai.gov.cn/en-SeasonalTreats-travelinshanghai/20251212/814d88bbf078486e8ef8a6a4e4315324.html)
and broken rock silhouettes use Shanghai's [classical garden description](https://english.shanghai.gov.cn/en-Parks/20241118/3ab0a509201343a59102f9bc63a3aab4.html).
The art is original; no part of a reference photograph is included.

- Edit `scenes/chapter_02_shanghai/parts/yu_garden_expansion.tscn` directly.
  This is one seamless world with the parent scene, not a new room. Mr Wu and
  the outer objectives stay on the parent. Check footprints in the Collisions
  group, not on generic tiles. Paths are solved by LocationHost.
- Source 2 in `assets/tilesets/yu_garden.tres` owns the current 32 px cells.
  Its [key](../assets/art/tilesets/yu_garden_courts.json) lists footprints;
  anchors are at the top left, including whole gates, halls and trees. Keep
  sources 0 and 1 available to open older layouts. Avoid mixing their scales.
- `python3 tools/draw_yu_courts.py` (Pillow) explicitly repaints the PNG and key.
  Update the TileSet if adding or moving cells. `tools/generate_yu_garden.gd`
  reads `tools/recipes/yu_garden.json` only when rebuilding a **missing** scene.
  Here actors carry resident-sheet rectangles and an X offset to stand beside them,
  not on them; signs are text, centre X, top Y, width. Keep the recipe in sync with deliberate edits. The old refinement is
  baked in; replaying an empty refinement never rewrites the saved scene.
- Run `godot --headless --script tests/yu_garden_tileset.gd`. For review compare
  the saved scene in a 640 × 360 nearest-filtered viewport from the same camera
  upper-lefts before and after: (0,0) pond, (650,56) hill, (1110,232) dragon
  arch, (1600,472) east exit, (0,455) west gate, (655,290) bridge, (1210,40)
  Wanhua, (1600,80) Dianchun, (0,48) pond approach, (320,205) west gallery and
  (985,472) south court. Check labels, opening clearance, post footprints,
  waterfront joins and nearby actors, including at crop boundaries.

## Prop staging checks

The `RearPlanting` layer is behind the enclosure. It keeps roots and culms
from covering masonry and windows while retaining leafy silhouettes above the
wall. The Jade Rock has its own stone apron south of the Dragon Wall, with the
label below the rock rather than over either landmark. Keep the Inner Garden's
three central stair tiles clear of planting, and the east bridge rail ends
clear of the pool stones. Both bridges and all three moon-gate axes are unchanged.

For a playable check beyond path geometry, run:

```sh
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/yu_garden_walk.gd
```

It walks all six stops, approaches all ten fact speakers, and then crosses every
bridge and moon gate in both directions without leaving the location.
