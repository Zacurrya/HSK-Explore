# The central Chongqing walking network

This pass replaces the playable layout and street-facing art; it is not a
background swap. The playable world remains a compressed adventure map.
It preserves the published room IDs, named exits/arrival points, lesson
identities, hotpot interior, hotel, moped access, four parking bays, Line 2
and the Hongyadong transfer. Existing saves keep their progress. The host
rejects saved feet that no longer fall on a walkable surface and uses the
same named arrival point instead.

| District | Previous bounds | New bounds | What the player can do |
|---|---:|---:|---|
| Jiaochangkou | 1152×544 | 1408×736 | Walk past the station courtyard and two street crossings, then take the public stairhead down two turns into Shibati. |
| Shibati | 1152×640 | 1472×960 | Follow the broad stone descent, or detour through the lower tea court and rejoin it. The third flight physically leads down to the food lane. |
| Food lane | 1088×512 | 1280×704 | Enter the family hotpot shop under its red canopy, or take either stair down to the back market and walk around to the street toward the clock. The route from Shibati to Jiefangbei is no longer a single straight row. |
| Jiefangbei | 1024×480 | 1344×672 | Walk the arms of the cross-shaped pedestrian square, including the south shopping arm, then take the hotel side or the eastern departure. |
| Yuzhong roads | 2240×992 | 2560×992 | Use the existing road/rail/moped links or park and finish on foot via either edge of a planted court that connects Cangbai Road. |

Jiaochangkou, Shibati, the food lane and the square now use a common
32×32 terrain resource and original individually editable near-layer building
sprites instead of the old 3D blocks and flat bands. The old 3D scenery parts are
retained for source history but are not mounted by those four locations. The
road map uses the same stone, the same portal and shop families, and its own
existing flush crossings, lane markings and tactile strip atlas. There are
no traffic lanes on the historic stairs. Foreground facade feet meet a real
pavement or stone landing; no exposed house roof is used as walking terrain.

## Art and scale

- Adult original travellers remain roughly 54 px tall. A normal doorway
  opening is around 50–68 px tall. Shop bays stay about 90–125 px wide;
  building storey pitch is about 55–75 px after perspective compression.
  A readable 64 px foot passage is the practical minimum at gameplay scale.
  Both facade and ground use the same top-left light, dark 1–2 px edges,
  slate/stone/jade under cool ambient light and limited amber window/oxide-red
  awning accents. Shops retain stronger contrast than distant buildings.
- Sources: eight separate AI-assisted original architecture and geology sprites under
  `assets/art/props/chongqing_blocks/` (three Ba-Yu courtyard facades, four
  mixed-use/rail/restaurant assets and a sandstone outcrop). Cropped to silhouettes and native sizes
  from two transparent concept sheets, validated as RGBA. Shapes remain
  simple enough to read at the game camera; no reference-photo pixels.
- The 256×192 atlas `central_stone.png` uses six 32px rows, no gutters,
  adapted from the project's own materials. Row 0 warm paved stone; row 1
  gray pavers and street edge/tactile pieces; row 2 masonry and solid stone
  stair left/center/right/landing; row 3 rail start/middle/end/corner and ivy;
  row 4 hillside masonry; row 5 flat ceramic. Terrain fills its cell; rails
  and leafy pieces keep their alpha. The matching `.tres` does not
  introduce physics collision on decorative cells: the room's saved walkable
  markers, spans and small obstacle footprints are authoritative.
- No dynamic geometry generator is invoked in the game. The existing
  distant 2D silhouettes, active train model and route cinematics are
  preserved. Distant styles and the older indoor art are not part of this
  focused central-street material replacement.

## Geographic anchors
- [Chongqing city: walk through Yuzhong](https://english.cq.gov.cn/latestnews/news/202606/t20260608_15737768.html)
  explains the upper/lower Shibati link and surviving network of streets
  and lanes. The three stair flights and two court routes compress that
  topography without pretending to reproduce every surviving stair.
- [City commerce office: Jiefangbei commercial area](https://english.cq.gov.cn/specials/Shop/ShoppingAreas/202608/t20260812_15924731.html)
  documents the Golden Cross street pattern, Haochi snack street and wholesale
  quays. The cross-shaped inlay in the plaza follows that organization.
- [Chongqing city: Jiefangbei monument and transport](https://english.cq.gov.cn/specials/explore/PhotoPerfectSpots/202608/t20260810_15912652.html)
  documents the station approach, 27.5m monument and the modern buildings
  overtopping it. Historical and fictional businesses remain distinct.
- [Jiefangbei and Hongyadong night district](https://english.cq.gov.cn/specials/Eat/NightMarkets/202608/t20260813_15930087.html)
  describes the path from the modern centre to Cangbai Road and the shift
  from hillside shops to stilt architecture. Riverfront scenes are separate
  and are not regenerated by this recipe.

## Authoring and playtesting

Use `python tools/recipes/chongqing_native_blocks.py <name> --out /tmp/<name>.tscn`
for the four foot districts or
`python tools/chongqing/build_yuzhong_link.py --out /tmp/yuzhong.tscn`
for the road. Review the native Godot scene and apply only its intended
changes. `--replace` is opt-in and only for the specific output path; the
old downtown/food scene export scripts describe the pre-rebuild greyboxes.

Run with Godot 4.8 and fresh `XDG_DATA_HOME` for each test.
`PUDONG_TEST=1`, `PHONE_VIEW=0` / `1`, `OUT=<writable shot directory>`:
`tests/chongqing_preview.gd` (full preview forward and back, original traveller),
`tests/chongqing_city_layout.gd` (new branches, terrace collision, pedestrian
approach), `tests/chongqing_urban.gd` (separate bike/foot surfaces, four bays,
two transfers), and `tests/chongqing_stay.gd` (hotel).
Headless: `tests/chongqing_skyline.gd`, `tests/native_locations.gd` and
`tests/chongqing_city_depth.gd`. The last one uses exactly the campaign
entry method with Wuhan completion and the mountain handoff seeded.
No real-phone or New Game→Chapter 9 coverage is asserted.
