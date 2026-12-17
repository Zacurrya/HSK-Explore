# Shanghai • 2.5D art sources

These are new mesh builds, not conversions of the former sprite or tower files. The
exterior camera and props live in the scene tree. Open each embedded SubViewport
in the editor to edit its orthographic camera, sunlight and model transforms. The
flight uses supersampled linear compositing; the walking scenes keep nearest sampling. Characters and all walking controls stay 2D.

- **FlightIntro**: the twinjet uses the blue tail and gold stripe of the original
  art. Its landing gear is a separate mesh. The Touchdown marker and the second
  camera's tarmac are aligned at 640 × 360. As the aircraft flares, the airport
  rolls past between two authored transforms. The cabin handoff and Skip share
  the previous fade. The airport includes [Terminal 2's curved roof motif](https://ap.hunterdouglas.asia/project/pudong-intl-airport-term-2),
  a glazed two-level concourse, roof skylights, articulated jet bridges, a
  layered low airside skyline, textured apron and inset runway lights. These
  are stylised night-set proportions, not an airport plan or runway chart.
  The aircraft stays 128 × 72 at scene scale, rendered at 512 × 288 with
  anti-aliasing. On wide phones the camera extends horizontally instead of
  stretching the aircraft. The airport viewport is inactive during cruise.
  A soft ground shadow makes the wheel contact visible without duplicating
  the silhouette. The city pan, landing cue, sound levels and handoff stay intact.
- **Crossing**: Dongjin passes from the west bank towards Lujiazui. Model cues
  (the white curved foredeck, gold bands and open stern) come from the city's
  [public ferry photograph](https://english.shanghai.gov.cn/en-Transportation/20250910/65267b72530645bdacc119d56380d363.html).
  This is a representative passenger ferry, not a claim that a specific hull
  operates the [Dongjin route](https://english.shanghai.gov.cn/en-Latest-WhatsNew/20261120/9bc15216333f460ea070fdc0720c8724.html).
- **LujiazuiPlaza**: a single land-side backdrop keeps the plaza continuous while
  the player walks. The footbridge, shops, trees and three high-rises use forced
  perspective. The separately editable Pearl has [three shafts and eleven
  spheres](https://www.otis.com/en-KW/our-company/global-projects/project-showcase/oriental-pearl-tower).
  Its scale and the distances between landmarks are compressed for play.

The game imports the five committed binaries without Blender. To produce editable
Blender files **without** overwriting the game's models:

    blender -b --factory-startup --python tools/build_shanghai_models.py -- --blends /tmp/Shanghai

To review only the two flight models without replacing the committed assets:

    blender -b --factory-startup --python tools/build_shanghai_models.py -- --only river_jet pudong_runway --output /path/to/fresh-output

Only add `--write` to intentionally replace the selected GLBs from this source. Then
reimport with Godot. Verify with fresh test saves:

    XDG_DATA_HOME=$(mktemp -d) PUDONG_TEST=1 godot --headless --script tests/shanghai_models.gd
    XDG_DATA_HOME=$(mktemp -d) PUDONG_TEST=1 godot --headless --script tests/waterways.gd

## Pearl architecture and visitor floors

The [Shanghai Society of Civil Engineering](https://www.cnssce.org/50/201308/1220.html)
and [a profile of the structural designer](https://tzb.jcu.edu.cn/info/1008/1013.htm)
inform the 7 m rakers, 9 m shafts, and 50 m / 45 m globes. The
[Shanghai Archives](https://www.shda.gov.cn/dawh/csjy/202509/t20250919_75918.html)
documents a 350 m main structure, 468 m overall height and the historic silhouette.
The [municipal photograph](https://english.shanghai.gov.cn/en-ShanghaiMust-Visit/20261211/a0abe30a9c7c497ba12a7323ea8836f1.html)
and [lower-sphere photograph](https://commons.wikimedia.org/wiki/File:2010_Oriental_Pearl_Tower,_Shanghai_01.jpg)
show the radial supports, silver caps and triangular glass. This is original
stylised game geometry, not a survey. No photograph is distributed in the build.

The two indoor scenes are playable interpretations, **not** measured plans. A
walkable, transparent section evokes the [259 m suspended gallery](https://www.shanghai.gov.cn/nw31406/20250102/56e5a7b7fc9f4ba8977d404e12ce9098.html).
The westward view places the riverside façades and clock tower on the far bank.
The display tables model the two shores instead of reusing station counters.

Edit the placed cells directly in the saved lobby/deck scenes. For new rows,
corners, returns and fixtures, see [the atlas index](../assets/art/tilesets/pearl_gallery_index.json).
The legacy source 0 remains available. To rebuild the original pixel art, run
`python tools/build_pearl_atlas.py --write` with Pillow installed; this never
overwrites the two authored scene layouts. Run `tests/shanghai_exploration.gd`
with the same isolated environment as above to exercise the real lift transition.

The lobby and deck each use **one** transparent, orthographic 3D stage
(`Environment/Fittings/Stage`), rendered once at the native 960 × 576 map
resolution. Open the matching `parts/pearl_*_fittings.tscn` to move or replace
individual model instances. For a prop resting at map pixel (x, y), set its
Godot position to `Vector3(x, 0, 2 * (y - 288))`; move its matching 2D blocker
in the location scene as well. The floor, glass, views and signage remain 2D.
The atlas's flat fixtures are available for alternate layouts, not painted
under their 3D counterparts. Re-export the eight original fittings with:

    blender -b --factory-startup --python tools/build_pearl_fittings.py -- --write

Use `--blends /tmp/Shanghai` instead of `--write` for editable Blender files.

## First ground-level Pearl approach

At the Lujiazui viewing point the existing guide’s lesson leads into a short, skippable, real-time 3D shot. It shares the original `oriental_pearl.glb` and the same new editable Gate 1 vestibule as the playable plaza. The ground-level lens starts with the steps, tips upward without rolling off the entrance axis, and finishes with the doors, both main globes and the antenna in view. A one-native-pixel plum silhouette complements the original pane mullions and colored materials. The modeled forecourt is an original, compressed interpretation; the [Shanghai guide locates Gate 1 at No. 1 Century Avenue](https://english.shanghai.gov.cn/en-TravelServices/20240513/2f4c60d4aee24cbc8b4c9b074ff9e5e8.html) and the [municipal tower profile confirms the 468 m height](https://english.shanghai.gov.cn/en-ScenicSpots/20231205/19a5f5184eca45728fd57a4d4c8efc61.html).

The street retains the guide, taxi and distant tower, **not an entrance**. Skip or watch the original shot and control resumes in `day_pearl_forecourt.tscn`. The near view uses its own editable 3D camera and model instances in `parts/pearl_frontage.tscn`. The [municipal tourism notice](https://cmp.whlyj.sh.gov.cn/CMP/news_view.ac?id=96c77bbbdda14bf1a87b449e1b64a9d9) distinguishes the tower's city plaza from its ground-level hall. Distances, stall locations, visitors and dialogue here are fictional, not a survey. The existing `tools/build_pearl_gate_approach.py --replace` rebuilds the **film and shared gate**, not this gameplay composition.

Run `python3 tools/build_pearl_plaza_detail.py` to verify the two embedded camera sprites and two ground layers. Only `--replace` writes the packed arrays. Other scene elements remain hand-editable in Godot.

The playable scene uses two directly editable TileMapLayers on the native 32 px grid. CityPlaza uses the first paving row of the Bund atlas: columns 9–14 of the map form the light walkway flanked by darker bands, leading to the steps on x=384. Keep the projected gate mat aligned to the objective at (384,216), and leave that approach clear of NPC feet. Both camera sprites use the same embedded 13×9 hand-held camera and 7×7 glint, with offset shutter beats. Neither the vendors nor the photo group gates progress.

Use the entrance at the top of the steps for the existing ticket lobby arrival at (80,490). The carpet returns to the plaza; the south path returns to Century Avenue. Re-entry skips the guide and film. A completed ticket lesson resumes at the lift. The existing Scene Preview key plays the same shot and lets the player walk both directions without writing campaign progress.

Run `XDG_DATA_HOME=$(mktemp -d) PUDONG_TEST=1 godot --headless --script tests/pearl_first_approach.gd` in an imported project. For desktop and emulated phone captures, set `SNAP` to an existing output directory and replace `--headless` with `--rendering-method gl_compatibility --resolution 640x360` on a display. Review the film, sightlines, photographer and stall interactions, threshold, lobby spawn and return path.
