# Chaotianmen · Two colours of silk

**Scene Preview → Chapter drafts → Chongqing · Chaotianmen river walk**, or F6 on
`scenes/dev/chaotianmen_walk.tscn`. This entrance is a separate daytime, save-isolated study. The same editable quay can also be reached at dusk through the [playable Liangjianghui promenade](CHONGQING_PREVIEW.md#the-jialing-river-walk-optional) during Chapter 9. The independent preview borrows the selected traveller, voice and vocabulary, with a memory-only
WordBook. **Scene list** returns to the same entry; F6 returns to the menu.

## On foot

* Leave the Line 1 doorway and walk along the tactile strip to the orange
  awning. Auntie Jin is making her sister a scarf the colour of the river.
  Which river? Accept her errand, or explore without it.
* Take either stone staircase down past the old freight bays. Mr Qin remembers
  the porters. Pass the river mural, then take either far flight up to the
  easel. The two upper walks don't secretly connect through the trees.
* Xiao Rui gives you a sketch of the two currents. If both tea and water
  were introduced in the saved book, you can recognise the label for water.
  Both options end with the actual word, pinyin, meaning and playback. With
  no prior introduction, see that card directly. The optional sketch never gives a language grade, unlock or word introduction. A through-route visitor can save the scarf errand and come back; a standalone visitor never writes the campaign save.
* Go back by a different staircase. Talk to Jin to see the striped sample
  replace the bolts of cloth in her display. The station entrance remains
  scenery, not a link to another train ride.
* After completing the scarf in the campaign, return to Xiao Rui to try one
  optional sentence using the ongoing-action pattern from the hotpot shop.
  The offer appears only if that pattern has been attempted and every tile is
  already learned. It uses the usual sentence builder and feedback, without
  a score, mastery credit or effect on the errand or travel.

Use arrow keys/WASD, the stick or click/tap. Tap a speaker or use the
nearby action (E). The regular Chongqing compass points along walkable
ground, not directly through the wall. There are no added exit icons.

## Geographic anchors

This is a compressed drawing of a walk around a bend of the peninsula.
The grade and changes of use are intentional, not a street survey,
a promised sightline or directions to an operating boat.

* [The city's Line 1 terminus description](https://www.cq.gov.cn/zwgk/zfxxgkzl/fdzdgknr/zdxm/dtxx/202101/t20210104_8808495.html)
  anchors the start by Xinhua Road. The
  [Yuzhong market list](https://www.cqyz.gov.cn/zwgk_229/zcwj/xzgfxwj/202110/t20211021_9875136.html)
  and [district commerce bureau](https://www.cqyz.gov.cn/bm_229/qsww/zwgk_97157/jytabl_110012/zxwytabl/202407/t20240712_13369714.html)
  inform the garment displays and tied bales. The individual businesses,
  conversations and shop fronts are fictional.
* [Chongqing waterfront improvements](https://zfcxjw.cq.gov.cn/zwxx_166/zwyw/202512/t20251209_15221671.html)
  and [local history of the wharves](https://dfz.cq.gov.cn/zqlswh/rwby_417819/202608/t20260803_15886810.html)
  inform the steps, relief, flood gauges and lower quay.
* The Jialing on the left and Yangtze on the right have contrasting colours
  in [this city photograph](https://www.cq.gov.cn/ywdt/tpxw/202508/t20250829_14948965.html).
  That division is seasonal. The separate distant
  [Chaotianmen steel arch](https://fzggw.cq.gov.cn/zwxx/bmdt/202002/t20200212_5171317.html)
  is a compressed downriver landmark. A moving cargo lighter is scenery only.

## Artist notes

Edit `scenes/chapter_09_chongqing/cq_chaotianmen.tscn` directly. It contains
the saved 2,048 × 672 environment, six 32 px tile layers, separately movable
skyline buildings and fittings, NPCs, conversation anchors, walkable regions,
blockers and patrol end points. The 48 atlas cells have no spacing or margins.
The balcony, water and skyline are not baked into the floor. The shop signs
are part of the facade art, not repeated English labels.

* The shared traveller frame is 64 × 96 at 0.6 scale. The test traveller
  measures about **52 visible pixels** high. A 32 px cell is about 0.62
  traveller heights. Ground level is 141 px high, the visible upper window
  bay 61 × 71, shop opening 48 × 78 (44 × 74 inside the frame), station
  opening 89 × 86. Each 224 px frontage is more than four travellers high,
  including the upper crop. Treads repeat at 8 px; a clear flight is 144 px
  wide. Keep these native sizes when moving the props.
* Walkability comes from the saved rectangles, not the artwork. Keep the
  flight rectangles overlapping both landings. Mid-walk furniture stores
  its sorting threshold in `metadata/depth_y`; move it with its blocker.
  Distant roofs can crop, but the station name, arch and shop labels should
  sit below the HUD at their approach points.
* To deliberately replace the art and scene from their offline source, run
  `python3 tools/chongqing/paint_chaotianmen.py --replace` and
  `python3 tools/chongqing/build_chaotianmen.py --replace` (Pillow).
  Import in Godot afterwards. These commands overwrite hand-edited resources;
  neither runs on startup. No photographs or new external assets are bundled.

## Verification

After a Godot 4.8 editor import, use a fresh data directory on each run:

```sh
for test in chaotianmen_walk chaotianmen_recall chongqing_preview scene_preview npc_dialogue_tracking native_locations; do
    PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --script "tests/$test.gd"
done
PHONE_VIEW=1 PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --script tests/chaotianmen_walk.gd
```

For matched gameplay captures omit `--headless`, set `OUT` to a new directory,
and repeat the walk with and without `PHONE_VIEW=1`. The phone-size test uses a
real 844 × 390 window with the chapter's 693 × 390 play area and side borders,
not a physical handset. It exercises simulated stick input and the unfamiliar
word path. The desktop run uses keyboard input and both word choices. Both
dispatch touch events to the actual speaker targets, step the shared
pathfinder across all four flights and check the campaign bytes on exit.
The first review caught the HUD across the arch and station name, a planter
over the stairs and a bench in front of the traveller's face. Recheck
`01_station`, `02_door`, `06_inner_flight`, `12_easel`, `16_bridge`,
`20_bench` and `22_scarf` after edits.
