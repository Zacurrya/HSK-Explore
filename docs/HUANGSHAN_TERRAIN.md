# Chapter 5: Huangshan on foot

The [Huangshan Scenic Area master plan, ch. 9, printed p. 68](https://hsgwh.huangshan.gov.cn/group1/M00/02/7D/wKgoC1_Auv-AODLOAB0M_MT9Cmo498.pdf#page=78) traces the traditional ascent from Yungu Temple via White Goose Ridge and Shixin Peak towards Beihai. [UNESCO: Mount Huangshan](https://whc.unesco.org/en/list/547/) describes the granite, gnarled pines and cloud sea. The route compresses those changes in elevation and vegetation. The lodge, shelter, clinic and viewing terrace are fictional; this is not a trail or facility map. The lookout tree is a windswept pine, not a claim that the named Greeting Pine grows on this trail.

## Walk

The Hangzhou road ends at the foothills. Leave the moped there, walk the five maps and use the existing travel checkpoint before riding to Jingdezhen. The earlier rail forecourt stays available as an authored draft only, never as a required transfer. Preview exposes each walking map separately. A brass double chevron on the near side of a map marks the previous room, not the train. Reverse travel requires a matching forward link and returns to the parent’s FromNext marker.

- **Lodge.** A kitchen with steamer baskets, tea and broth opposite the gear racks. Three flights feed a timber gallery. The cook offers 茶很热.
- **Trailhead.** Pick either lower climb and cross the shelf to one of two offset upper flights. The weather desk is to the west, the open gate to the east. Contrast 今天很冷 with the earlier tea.
- **Shelter.** Use the timber side galleries or the stone aisle across the fog. The guest offers water with 喝水吗？
- **Trail clinic.** Follow the cross aisle past the cots, dispensers and reception to the north-east door. The receptionist recombines the earlier words into 喝热水.
- **Viewpoint.** Three ascents wind around exposed granite spurs, with separate landings above the clouds. A painter to the west says 看那边. At the paired lanterns the keeper stands just beside, not on, the summit checkpoint, with the bent pine in view.

Each blue speaker has an authored `talk_offset` so tapping their sprite approaches from the side, not directly behind their head. It still uses the obstacle-aware route. Each blue conversation is optional and introduces its words before one recall. Completing it marks its stable ID; a repeat chat does not award another practice result. The required route and outbound checkpoint remain independent of these exchanges.

## Editing

Open the location in `scenes/chapter_05_huangshan/`. Edit `Environment/Terrain` for the four native paint layers and foot-sorted fixtures in `Fittings`. Keep the protagonist, residents, environment and fixtures in one Y-sort chain; use a negative Z only for floor details, shadows and background art. Do not bake actors or collision into a backdrop. Mist is drawn only through the non-walkable openings. The continuous sunrise strip spans the top 1,088 × 128 pixels of the summit.

The location's native `Collisions` and `Walkable` shapes, not atlas collisions, define the route. The two switchback maps have separate editable shape scenes under `parts/`. Reconcile any layout changes with `tools/recipes/huangshan_tiles.json`; the greybox placement recipe records the earlier draft dialogue anchors and is **not** the live terrain source. Keep all six saved scene keys.

- One atlas cell = 32 × 32 logical pixels, no margin or separation. `assets/art/tilesets/huangshan_ascent.json` records [column, row, width, height] in cells. Large art is an editable Sprite2D region.
- Walkable plan symbols: `.` flagstone, `:` earth, `+` deck, `=` stair, `o` ridge or aisle, `_` clinic. Others are solid: `m` scrub, `h` cliff, `~` open air, `p` gear, `a` supplies, `w` wall, `c` partition, `f` planter, `k` counter, `b` bench, `r` roof. Rails use [start column, row, length]; decor uses [atlas key, foot X, foot Y, optional Z, optional Y offset in pixels]. Positions are in cell units.
- The editor helpers below create **missing** files only. Add `--replace` only to rebuild intentionally: the drawing helper replaces ascent artwork and its atlas; the scene helper repaints all five terrain parts and recreates the two switchback shape pairs. Neither rewrites host scenes, spawns or actors. The legacy `generate_huangshan_terrain.gd` handles only the inactive rail draft.

```sh
python3 tools/draw_huangshan_ascent.py  # Pillow; no input art
python3 tools/build_huangshan_ascent.py
godot --headless --import
godot --headless --script tests/huangshan_terrain.gd
for input in keys stick tap; do
  XDG_DATA_HOME="$(mktemp -d)" PUDONG_TEST=1 HUANGSHAN_CONTROL="$input" \
    godot --headless --script tests/huangshan_journey.gd
done
```

The terrain test compares every cell with saved geometry and tests access from each spawn to all open cells, speakers, objectives and exits. The journey test enters from the road with a fresh profile, checks saved starts, climbs, returns, optional lessons, checkpoint and the next city. It drives movement actions, simulated touch-stick events and local mouse taps (long off-camera destinations use the same path solver). For walk captures, provide a pre-existing `SHOTS` directory with a live display instead of headless mode. For matched fixed cameras at 640 × 360 and 844 × 390 use `tests/huangshan_views.gd` with a fresh profile and `SHOTS`. These fixed cameras are for art comparison, not walking proof.
