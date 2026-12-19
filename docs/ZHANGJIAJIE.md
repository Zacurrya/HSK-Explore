# Chapter 8: Mei’s photograph

**Campaign:** after the Yellow Crane Tower review, choose **Ride to Zhangjiajie**, walk downstairs through all tower galleries, take the return taxi from the approach to the riverside bay, collect the moped, ride to the bridge, and then ride the Hunan countryside road. Park at the Forest Park approach and enter on foot. Orange-bubble residents, Mei’s ridge photograph and the Tianmen summit call lead to the road to Chongqing. **Isolated preview:** select **Scene preview → 8 · Zhangjiajie → Zhangjiajie · Mei’s photograph**, open
`scenes/dev/zhangjiajie_trail.tscn` and press F6 in Godot, or from the project root:

```sh
godot res://scenes/dev/zhangjiajie_trail.tscn
```

Walk with the arrows, WASD, stick or tap. Tap a person, fixture or trail entrance to walk over and interact, or press E / Enter nearby. Skip the lift, photograph or mountain reveal with Skip, E, Enter or Escape. Leave preview (Escape during exploration) returns to the scene list when launched from the picker, or the title when launched directly. The current avatar and voice are used, but in preview the story, learned vocabulary, travel unlocks and photo progress are not written back. In the campaign, **Save and leave** checkpoints the native area; **Continue** resumes it.

Mei is a fellow hiker trying to retake Dad’s old photograph. At the **South Gate**, walk along the trail: Mei leaves the route map and walks up to the traveller to show the print and ask about the crooked pine. The first language exchange follows automatically after the invitation; no Talk input is needed. Passing a second time does not replay the greeting. A saved, unfinished language exchange can resume without replaying it. At **Golden Whip Stream**, take either the lower stepping stones or the upper wooden bridge. A physical waypost marks the two crossings; both lead to the **Shuirao Simen** shuttle stop. Board for **Bailong**, walk up to the centre car and watch the valley floor drop away. At **Yuanjiajie**, compare the first lookout with the print, follow the lower timber walk, climb back to Mei and take the photo. You can retrace the entire route. The optional right/left prompts reuse 右 and 左 from Suzhou with recorded speech, tones above the Hanzi and on-demand hints; they never award a successful recall.

## A second morning at Tianmen

After the photograph, use the departure below the Town shuttle board, a short walk left of the photo spot. The board does not mark the Bailong return lift at the far end of the ridge. The party spends the night back in town before visiting **Tianmen Mountain**, not the next peak along the ridge. For a short preview use the Tiānmén sign below the South Gate spawn instead. Each return takes you back to the entry you used.

The painted pan begins at Visitor Square. Replay it with the Look up action at the foot of the stairs. Walk up the centre with one continuous hold, use successive taps, or stop on the five named terraces. The step count comes from each row’s authored `risers` tile metadata, not time or distance walked: you can wander on a landing, descend or turn around without gaining extra steps. The straight ascent takes about 40 seconds. The third terrace’s wish changes the call with Mei’s father at the cave. The optional 水 cue is available only if the word is in the current book; a fresh save gets an ordinary conversation. Neither the optional cue nor the signs award vocabulary progress. Walk all the way back down or take the left-hand shortcut to the square.

## Geography and art

- The [park’s South Gate route, option 3](https://www.discoverzhangjiajie.org/en/guidebook/routes/index.html) informs the order, including the transfer after the stream. This is a compressed game route. It omits the Huangshizhai detour and museum; the shuttle and upper transfer stand in for longer journeys. The fork, individual stairs, overlooks and photo story are inventions, not hiking directions.
- [Hunan’s description of Golden Whip Stream](https://enghunan.gov.cn/hneng/Tourism/TourHunan/Zhangjiajie_1/TouristAttractions_12/202004/t20200417_11958147.html), [Yuanjiajie](https://www.discoverzhangjiajie.org/en/attractions/yuanjiajie/index.html) and [UNESCO’s Wulingyuan listing](https://whc.unesco.org/en/list/640/) inform the wooded valley, sandstone columns and elevated views.
- [Hunan Tourism’s Tianmen profile](https://whhlyt.hunan.gov.cn/whhlyt/english/Tourism/5AScenicAreas/202206/t20220608_25435436.html) informs the karst arch and town-side visit. [Hunan Province](https://enghunan.gov.cn/hneng/News/Localnews/202610/t20261029_34090717.html) describes the stairway between Visitor Square and Tianmen Cave. [Hunan Sports](https://tyj.hunan.gov.cn/tyj/tslm/qmjs/202509/t20250902_33793493.html) describes five gentler stretches and four steep ones; [Hunan Forestry](https://lyj.hunan.gov.cn/tslm_71206/slly/slgy/201512/t20151227_2587623.html) records the five wishing terraces. The 999 treads and nine grades are represented; the intervals, sides of the terraces, travel time and quick return are gameplay choices, not a survey. The gameplay cliff paintings and the two views of Tianmen are original game art, not repurposed photographs.
- Native 32 px paving, cliff, waterline, stairs, ford and railing tiles support the route. The walking views use original layered pixel scenery, not the cinematic background. The three-bay lift is an editable orthographic 3D scene under `parts/`. Only its centre car travels. The project’s painted overlook appears as a skippable reveal when you take the picture.
- `Environment/Footpath` is the walking surface. NPC feet block paths, not entire bodies. Named markers, actors and exits in each scene drive navigation; the shuttle and the top of the lift are transitions, not additional invisible walkable terrain.

### Valley trail art and the footbridge lookout
The walking routes use cropped cells from original, specifically painted material studies: damp flagstones, natural sandstone cuts, worn stone treads, loose trail soil, sheltered creek water, and a darker forest floor. Each flagged cliff cell remains off the walking layer. The fork’s stone steps, upper timber crossing and lower uneven ford are three intentionally different materials. A motionless step on the fork’s rock wall must never resemble a valid route.

At the middle of the upper footbridge, choose **Look upstream** to see the valley at hiker height. A normal tap crosses the bridge without opening it. The lookout is repeatable, skippable and awards no language credit, quest flag or extra requirement. The lower crossing stays quieter and closer to the visible streambed. The off-path creek bluff is scenery, including the lower terrace front and the far bank. At Four Gates the shuttle uses a road pull-off, not the passenger paving; the bench sits clear of the door and the waiting traveller. [Hunan’s Golden Whip Stream profile](https://enghunan.gov.cn/hneng/Tourism/TourHunan/Zhangjiajie_1/TouristAttractions_12/202004/t20200417_11958147.html) and [the Wulingyuan reserve](https://whc.unesco.org/en/list/640/) informed the wooded ravine, clear water and steep sandstone silhouettes. This is an original composite view, not a claim to reproduce an identifiable bridge or a survey of individual stones. Don’t use Tianmen’s arch in this valley.

## Editing and testing

Edit the six native scenes in `scenes/chapter_08_zhangjiajie/`. The optional recipes overwrite **only** this chapter’s generated files. Commit or back up manual edits before invoking them; neither runs at launch.

```sh
python tools/paint_wulingyuan.py --write       # Original architecture, fixtures and terrain masks
python tools/finish_wulingyuan_paint.py       # Apply painted material cells and separate river stones/roots
python tools/paint_tianmen.py --write          # second atlas, banks, cliffs and fittings
python tools/build_wulingyuan.py --ladder-only # sixth location only
python tools/build_wulingyuan.py --replace-scenes  # all six locations and lift
godot --headless --editor --import
PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --script tests/zhangjiajie_trail.gd
PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --script tests/native_locations.gd
```

Before merging layout edits, inspect the shelter sign, both stream crossings, bus wheels, car floor, ridge rail and player silhouette at both 640×360 and wide-phone aspect. Check that the close, hint, skip and photo controls remain reachable.


For real render checks, point `TIANMEN_SHOTS` at an existing empty directory and run the trail test without `--headless` at 640×360. Use a separate directory and `TIANMEN_WIDE=1` at 844×390 for a wide-layout and virtual-stick simulation. Inspect the ford and bridge approaches, intro pan, square, rail clearance, all five terrace signs, 999-step threshold and family call. The simulation does not certify hardware touch input or performance.

## Two bikes onward

After the family call and the photograph farewell, Mei says why he’s going to Chongqing and offers to ride along. Staying on the mountain does not start the trip. If the player accepts, the existing short descent leads to the lower-square shuttle. The next playable location is the same Forest Park south-gate bay where the player parked at the beginning of the chapter. They collect their own moped; Mei takes his own ochre bike and follows. The skippable travel passage leads to the existing Liziba road, where both park before the player walks to the viewing plaza. The save distinguishes the bay, mounted departure, film, arrival and completed hand-off. Old saves that had already reached Chongqing are not sent back through the scene.

The film shows a stylized stretch of the Wuling mountains, not a literal itinerary or road-use guide. The [Ministry of Culture and Tourism’s G319 description](https://www.mct.gov.cn/wlbphone/wlbydd/ggfw/cxts/202612/t20261204_967850.html) records the Hunan-to-Chongqing connection through Xiushan, Youyang, Qianjiang, Pengshui and Wulong. The [Qianjiang transport account](https://www.qianjiang.gov.cn/zwxx_210/qjdt/202603/t20260302_15479430.html) informed the ordinary-road guardrails and narrow shoulder instead of a motorway. The film uses existing regional pixel art and the campaign’s actual riders; it does not reproduce a road photograph.

Mei follows the traveller after his introduction instead of giving directions as a guide. The same visible character serves his plot conversations at the stream and ridge; in other rooms there is one non-interactive companion. He follows the walked trail across the banks and shares the Bailong lift. His father’s original summit call is unchanged.
