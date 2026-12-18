# Chongqing vertical street work package

> **Current central route:** see [the native central rebuild](CHONGQING_NATIVE_CENTRAL_REBUILD.md). This older design describes the prototype central street layout and art; its Hongyadong/Liziba notes are separate. Do not regenerate the rebuilt central rooms using the old all-room exporter.

An unreleased set for the Chapter 9 draft. Five rooms are saved under
`scenes/chapter_09_chongqing/`; they do not change story, save, released menu,
curriculum data, or another owner's district. The integration harness must
resolve the room names below to that folder.

| Room key | SpawnPoints | Exits | EncounterAnchors |
| --- | --- | --- | --- |
| cq_jiaochangkou_upper | from_liziba, from_shibati | to_liziba, to_shibati | safe_crossing, take_list |
| cq_shibati_lower | from_jiaochangkou, from_food_lane | to_jiaochangkou, to_food_lane | first_landing, confirm_levels, second_landing, side_alley |
| cq_jiefangbei | from_food_lane, from_hongyadong | to_food_lane, to_hongyadong | clock_story, supper_guest |
| cq_hongyadong_upper | from_jiefangbei, from_riverfront | to_jiefangbei, to_riverfront | BalconyView, safe_crossing |
| cq_hongyadong_river | from_upper | to_upper | RevealPoint, safe_crossing, bridge_sketch |

The upper-to-lower Shibati route stays walkable across two flights inside one
authored scene, not through an automatic teleport. Cangbai Road and Jiabin Road
are different elevations and bounded rooms; the lift counts between 11F and 1F in either direction. The paths are shorter than the real places and the crossings are
authored for the game. Residents and lessons are separate from the district
geometry. The RevealPoint is a functional player position on the riverfront,
with the separate 16:9 cinematic attached during integration.

Each scene has explicit 32×32 TileMapLayers and physics boundaries aligned
to the stair guards, rail gaps and sidewalks. Building/retaining wall geometry
lives inside a single native orthographic 3D set for each room. The declared
walk rectangles in the authoring tool are combined once and saved as native
obstructions; no collision layout is generated at runtime.

**References:** [Chongqing's Civil Affairs Bureau (Shibati's link between the
upper and lower city)](https://mzj.cq.gov.cn/sy_218/bmdt/mzyw/t_14164671.html);
[Yuzhong district government (Jiaochangkou's upper terrace and
reconstruction)](https://www.cqyz.gov.cn/bm_229/lswhjqgwh/zwxx_97154/dt/202110/t20211003_9781054.html);
[municipal government (11F Cangbai entrance and 1F Jiabin
entrance)](https://www.cq.gov.cn/zwgk/zfxxgkml/zdlyxxgk/ggwh/ly/zxdt/202408/t20240826_13557362.html);
[Chongqing tourism (Qiansimen bridge across the
Jialing)](https://english.cq.gov.cn/specials/explore/CapitalofBridges/202608/t20260812_15922704.html).
Do not treat the fictional layout, storefronts or signs as a road map.

## Ground scale and everyday life

The [historical office's description of Jiefangbei](https://dfz.cq.gov.cn/zqlswh/fjms_417821/202311/t20231102_12511619.html) places the octagonal, 27.5 m monument where Minquan, Minzu and Zourong roads meet, with four clocks facing the principal approaches. Here the street widening, garden circulation and meeting point are a playable impression, not a survey. The clock's upper tiers use a deliberately compressed elevation so the top fits above a 48 px traveller at a 640×360 viewport. At ground level the plaza shop thresholds use 45 px, the market doorway 64 px and the river lift doors 60–63 px rather than half-height panels. Crossings and stair landings keep foot collision clearances independent of the skyline. The [stone lanes](https://english.cq.gov.cn/latestnews/news/202606/t20260608_15737768.html) connect the upper and lower terraces at Shibati. Food stalls, residents, errands and all shop interiors are fictional.

The art is original. `tools/chongqing/paint_yuzhong_details.py` writes a six-column sheet of 96 px (3×3 tile) regions and the separate clock. `tools/chongqing/yuzhong_frontage.py` contains prop and resident placements. From the project root regenerate with Python and Pillow, then import the textures before running the Godot food-scene authoring tool. Only re-author scenes when deliberately replacing them:

```sh
python3 tools/chongqing/paint_yuzhong_details.py
python3 tools/chongqing/build_liziba_scenes.py
python3 tools/build_chongqing_streets.py
godot --headless --editor --import
godot --headless --script tools/build_chongqing_food_scenes.gd -- --replace
```

The plaza uses the upper district's individual dusk tower sprites, not a baked skyline. The guides, food lesson, optional interactions, ambient market/city/river sounds, pot steam and river glints live in the preview. Voices keep priority over the background during lessons.

**Verify:** `PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --script res://tests/chongqing_street_traversal.gd`.
For viewport evidence, omit `--headless` and set `CQ_SNAP` to a writable
directory. The test mounts actual rooms with the native Journey LocationHost,
original traveler and stock movement and checks both directions, route markers,
click navigation and synthetic touch joystick input, not a physical device.

## River reveal art

`assets/art/cinematics/chongqing/hongyadong_dusk.png` is an original wide
illustration generated with the built-in image generator, then composed to
960×540 for Godot. The terrace and bridge arrangement are interpretive, not a
photographic document. The visual brief keeps the honey-lit timber halls on
the left, the Jialing River and Qiansimen bridge on the right, a blue-violet
silhouette of the modern city behind, and a narrow band of warm reflections in
the foreground. No labels or game controls are painted in.

The production prompt was: "Use case: stylized-concept. Asset: a 16:9
full-screen establishing shot for the Godot Mandarin pixel adventure HSK
Explore, intended 640x360 export. Original painted pixel-art illustration of
real Hongyadong, Chongqing at deep blue dusk as seen from a low adjacent quay
looking back from along the river (no drone). The tall riverside compound of
stacked Bayu timber stilt halls, wooden veranda tiers, grey ceramic curved tile
ridges and dark oxblood timber, many tiny honey-lit window lattices, sparse red
lanterns, supported on dark rock and wood; huge landmark dominates left through
center-left. Cool blue-violet silhouettes of modern Yuzhong towers behind, on
right side a separate red Qiansimen single diamond-shaped tapered bridge pylon
and a few thin diagonal cables supporting a truly connected deck over the
Jialing River. Quiet dusk negative space right; 15% slate river water along
lower edge with broken warm reflections and a stone quay with tiny light
posts. Real design logic, credible outlines and detail. Premium 1990s premium
pixel adventure cinematic, materially subtle, hand-shaped pixel clusters with
fine local textures and restrained saturated glows, not mixed cartoon or glossy
realistic 3D. Fine shadows with strong blue and amber contrast. Wide horizontal,
art remains legible in center 640x360 crop. No text or watermark, no frame, no
copyrighted-movie style, no cherry blossoms. No sky lantern festival, no
overscaled humans."

## Editable tower silhouettes

The five street rooms instance a `parts/*_skyline.tscn` after
the sky/ridge and before the playable 3D depth set. Those parts contain
ordinary `Sprite2D` nodes with individual transparent building textures.
Moving a tower in an editor depth group changes its position without
repainting the rest. The three groups follow about 46%, 68% and 86% of
sideways camera movement, pixel-snapped, with more restrained vertical
motion. Ground, river reflections, landmarks, labels, and player feet
do not inherit this motion. The atmospheric textures contain no buildings.

The skylines are original illustrated profiles and deliberately condensed
views. Jiaochangkou and the upper Shibati slopes lean on local Yuzhong
residential and office forms. Jiefangbei's WFC faceted crown and the
Yingli IFC's slender pointed form motivate their respective sprites
around the upper street and in the background on the Yuzhong side of
Hongyadong. The Jiangbeizui-inspired business and residential blocks on
the far bank go beyond the open eastern Jiabin view, not behind Liziba's
railway building. Liziba's existing native station, train and
terrace/water stage are not a painted skyscraper strip. The stand-alone
train and Hongyadong dusk cinematic assets are unchanged.

Design sources: [Chongqing's Jiefangbei townscape](https://english.cq.gov.cn/specials/explore/PhotoPerfectSpots/202608/t20260810_15912652.html);
[Chongqing city lighting and skyline study](https://cgj.cq.gov.cn/zwxx_173/gsgg/tzgg/202409/P020240911346051300308.pdf);
[CTBUH's World Financial Center profile](https://www.skyscrapercenter.com/building/id/376);
[Yingli development's IFC description](https://www.yingligj.com/frontend/web/misc/ShowyFINALIZEDCIRCULAR4Sep08.pdf#page=127).

To re-author, run `tools/paint_chongqing_skyline.py` for transparent source
sprites and `tools/build_chongqing_skyline.py` for editor placements.
`tests/chongqing_skyline.gd` verifies distinct assets, clipping-free native
scale, reversible depth movement and an unmoved foreground.
`tests/chongqing_preview.gd`, in a temporary save directory with
`PUDONG_TEST=1`, exercises the full released Scene Preview draft journey and
verifies the campaign save is byte-identical.

### Cangbai Road overlook

The 11F photographer stands on a projecting, street-level viewing deck. Leave the
riverside pavement and walk out to the openwork rail; a lower timber gallery
and the water are visible below. The small bronze panel sketches the river
crossing without a floating landmark label. This is a compressed interpretation,
not a reconstruction of a particular railing. The lift still serves the actual
riverfront room; the painted reveal belongs to that lower viewpoint.

The [Chongqing local gazetteer](https://dfz.cq.gov.cn/zqlswh/fjms_417821/202311/t20231102_12510878.html)
describes the projecting galleries, stilt construction and city balcony. The
[municipal visitor notice](https://www.cq.gov.cn/zwgk/zfxxgkml/zdlyxxgk/ggwh/ly/zxdt/202408/t20240826_13557362.html)
distinguishes the 11F Cangbai Road entrance from the 1F Jiabin Road entrance.

To rebuild only the upper deck and its local collision, run
`python3 tools/chongqing/hongya_terrace.py` and
`python3 tools/build_chongqing_streets.py --room hongyadong_upper`. The
photographer, paving, rails and gallery are saved and editable in the scene.
