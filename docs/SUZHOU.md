# Suzhou chapter layout

The player arrives at Suzhou Station, reads the exit signs and meets Lin Tao at a stone bridge on Pingjiang Road. The old town is a compact interpretation inspired by real places.

| Area | Route and objective |
| --- | --- |
| Suzhou Station | Store or retrieve the suitcase using locker A12 or the luggage app inside the station. Take the right exit. |
| South Square | Use Taxi on the phone to call a cab and see the entrance cinematic, or take the walking route on the right. The station door is on the left. |
| Southern approach | Follow the east bank north to meet Tao. Two bridges link Xuanqiao and Dingxiang alleys to the west bank. Return to the station from the southeast doorway icon. |
| Pingjiang Road | Meet Tao. On the north bank go west for Shuangta noodles or east for the garden moon gate. Three stone bridges cross to the fruit stalls and canal painter on the south bank. |
| Shuangta Market | Find the noodle counter and order a bowl. Leave through the alley to approach the garden from the market side, or return to the bridge. |
| Garden entrance | Read the opening and closing signs and ask about entry. Take the passage to the pond or return to the market or bridge. |
| Garden pond | Find a view of the pavilion and describe what you see. Follow the path back to the entrance. |

The market and garden can be visited in either order. Each location has returning paths. A market host in a traditional jacket and a garden visitor in hanfu give the two routes distinct characters. Place food vocabulary at the market and garden vocabulary where the player can see the feature. At exits the phone can offer a spaced reminder for a missed answer without blocking travel. Keep new vocabulary to three words per interaction, including components.

The canal route takes its cue from the pedestrian lanes and waterside passages of Pingjiang Road. The garden uses a wall opening and lotus water court inspired by Suzhou’s classical gardens. [Pingjiang Road](https://www.travelchinaguide.com/attraction/jiangsu/suzhou/pingjiang-road.htm) · [Classical Gardens of Suzhou](https://whc.unesco.org/en/list/813/)

The Shanghai shop uses the familiar counter, packaged food fixtures and chilled drinks wall of a 7-Eleven. Its compact plan leaves a clear route around the centre shelf. [7-Eleven food range](https://www.7-eleven.com/food)

## Arrival and luggage

The saved `day_suzhou_station.tscn` is the editable two-floor station. Arrive on the lower train platform, walk up either escalator lane to the upper concourse, and leave through the matching glass doors. Native Walkable rectangles constrain the platform, escalators and concourse. The waiting room and information office are optional doorway transitions; their review prompts only use known words. The floors use TileMapLayers on the 32 px grid. South Square (`suzhou_south_square.tscn`) uses the matching entrance artwork and cropped outdoor bench. The station and South Square are separate transition locations. The station reuses 苏州, 站 and 出口 from Shanghai; the locker remains optional number recall, with no new required vocabulary. Return from South Square spawns beside the exit rather than at the original train arrival position.

Edit the native station and its subscenes in Godot. The historical station fixture is still read by regression tests; it must not overwrite the playable station.

The PIN uses four Chinese digits selected from the player's records. Read the characters on the phone, then type the digit sequence in Hanzi or pinyin from the Arabic numerals. Use Show my PIN for a reminder or use the saved code. This is ungraded practice. The code and luggage state persist in `visited_suzhou` until collection. The taxi and locker are fictional game services with no charge or external connection.

The old town is a compressed walking map inspired by the canal, intersecting lanes and bridges described in the [Pingjiang Road guide](https://www.travelchinaguide.com/attraction/jiangsu/suzhou/pingjiang-road.htm). Street positions and the station connection are fictionalized. In the district, open Old town map on the phone to see your position and the five crossings. The southern approach runs north to the existing market and garden district.

## Exploring the two banks

Walk or tap to route around obstacles. Approach the locals with blue bubbles and interact to practice familiar words. A local with no matching words in the save offers conversation only. The central crossing leads to the boat after both visits. The other shops are street façades. The noodle shop has a playable interior with a canal exit at the bottom and a garden alley on the right.

Edit the street and dining room layouts, local greetings and optional recall in `assets/data/chapter_03_suzhou/dialogue.json` (record `table/chapter_03_suzhou/suzhou_walks`). Keep exit positions in `jiangnan.json` aligned with the doors. The atlas regions are drawn in `scripts/chapter_03_suzhou/district_art.gd`. Footprints and tap routes live in `scripts/chapter_03_suzhou/district_navigation.gd`.

## Daylight meeting on Pingjiang Road

This is the traveller's first **real** meeting with Tao after the Shanghai dream. It takes place in daylight on the Pingjiang quay, not on the sunset bridge at Panmen. The raised stone arch is drawn after Hu Xiangshi Bridge: the [Suzhou local-history office](https://dfzb.suzhou.gov.cn/dfzb/szdq/201811/93f014f81a794a7292a8b29a427149d0.shtml) records a 13.2 m bridge with a 6 m span and stepped approaches. The opposite bank and camera angle are compressed for gameplay, not an exact site survey.

Edit the approach in `scenes/chapter_03_suzhou/day_canal.tscn`. The houses, arch, boat, willow and stone paving are separate editable layers. Move `NPCs/LinTao` to move Tao, his orange prompt, collision and conversation target together. The moving boat lesson has a separate continuous daylight far bank; the Shanghai dream and Wumen reveal retain their original dusk art. To intentionally regenerate the original pixel art, run `godot --headless --script tools/paint_pingjiang_meeting.gd -- --bake`. Run `tests/pingjiang_meeting.gd` in a fresh test save for arrival, click/touch, save restoration, expressions and transition into the two-bank map.

## Pingjiang 2.5D scenery

Open `scenes/chapter_03_suzhou/day_pingjiang.tscn` in Godot and expand **Environment → DistrictView → World → District**. Select **District** (a Node3D) for the 3D editor. Its five crossings (`Bridge` through `Bridge_3`, `Crossing` and `Crossing_2`) and twelve southern storefronts (`House` and `SideShop` groups) are individually placed **GLB scene instances** from `assets/art/props/pingjiang_3d/`. Edit their transforms directly. There are no per-building or per-bridge TextureRects, cached viewport textures or private model cameras.

**World → Camera** uses a 15 m vertical orthographic frame in one transparent 640×360 playfield. The authored camera points down 48°, with map (0, 0) at top left. Each metre along X covers 24 px; each metre along Z covers 24 × sin(48°) px vertically. The camera translates parallel to the map by the same scroll as the tiles. Its angle, the footprint of each arch and the apparent width of each shop stay constant. The hulls still bob and turn. The shared `pingjiang_ink.gdshader` uses one native texel of cool stone or plum ink on silhouettes, leaving the interior paint visible. Keep footprints aligned with `suzhou_walks.json`; plaques, north-bank shops, water, walking, collision, NPCs and lessons stay 2D. See [the model guide](models.md#fitting-live-meshes-to-pixel-maps).

This is a compressed fictional district. [Pingjiang's lanes](https://english.suzhou.gov.cn/szsenglish/News/202409/802206fc131e4531b2592b1e15b9ba78.shtml) and [the account of Shouxing's Wukang stone arch](https://english.suzhou.gov.cn/szsenglish/szoldtown/202411/053d9780504b40b49ef016963baab237.shtml) inform the old-town setting. [Panmen and Wumen](https://english.suzhou.gov.cn/szsenglish/szcmyz/202512/6a849c0db7df40848cdd91234e5ed0b4.shtml) are separate references for stepped granite and masonry, not landmarks relocated to Pingjiang. Light stone coping contrasts with damp courses and darker joints beneath; limewash, charcoal tile, wood and lanterns remain distinct.

Use a fresh output directory for `blender -b --factory-startup -P tools/generate_pingjiang_models.py -- /tmp/pingjiang`. Compare before replacing GLBs and keep their import settings: each model embeds a nearest-sampled 32×32 paint palette so Compatibility displays the same colours as Blender. Rebuild the local paving and quay atlas with `python3 tools/draw_pingjiang_stone.py`. After a Godot import, run `godot --headless --script tests/pingjiang_models.gd`. This checks projected extents, all five crossings in both directions, tap paths, culling and room re-entry. Across both scroll axes, including the clamped edges, the foot and two raised endpoints of each visible model must stay within 0.005 native px of their map coordinates, with a 2 m span holding at 48 px.

## Cumulative restaurant encounter

The existing Shuangta Market sequence extends the current Shanghai journey. Breakfast introduces 吃 and 碗 alongside 面条; customers model 我要面条, 我想吃面条, 想吃面条 and 要面条. Tao orders 我想点三碗苏式面. Only 想, 苏式面 and 点 are new core targets at the counter on the intended route. Missing earlier targets get a refresher through the shared word queue. 苏式面 means Suzhou-style noodles (if vegetarian noodles were intended, use 素食面 instead). The garden can be visited first. If 想 is not yet learned, skip the optional transfer there; the restaurant remains its introduction. When the market is visited first, the garden reuses 想 with 看.

## Canal ride and stone bridge

Finish the order and the pond conversation, then return to Pingjiang Road. The garden entrance conversation is optional. Visit the noodle seller again for tea. The boat has four bends, three sightings and three counts. Type Hanzi or pinyin and press Enter. For steering, a direction alone or with 往 or 向 works. For counting, give the whole phrase, such as 两条鱼 or liang tiao yu. A missed response stops the boat. Retry or choose “With help” to continue. Only the first independent attempt updates mastery.

The eight bridge topics draw from learned words, preferring recent misses and due items. A topic without a known example drops out. The written pronoun prompt uses visible characters. The reveal and the farewell are ungraded. The optional tea stop reuses 想 away from the original order. After the escape, Tao’s message names the Forbidden City in Beijing. The player follows the Panmen quay and repair-yard route before travelling by moped.

The existing save section `visited_suzhou` tracks the market, pond, tea, boat and completion. Quitting during the ride returns to the dock. Quitting after landing lets the traveller start the bridge conversation again. After the escape, the bridge offers replay and free exploration. The phone opens the journey passport and schematic route map. The nationwide challenge is a story goal. No future city is required to resume exploring.

## Files and artwork

- Edit the walking encounters in `assets/data/shared/dialogue.json` (record `table/chapter_routes`), the boat and finale in `assets/data/chapter_03_suzhou/dialogue.json` (record `table/chapter_03_suzhou/suzhou`), and first-encounter visual notes in `assets/data/shared/dialogue.json` (record `table/language`).
- `scripts/chapter_03_suzhou/` contains the progression, world rendering, question selection and learning cards. The historical Shanghai and Pudong journey remains the entry point.
- The source checkout at 08803a2 lacked the listed bridge pack, concept, alignment preview and cinematic files. The fallback uses the existing Jiangnan canal panorama, animated water strips and Waterfront railing. The bridge controller also accepts the named 640×360 background and foreground plus the 2560×360 river sheet under `assets/art/cinematics/suzhou/bridge/`. Verify alignment with the original composite when available.
- The two new cinematic stills are an alternate salute and its matching farewell. The controller prefers `lin_tao_salute_640.png` if supplied. Compare designs and regenerate the farewell against that original if needed.
- Rebuild speech with `python tools/generate_suzhou_speech.py`. Run with `--list` to check the manifest without loading the model. In Godot, include the JSON and optional WAV files in exports. Character dialogue uses speaker assignments, while flashcards use the saved pronunciation preference. The canal, oar, restaurant and rotor effects are original synthesized audio.

## Regression test

Run from the project root after importing assets. Each command uses its own save directory.

```sh
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/breakfast_to_noodle_shop.gd
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/suzhou_walks.gd
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/suzhou.gd
PUDONG_TEST=1 GARDEN_FIRST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/suzhou.gd
```

The breakfast-to-noodle-shop test plays both encounters on one fresh save, skipping the travel between them. It checks that Shanghai introduces and practises 吃, 碗 and 面条, and that Shuangta Market asks the player to recall all three without opening new vocabulary cards for them.

For before/after captures use the same walk test on a rendered display, separately for each revision. In a Linux shell:

```sh
out=$(mktemp -d)
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) SNAP="$out/d_" godot --resolution 640x360 --script tests/suzhou_walks.gd
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) SNAP="$out/p_" PHONE_VIEW=1 godot --resolution 640x360 --script tests/suzhou_walks.gd
```

Compare `arch_west`, `arch_centre` and `arch_east` (walk targets x=544, 736, 906 at y=768) in order. The bridge should meet the same stones at both approaches, and its rails should not fan out. Compare roof edges, plaque centring, tree layering and the canal edge at `alley` and `shop_north`. The second run uses an 844×390 stretched window, not a physical phone.

The twelve shop entrances are square to the authored paths. Ten painted 2D willows stay at the canal-bank anchors outside the model pass. The original four-frame koi sheet is regenerated by `tools/draw_pingjiang_koi.py` and feeds both ambient koi and the existing counting challenge, without changing fish counts or lessons. See [Suzhou’s Pingjiang neighbourhood profile](https://english.suzhou.gov.cn/szsenglish/sz4ajjq/201911/39c24a78b929414cb00a80f1ec75865f.shtml) for the waterside and planting context.

### Painted sampans

The canal's open wooden sampan has a hollow hull, gunwales, floorboards and separate benches. Its UV atlas retains the original game's hand-painted side-plank pixels and adds matching inside grain. The [Pingjiang boat photograph published by Suzhou's local news outlet](https://news.2500sz.com/doc/2023/07/07/1013245.shtml) anchors the long, narrow outline and open working deck. This is a stylised open boat rather than a surveyed vessel.

In `day_pingjiang.tscn`, the two **World → SampanFleet** instances share the live district camera with the bridges and houses. Their authored positions and short excursions keep them in the clear reaches between low bridges. The two active boats in the lesson are instances in `scenes/chapter_03_suzhou/parts/canal_hull_stage.tscn`. Just their hulls use 3D; the original actor, oar, obstacle, fish and question positions remain unchanged. No boat changes the walkable shore or the answer logic.

To rebuild, run `python3 tools/draw_sampan_paint.py /tmp/sampan-paint.png`, then `blender -b --factory-startup -P tools/build_sampan.py -- /tmp/sampan.glb /tmp/sampan-paint.png`. Use a fresh export path and preserve the GLB's embedded-texture import setting. `tests/painted_sampan.gd` checks the shared hierarchy, embedded paint/UVs, vessel clearance and game-projection anchors. `tests/suzhou.gd` checks the whole listening/steering and fish-counting sequence.

### Pingjiang bank details

The near canal uses the existing ashlar palette and matching wet returns at
each bridge approach, with a short shadow under the landward canal cap. The
ten painted willow sprites keep their original bank feet and rear/front draw
positions; the buildings and navigation are untouched. The [Suzhou gazetteer
describes the surviving mix of beam bridges and arched crossings](https://dfzb.suzhou.gov.cn/dfzb/fzxh/200912/172b306a013345eda47bec40af6fd85b.shtml)
and [the mottled landings, stone rails and houses against the
canal](https://dfzb.suzhou.gov.cn/dfzb/fzxh/202109/c4b0ffee88744ab3a80a643f25fca382.shtml).
These are the visual references rather than a literal reconstruction of one bridge.

### Playable sampan reach

The optional lesson now rows through a continuous **fictionalised Pingjiang
reach**, not a map of a named block. The original painted skyline becomes
the distant layer; the near houses and willows use the existing Pingjiang
painted sheets. The quay, landings and uninterrupted water are native TileMapLayers; the
lesson has its own subdued jade ripple atlas and editable shore-light sprite.
Its shallows mirror the actual painted shopfronts and willows under the wet
stone course, while granite steps identify the side landing rather than a flat
square hole in the bank. The nearer masonry runs beneath both bridge feet.
The [Pingjiang riverside steps photograph](https://commons.wikimedia.org/wiki/File:The_stone_steps_and_houses_along_the_riverside_of_Pingjiang_Road_(6650476957).jpg)
and [Suzhou neighbourhood profile](https://english.suzhou.gov.cn/szsenglish/sz4ajjq/201911/39c24a78b929414cb00a80f1ec75865f.shtml)
guide the stone, reflections and linked street-and-canal character; the reach
is not a surveyed location. The 512×256 ripple atlas is 16×8 contiguous 32 px
swatches with wrap at both ends; do not shuffle individual swatches. Adjust the saved native layout and lighting in the editor when moving the quay.
Two crossings represent the arched and granite-beam bridge forms described in
the gazetteer above.

The player and companions are sprites attached at the authored sampan's actual
bench positions. The existing hull, riders, oar, and bridge models render in one
depth pass so the hull's rim and the bridge obscure the right parts. Passengers
duck in the middle of each passage. The boatman's arrow is a visual steering
clue only, and travel progresses only after the accepted answers. All four
turns, vocabulary, fish and counters, route states and save flags remain
unchanged. The reach is saved in `parts/pingjiang_lesson_reach.tscn`; run
`python3 tools/build_pingjiang_lesson_reach.py` only when deliberately
regenerating its authored layout.

For the actual ride regression and optional graphical captures:
```sh
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/canal_lesson_reach.gd
```
On a graphical display, set `SNAP` to an output-path prefix and optionally
set `PHONE_VIEW=1` for the 844×390 viewport with mobile stretch settings.
