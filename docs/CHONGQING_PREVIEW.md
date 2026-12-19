# Chongqing: from Liziba to Hongyadong

Open **Scene Preview → Chapter drafts → Chongqing · From Liziba to Hongyadong**, or open `scenes/dev/chongqing_route.tscn` with F6 in Godot. These two launch paths are optional, save-isolated previews. The same playable route is Chapter 9 when reached from Mei’s photograph and the summit call in the Chapter 8 campaign. It uses the saved traveller and voice, but the list, practice and scene progress disappear when you leave. Select **Scene list**, then **Back** to return to the main menu.

Use arrow keys, WASD, the touch stick, or tap/click a reachable path. Press E or select the prompt to use a nearby marked exit. In a dialogue use its buttons or Enter. The train ride and final view can be skipped.

1. **Liziba:** Watch Line 2 pass through the building. Follow either stairs or lift to the concourse and boarding platform.
2. **Jiaochangkou and Shibati:** Meet the courier and optionally carry Auntie Zhou’s order. Use the marked pedestrian crossing and descend the stone lanes. The optional direction check teaches and reviews two phrases, with captions and retry.
3. **Yuzhong food lane and family shop:** Look for the red awning. Xiao He can walk part of the lane with you. Talk to Auntie Zhou with or without the list, practice an order, then help the two tables. Sit down by the stool between the tables to dip and lift a portion of tofu skin. Nothing is timed. You can leave and re-enter without losing draft progress.
4. **Jiefangbei:** Walk or take the moped through the Yuzhong streets from the food lane. Cross by the gardens, ask a local about the four clocks, or meet the family at the lower stalls. The upper-right exit leads back out to the roads; continue east to Cangbai Road.
5. **Hongyadong:** Visit the balcony or take the 11F–1F lift to the river road. Cross at ground level to the evening view. The story payoff responds to the dinner orders, but you can also visit before helping. Retrace the route, including a compressed Line 2 return from Jiaochangkou.

The family errand and shop are fictional. Travel is intentionally compressed. See the [Liziba](CHONGQING_LIZIBA_RAIL.md), [street](CHONGQING_VERTICAL_STREETS.md), and [food](CHONGQING_FOOD_VISIT.md) notes for geographic references and provenance. Districts are native editable scenes. `assets/data/chapter_09_chongqing/dialogue.json` (record `table/chapter_09_chongqing/preview_route`) maps their authored return points and exits. The campaign uses the same native rooms, not a duplicate map. Required orange-bubble conversations must be attempted on the actual route; the Hongyadong view offers a journey back if something was missed on an older save. A full itinerary ends here, with Beijing remaining Lin Tao’s promised destination, not an unlocked scene.

## QA

```sh
godot --headless --editor --import
PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --script tests/chongqing_preview.gd
PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --script tests/scene_preview.gd
```

Set `OUT` to an empty directory and run the full-route script with a graphical Godot display to capture the build. `PHONE_VIEW=1` exercises the scaled landscape phone layout; wider screens keep slim borders instead of stretching the character. `CINEMATIC_REQUIRED=1` asserts that the painted reveal is present. No physical phone or hardware controller was tested. Separate Liziba and food QA covers local rooms and both station connectors; the connected route verifies every handoff, wrong-answer recovery and the seeded story save bytes.

## Overnight in Yuzhong (optional)

On either pass through the square, look for the **bed sign to the right of the clock**, separate from the exit for Hongyadong. Talk to Mei at the bell, take the key, then use the lift. You can still go back out with the key. In room 806, look through the window or turn in beside the green quilt. Return the key at the desk in the morning. The street door lets you walk to Bayi Road or spend the day on your own.

In the morning lane, the striped awning marks the bamboo steamers. A player who learned portion orders at dinner can listen to Xiao He’s order, reveal captions or retry. Otherwise the seller packs breakfast without a quiz. Bring the second bag to Xiao He by the fruit carts. The eastern end of the lane returns to the square at dusk; the way back to the inn also stays open. The walk is a second day in this preview, not an additional numbered chapter. Leaving the preview discards all visit state.

The hotel, view and characters are fictional. [Jiefangbei’s shops, hotels and clock](https://www.ichongqing.info/attraction/jiefangbei-pedestrian-street/) and [Bayi Food Street](https://www.ichongqing.info/2026/11/11/jiefangbei-bayi-delicious-food-street) inform the location and short pedestrian link; it is not a surveyed walking map. The moped stays parked off the square. Paperwork happens off camera: handing over the room card is a story beat, not advice on checking in.

The new rooms, like the [Jingdezhen guest room](JINGDEZHEN_MAPS.md#optional-guest-room), use the original 32 px wayside inn tiles and the shared furniture atlas. Edit the native scenes directly. The offline tools are only for deliberately regenerating original resources: `python3 tools/paint_inn_fixtures.py` redraws the tiles and props, then `python3 tools/build_inn_rooms.py --replace` rewrites only the three new Chongqing scenes and the potter’s room. Omitting `--replace` protects existing authored layouts.

Run `PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --script tests/chongqing_stay.gd` and repeat with `PHONE_VIEW=1`. These runs check returning to the square, reversing through reception, the key gate, night and morning, two breakfast paths, and the handoff to Hongyadong. Use a graphical display and set `OUT` to an existing empty directory for screenshots.

## Yuzhong transport and wayfinding

The shop's east entrance leads out to `cq_yuzhong_roads`, a continuous
2,240 × 992 playable neighborhood, rather than skipping straight to the
clock square. The north avenue reaches the square and Clock Inn; the east
slope carries on towards Hongyadong. A lower market road and a middle
connection offer another route. Both pavements and the marked crossings
are navigable on foot. The route imagines the real relationship between
[Shibati and the central shopping district](https://english.cq.gov.cn/specials/Eat/NightMarkets/202608/t20260813_15929823.html),
[the clock at Jiefangbei](https://english.cq.gov.cn/specials/explore/PhotoPerfectSpots/202608/t20260810_15912652.html)
and [Cangbai Road at Hongyadong](https://english.cq.gov.cn/specials/explore/PhotoPerfectSpots/202608/t20260810_15912600.html).
The playable road geometry and parking bays are fictional, not directions
for riding in Chongqing.

Find the moped by the Shibati mechanic. Stand next to it, then use **Get
on the moped** (E, Enter, or tap the action). Steer on the actual marked
roads, guided by the amber arrow orbiting the rider. Use **Park and get
off** at one of four P bays. The moped does not move while you walk,
sleep, take a lift or ride a train. Return to the bay you left it at,
or take the pavement route instead. The district parking bay is recorded separately from the original campaign electric-moped flag. The preview uses the player’s custom sprite without changing the save; campaign visits remember the parked bay.

Moving the `Rideable` and `Walkable` regions in the authored scene
affects both movement and the compass. Parking markers have pairs under
`Parking` (road centre) and `ParkingAccess` (kerb arrival). To
re-author the district deliberately, run
`python3 tools/chongqing/build_yuzhong_link.py` from the repository root
(Pillow required). This writes native 32 px tile layers, 2D facades,
named connectors and editor-visible hit regions. It does not modify the
other rooms. The round-trip tests cover both input types, curb-only
parking, preserved customization, different route choices, compass bends,
and the photo/dinner return; the stay test uses the same district while
walking, without teleporting the parked moped.

### Reading the streets at avatar scale

Follow the green-grey two-way track alongside the main road. At three
junctions (repair street, Linjiangmen and the market), raised dividers
end **before** the car lanes. Pale dotted edges carry the cycle route
across flush asphalt; triangles face approaching drivers. Broad transverse
stripes are pedestrian crossings, with tactile thresholds at each end.
The separated parking aprons have stall lines, so they don't look like
an extra travel lane. A narrow dashed amber line marks the two-way market
road, distinguishing it from the double line on the upper boulevard.
The Jiefangbei square and Shibati steps remain pedestrian spaces.
Jiabin's crossing is one continuous zebra through both railing openings.
These routes interpret the changes in elevation described in the
[municipal Hongyadong guide](https://www.cq.gov.cn/zwgk/zfxxgkml/zdlyxxgk/ggwh/ly/zxdt/202408/t20240826_13557362.html);
the street network, crossings and cycle facilities are original level
design, not a survey of present-day traffic provision.

Run `tests/chongqing_urban.gd` against an isolated save to check both
Line 2 connections, walking and riding, four bays **and** the tiles at
the three cycle crossings (a concrete separator must never span a car
lane). On a graphical Godot build use `OUT` for real captures and
`PHONE_VIEW=1` for the phone-sized layout. Also run the connected
round trip in `tests/chongqing_preview.gd`: geometry tests alone
won't catch a zebra drawn on the wrong half of a road.

## The Jialing river walk (optional)

At the far end of Hongyadong’s lower pavement the fixed turquoise **朝天门 →** sign stands above a short run of steps. The old route crossed at the zebra and ended with the painted view; both still work. Go down to the waterfront instead and follow the public walk past the old porters’ relief and flood staff. Continue beyond Qiansimen to a river-facing pocket terrace and a third stair by an old freight bay. Either level takes you on toward the market; the exit is at the far end of the lower landing. You approach Auntie Jin’s textile shop from below, not through an unrelated metro doorway. The artist’s two-river sketch can travel back to the real shop; a saved campaign remembers it and a standalone preview does not. The return sign reads **← 洪崖洞**. No train ride, required orange bubble, grade, or ending is awarded for taking this detour.

**Reference and compression.** [Yuzhong’s planning response](https://www.cqyz.gov.cn/zwgk_229/jytabl/rddbjy/202310/t20231009_12409928.html) identifies the Jiabin riverside footway from Hongyadong to Chaotianmen. [Chongqing’s opening report](https://admin.cq.gov.cn/ywdt/zwhd/bmdt/202512/t20251208_15218393.html) describes the approximately 2.4 km full promenade linking Hongyadong, Chaotianmen and Huguang Guild Hall, not three doors on one street. We compress only the Jialing-side reach into a legible, optional walk across a change of level. It is not a navigation guide or a model of a surveyed staircase. The [city’s bridge reference](https://english.cq.gov.cn/specials/explore/CapitalofBridges/202608/t20260812_15922704.html) guided Qiansimen’s shuttle-shaped pylon, single fan and dark steel-truss lower deck. It is not Chaotianmen’s downstream steel arch. The relief, family and scarf are fictional.

The 1,600 × 448 native walk uses the existing 32px waterfront tiles, a separate original painted transparent bridge and painted embankment sprites, individually placed dusk towers, two linked pedestrian levels, three physical stair flights, four residents and one optional conversation. All can be moved in the local Godot scene. The explicit offline assembler packs the hand-specified tile and node layout; it does not draw the artwork or run at runtime. Rerun deliberately only via `python3 tools/chongqing/assemble_riverwalk.py --replace`. `tests/chongqing_riverwalk.gd` opens the connected campaign with isolated data, walks the three flights and the new lookout, tries to walk into the river, reloads on the extension, helps Jin, reloads mid-errand, doubles back, and checks that no required lesson or ending was silently earned. With a graphical display, use `OUT=<new capture directory>` and repeat with `PHONE_VIEW=1`.

The extra public reach is a compressed interpretation, not a surveyed stair: [the Chongqing city report](https://www.cq.gov.cn/zt/yyztls/lsjcx/202512/t20251205_15213290.html) documents a continuous public footway with greenery and viewing platforms. Extend the **ground**, its walkable bounds and both physical returns together, not just the skyline. At Chaotianmen the front guard belongs on dry stone, set back from the tide tiles; at the Jiabin steps the foreground guard is inboard of the coping. The day scene-picker entrance and dusk campaign entrance share that same corrected quay.
