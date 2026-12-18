# Chongqing: make the distance visible

The playable character, rail and shop doors provide the near scale. The upper roadway
and lower landing cannot share a ground plane. Across a street the storeys should be
readable; across a valley it is the *silhouette*, not doors and signs, that should read.
This is a compressed navigation map, not an exact street survey.

## What changed

* **Liziba:** The actual sightline is from an organized viewing platform toward an
  elevated railway. Its game counterpart now has a granite apron and a waist-height
  rail ending **before** both station entries. Removed the three duplicate planters.
  The working train and its separate camera sequence remain unchanged.
* **Jiaochangkou and the Yuzhong road loop:** A middle-distance occupied block now
  sits behind the Line 2 portal and the passing route to the square. The crew can
  still get to the bays, both sides of the boulevard, station and pedestrian alleys.
  On the central islands the short market buildings have roof edges inside their
  footprints rather than growing upper floors across the pavement.
* **Shibati:** The uphill residential wall disappears *behind* the slope. A separate
  courtyard fronts the first landing and another fronts the downhill workshop lane.
  Two stone retaining faces terminate at the actual stair mouths. Removed the superseded
  placeholder meshes, trees in the middle of viewpoints and lantern strings that
  hovered in front of the houses.
* **Jiefangbei / food lane:** The clock now stands in an inhabited commercial square,
  with a continuous shopping podium in front of the distant office towers. The red
  awning is still the hotpot entrance. Loose stacks of bowls on the pavement were
  replaced with a covered service counter. Lantern strings are grouped above traders.
* **Hongyadong:** At 11F a separate timber gallery belongs to Cangbai Road. At the
  1F approach a matching gallery rises from the retail edge above Jiabin Road.
  Fewer large disconnected pendants. The balcony/lift, artist, cutscene, and connected
  walk to the textile quay stay intact.
* The furthest layer of individually placed tower sprites uses purpose-sized pixel
  footprints (11/16 of the near sprite, drawn at 1:1) rather than the same building
  made more transparent. Camera/parallax and the foreground player scale are unchanged.

The four original AI-assisted raster modules are editable independent PNGs, palette
graded and snapped to the native game grid. No third-party photo pixels were used.
The saved map nodes can be moved in the editor. Offline recipes reproduce their
placements. No runtime generator or static skyline screenshot is substituted for play.

## Geographic references
- [Chongqing International Communication Center: Liziba viewing platform](https://www.ichongqing.info/2018/08/31/liziba-station-lookout-platform-opened-to-public/) and [the relationship between the station and residences](https://www.ichongqing.info/2022/01/06/which-came-first-liziba-station-or-its-residential-building/).
- [Chongqing municipal government: Shibati links upper and lower town through stair landings](https://www.cq.gov.cn/ywdt/zwhd/qxdt/202105/t20210527_9333107.html).
- [Municipal geographical gazetteer: Hongyadong architecture, Jiabin and Cangbai approaches](https://dfz.cq.gov.cn/zqlswh/fjms_417821/202311/t20231102_12510878.html). The authored arcade and retail frontage are representative buildings, not reconstructions of named shops.

## Visual and route checks

Across two art passes, inspect the actual runner (not standalone sprite sheets):
Liziba lookout and moving train; the upper street; the first and second Shibati
landings; the counter and meals; the clock, parking and Linjiangmen canopy; Cangbai,
Jiabin and the bridge. First-pass captures exposed an apartment apparently floating
above the Shibati slope: putting it behind the hill crest and retiring the grey
prototype walls corrected it. The city sprites do not occupy the playable channel.

Godot 4.8. Each test uses a fresh disposable XDG data directory with PUDONG_TEST=1:
- tests/chongqing_preview.gd: connected Liziba–meals–Hongyadong and reverse route,
  the actual avatar and preview save isolation. Desktop and simulated touch, 41 captures each.
- tests/chongqing_urban.gd: both optional Line 2 transfers, walking, riding and parking.
- tests/chongqing_riverwalk.gd: campaign fixture, both stairways to the quay, optional
  scarf and saved mid-errand return. tests/chongqing_stay.gd: hotel, dawn and breakfast.
- tests/chongqing_city_depth.gd: seeded legitimate entry after the mountain handoff,
  plus native art, depth ordering, lookout gap and no unearned learning.
- tests/chongqing_skyline.gd: separate editable objects, pixel-snapped motion, near-ground lock.

Desktop window 640×360; simulated touch requested at 844×390, with 693×390 of
rendered gameplay in the viewport captures. No physical handset or whole-game
New Game to chapter 9 run is implied.
