# Wuhan: street lessons and Yellow Crane Tower

The fourth moped leg now arrives on Optics Valley's pedestrian street. Walk through the skybridge, visit Dream Plaza, and continue to the river and Yellow Crane Tower. Travel between the districts is compressed. The former HUST campus scenes and storyline are not used; saved games at those stops resume at the closest public district or landmark.

All 37 words from the 13 removed campus encounters appear in short optional exchanges on the street, skybridge or in the mall. The school vocabulary belongs to the community event, language and reading to the conversation table/bookshop, and film/music vocabulary to the cinema and street performer. Interactions introduce up to three words at once.

Ms He, a bookbinder who taught Wen to sketch, hosts the Wuhan checkpoint. The traveller identifies Tao in Wen’s photograph and turns it over to read Ms He’s note about the passport. At the Dream Plaza book fair, Bookseller Qiu identifies the bookbinder and says where she is working today. At the summit Ms He recognizes the passport holder. She asks for the traveller’s account rather than accepting Tao’s claim to be their teacher, and gives her full name, He Xiangu, after hearing it. The lady in the photograph and the woman in the tower share a single character texture. The West Lake flautist remains unnamed. Each round selects a word the traveller has met from one theme: identity, direction, quantity, verb patterns, or everyday time/food. A miss receives the normal reminder and never traps the player. The notebook preserves the first outcome. This is a game chapter milestone, not an official HSK certification.

Architectural reference: [Wuhan municipal guide to Yellow Crane Tower](https://english.wuhan.gov.cn/travel/tourist4attractions4an4incomplete4list/202110/t20211026_1819226.shtml). The five-storey form, tapered outline and golden upturned roof stand on a compressed version of the Snake Hill approach.

Tests (fresh saves): `tests/wuhan_finale.gd`, `tests/wuhan_native_maps.gd`, `tests/yellow_crane_exterior.gd` and `tests/moped_campaign.gd`.

Dream Plaza uses three playable areas (atrium, upper gallery and food hall). The former snow-park autosave redirects to the food hall and the postcard attendant retains 读, 读书 and 写. The food-hall exit now leads straight to Snake Hill. The mall-size fact cites [Wuhan Commerce Bureau’s reporting](https://sw.wuhan.gov.cn/xwdt/mtbd/202611/t20261110_2877093.shtml) and [Wushang’s description](https://www.wushang.com.cn/view/4080.html): around 800,000 m² total floor area and a single all-commercial complex, not a claim about largest leasable retail area.

## Twelve playable stops, both ways

The river road leads into the west end of Optics Valley. Follow its changing shopfronts east and turn south for the elevated walk. A passenger there points out the Line 2 connection to Baotong Temple. The cut to Dream Plaza represents a journey across districts, not adjacent buildings. The atrium and upper walk lead to a food hall, then the route cuts to Snake Hill. Each of the eleven connections has a physical way back, a return landing on the appropriate side of the room, and an immediate-predecessor check. Returning does not replay objectives or award a lesson.

The five original pixel murals interpret the themes described in the [Wuhan Education Bureau account](https://jyj.wuhan.gov.cn/zwdt/jydt/202408/t20240813_2441493.shtml) and [People's Education Press account](https://www.pep.com.cn/rjdt/mtbd/202408/t20240826_1994374.shtml): crane in the clouds, tower history, poets, brush painting and the Yangtze. Alternating staircases, window positions, red screens, floor patterns and room sizes are gameplay choices, not surveyed interiors. The teacher is beside the actual fifth-floor interaction point. The painted pine points beyond the review to Lin Tao in Beijing's Forbidden City; this does not unlock a playable Beijing.

### Editing and verification

- The shipped scenes are the editable source for layout. Open their TileMapLayer, Environment, NPCs, Exits and SpawnPoints in Godot. The road uses the regular rider renderer. Architectural props, residents and the walking traveller use foot-level depth where they meet. Existing editable landmark meshes remain separate.
- To regenerate the 64-tile, 32-pixel bank (first 40 IDs unchanged) and base fixtures, run `python tools/draw_wuhan_galleries.py`. Run `python tools/draw_wuhan_lanes.py` for the 18 street, market and museum textures, then import both sets in Godot. `godot --headless --script tools/bake_wuhan_galleries.gd` is a one-time migration; it skips upgraded rooms so it cannot overwrite subsequent placements. Do not regenerate live maps with the historical greybox recipe.
- Verify on disposable saves. This walks forwards, checks every return and re-entry, answers all 13 local recalls and the five review prompts, checks the retired stops, and reloads the outcome.

```sh
for mode in keys stick path; do
  XDG_DATA_HOME="$(mktemp -d)" PUDONG_TEST=1 WUHAN_CONTROL="$mode" godot --headless --script tests/wuhan_journey.gd
done
```

Godot renders at 640×360 and 844×390 were compared at the same 21 world positions and during the journey. Early captures exposed a teacher far from the interaction, busy rugs, restaurant seating that cut through planters, misplaced glass trim and the traveller drawing over gate roofs. The final pass aligns the teacher with the review, clears the seating and central aisles, clips the trim and sorts the occluding elements. Touch and the wide phone display are simulated, not physical-device checks.

### Market lanes and museum routes

The 11 pedestrian rooms have a second one-time migration, `tools/refine_wuhan_lanes.gd -- --refine-wuhan`. It only reads pre-lane gallery rooms and skips finished ones. Make later changes directly in the saved scenes. Keep the directory attendant and her marker west of the escalator: an objective tap snaps within 70 px of the point 45 px above the escalator. A seated or standing contact inside that radius may be reachable with the stick but impossible to tap.

In addition to the journey checks above, test the detours, all contacts, pedestrian paths and actual input routing. The last two commands need a rendering display. They follow the whole chapter by choosing visible on-screen destinations rather than supplying precomputed routes to the player. The phone-sized test uses Godot touch-to-mouse emulation, not a physical device.

```sh
XDG_DATA_HOME="$(mktemp -d)" PUDONG_TEST=1 godot --headless --script tests/wuhan_lanes.gd
XDG_DATA_HOME="$(mktemp -d)" PUDONG_TEST=1 WUHAN_CONTROL=click godot --resolution 640x360 --script tests/wuhan_taps.gd
XDG_DATA_HOME="$(mktemp -d)" PUDONG_TEST=1 WUHAN_CONTROL=touch godot --resolution 844x390 --script tests/wuhan_taps.gd
```
