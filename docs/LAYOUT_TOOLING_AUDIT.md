# Layout tools: retirement boundaries

Author static locations and UI in the native Godot editor. Restore a lost scene from version control rather than rebuilding it from a recipe. The runtime, editor validators, art source, atlas import, audio processing and tests are different responsibilities; do not delete them because a filename starts with `build_` or `generate_`.

## What was retired

The inventory before this pass was 42 Godot tools, 42 UID sidecars, 141 Python tools and 12 JSON files. The following were closed, editor-only sets: no startup/export hook, live scene, game script, import plugin, test or other builder loads their scripts or UIDs. There is no tracked CI pipeline invoking them. The project exports all resources, not an explicit list of these tools. The historical label audit enumerates the JSON that exists; it does not require a specific count. Tests for the terrain, city and menu load native resources directly.

| Former editor entry point / recipe | Source of truth today |
| --- | --- |
| `generate_main_menu` (made a parallel generated copy, never the configured main scene) | `scenes/ui/main_menu.tscn` is the configured startup scene |
| `generate_shanghai_expansion` + `shanghai_expansion.json` | Chapter 2: `parts/yu_garden_expansion`, `parts/bund_promenade_expansion`, `day_huangpu_ferry`, `day_lujiazui`, `day_pearl_lobby`, `day_pearl_deck` (.tscn). The old tool already skipped the dedicated garden. |
| Its two subclasses `generate_bund_city`, `generate_moped_road_stops` + their JSON | Chapter 2 `parts/bund_city.tscn`; `scenes/shared/road_stops/road_{hangzhou,huangshan,jingdezhen,wuhan}.tscn`. Existing facade, ferry and plaza subscenes remain. |
| `generate_hangzhou_terrain` → `generate_hangzhou_cells` + `hangzhou_tiles.json` | `scenes/chapter_04_hangzhou/parts/west_lake_terrain.tscn` and `longjing_terraces.tscn`. The former builder already skipped the native shoreline. |

No static scene, PNG, model, TileSet, importer, audio source, dialogue, save key or gameplay test is removed. Old sources remain in Git history.

### Native location and transit validation

The two general editor JSON files, their `generate_location_scenes` EditorScript and its UID are retired. `tests/native_locations.gd` now resolves live story stops and non-story room keys through the game's registry, mounts the committed scenes, and checks floor continuity, tile materials, interaction markers, collision and travel. `tests/suzhou_station_architecture.gd` checks the actual mounted station architecture for its instance, floor registration and obsolete overlapping walls. Neither test reads an editor layout fixture.

The historical Pudong mezzanine layout writer was referenced only by that retired fixture and the staging note. Use the saved `day_balcony.tscn` and the existing keyboard/touch route test; the original plate-processing utility and the source artwork remain.

### Hangzhou: saved rooms and shoreline

Retired `build_hangzhou_spaces.py`, `build_jixian_shore.py` and `apply_hubin_water.py` from `tools/`. Their only executable dependency was the old shore writer importing the water updater. No runtime, editor startup, import pipeline, tests or CI invoke them. The water updater expected an old `OpenLake` TileMapLayer, not the current native Sprite2D and depth gradient. The shore writer could overwrite the current banks, paving and collision with the former inlet layout.

The 18 saved lane, courtyard, terrace, tea shop and road parts and all four Jixian layout parts are retained. Keep authoring the committed native scenes. The fitting, courtyard and terrain atlas processors, original textures and pavilion asset are unchanged; earlier source remains in Git history.

## Remaining `tools/recipes/` inventory

This is a dependency list, not a workflow for constructing new layouts. The legacy test fixtures below must be migrated to assertions about native markers, collisions, surfaces and routes **before** removing them. Do not move layout JSON into a new folder to keep the same duplicate source of truth.

| File | Why it remains / next step |
| --- | --- |
| `hsk1_greybox_locations.json` | `tests/hsk1_greybox_dialogue.gd` and `tools/generate_hsk1_greyboxes.gd`. Reconcile native NPC bindings with the dialogue catalogue; do not lose coverage of unreferenced/missing encounters. |
| `bund_live_props.json` | `tests/bund_live_props.gd`, `tools/build_bund_live_layer.gd`. Keep the regression for occupied pavements and layer registration when converting it. |
| `huangshan_tiles.json` | `tests/huangshan_terrain.gd`, `tools/generate_huangshan_terrain.gd`, `tools/build_huangshan_ascent.py`; includes walkability assumptions used in testing. |
| `jingdezhen_kiln_courtyard.json` | `tests/jingdezhen_kiln.gd`, `tools/build_jingdezhen_kiln.gd`. Test the saved kiln fixtures, not a parallel layout. |
| `wuhan_city_landmarks.json` | `tests/wuhan_city_landmarks.gd`, `tools/build_wuhan_city_landmarks.gd`, `tools/refine_wuhan_city_landmarks.py`. Preserve native landmark/anchor checks. |
| `yu_garden.json` | `tests/yu_garden_landmark_labels.gd`, `tests/yu_garden_tileset.gd`, `tools/generate_yu_garden.gd`, `tools/refine_yu_garden.gd`. Replace recipe label/tile assertions with checks on the editable garden. |
| `chongqing_native_blocks.py` | Python module imported by `tools/chongqing/build_yuzhong_link.py`; retiring the file alone would break that tool. Review both after verifying their native districts. |
| `dongjin_passenger_spaces.py` | Mixed passenger-space, painted fittings, character/atlas and cinematic sources, referenced by ferry notes and `tools/waterways.py`. Separate original artwork from layout output before retiring any part. |
| `huangshan_river_road.py`; `jingdezhen_rain_road.py`; `jingdezhen_shelter_district.py`; `suzhou_arrival_hall.py` | Mixed tile extraction/original artwork and layout output, not four disposable scene copies. Protect their art inputs/provenance; retire layout portions separately. |
| `pudong_mezzanine_art.py`; `jingdezhen_rain_audio.py` | Keep: stages art from approved source plates; produces indoor/outdoor audio, respectively. Neither designs a level. Candidates for a later move to art/audio tooling with their documented invocation paths. |

Other tool families still need case-by-case review: `tools/art/` and `tools/chongqing/` mix art with assemblers; `tools/audit_*` are validators; the speech/mandarin/render and paint/atlas families include source assets and processing. `tools/audit_location_labels.py` dynamically inventories surviving recipe files alongside live scenes for audit purposes only. Older `bake_*`, `assemble_*`, `build_*`, and `refine_*` tools sometimes combine scene mutation, original art, or compatibility exports. Check actual output and callers, including Python imports, before retirement. A zero direct-reference count is not evidence that unique artwork is disposable.
