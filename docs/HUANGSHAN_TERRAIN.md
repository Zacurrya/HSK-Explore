# Chapter 5: Huangshan on foot

The traditional Yungu Temple ascent passes White Goose Ridge and Shixin Peak toward Beihai. This is a **compressed, fictional mountain walk**, not a trail guide or a map of actual facilities. The forked stair runs, resting places and final eastern viewpoint borrow the progression from foothills to exposed ridges. Tilted pines, stone needles and a cloud sea distinguish the upper slopes. Sources: [Huangshan Scenic Area master plan, chapter 9, printed page 68](https://hsgwh.huangshan.gov.cn/group1/M00/02/7D/wKgoC1_Auv-AODLOAB0M_MT9Cmo498.pdf#page=78) and [Mount Huangshan, National Immigration Administration](https://en.nia.gov.cn/n147428/n147498/n147770/n147915/c159129/content.html).

- **Rail arrival:** optional forecourt with two waiting areas, a planted plaza and a stepped approach. The rail location remains available under its original key; it is not required for arrival by road.
- **Lodge:** the equipment and kitchen wings share a timber gallery; three stairs connect to the lower rooms. The campaign enters here on foot.
- **Trailhead:** dirt switchbacks, stepped east and west approaches, a central stair and two weather kiosks flank the upper terrace.
- **Shelter:** two side galleries and a central passage through the fog shelter. The lower deck leads to the clinic.
- **Clinic:** fictional aid station with two perpendicular circulation aisles, waiting benches and supply bays.
- **Summit:** the outside stairways and divided central stair have a shared terrace. The upper rail frames an uninterrupted 1,088 px dawn panorama. The pair of lanterns marks the direction of the native `Objectives/TravelCheckpoint` marker. The keeper remains a separate actor. Travel and challenge logic live outside the terrain scenes.

## Editing

Open a location in `scenes/chapter_05_huangshan/`. Its `Environment/Terrain` part owns the paintable layers and scenery. Edit blockers under `Collisions` and floor regions under `Walkable` in the parent location; these native shapes, not tile collisions, control navigation. Keep the source masks aligned when deliberately changing terrain. The greybox metadata stays for compatibility with draft encounters and the campaign's native navigation. Draft labels and placeholder rectangles are gone.

`tools/recipes/huangshan_tiles.json` is an editor-only set of 32 px plans. Walkable symbols: `.` flagstone, `:` earth, `+` board, `=` stone stair, `o` slate, `_` porcelain. Other symbols: `m` moss, `h` cliff, `~` mist, `g` glazing, `p` equipment, `a` medicine, `w` lodge wall, `c` clinic wall, `f` planter, `k` counter, `b` bench, `r` roof. Trees and details use tile anchors; rails are [x, y, length]. The atlas key is `assets/art/tilesets/huangshan_native_index.json`. Borders use four-way masks with separate internal corners. Steps have left, middle and right parts for landing, tread and foot. No margin or spacing; the last two slots are unused.

To rebuild art deliberately, run `python3 tools/draw_huangshan_tiles.py` with Pillow, then import in Godot. The following editor command only creates **missing terrain parts**; it does not overwrite a saved part, placement, NPC, marker or collision shape.

```sh
godot --headless --script tools/generate_huangshan_terrain.gd
godot --headless --script tests/huangshan_terrain.gd
godot --headless --script tests/hsk1_greybox_dialogue.gd
```

The chapter test compares all six floor plans with actual saved geometry and checks eight-pixel navigation with five-pixel obstacle clearance from each spawn to every open cell, NPC, objective and exit. It also verifies bidirectional location links. Use the campaign test separately for the story transitions.
