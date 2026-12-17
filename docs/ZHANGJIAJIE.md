# Chapter 8: Mei’s photograph

**Playable development route, not an eighth unlocked campaign slot.** Open
`scenes/dev/zhangjiajie_trail.tscn` and press F6 in Godot, or from the project root:

```sh
godot res://scenes/dev/zhangjiajie_trail.tscn
```

Walk with the arrows, WASD, stick or tap. Tap a person or chevron to walk over and interact, or press E / Enter nearby. Skip the lift or photographic reveal with Skip, E, Enter or Escape. Leave preview (Escape during exploration) returns to the title. The current avatar and voice are used, but the story, learned vocabulary, travel unlocks and photo progress are not written back.

Mei wants to retake an old photograph for her father. Ask her at the **South Gate** about the print. At **Golden Whip Stream**, take either the lower stepping stones or the upper wooden bridge. Both lead to the **Shuirao Simen** shuttle stop. Board for **Bailong**, walk up to the centre car and watch the valley floor drop away. At **Yuanjiajie**, compare the first lookout with the print, follow the lower timber walk, climb back to Mei and take the photo. You can retrace the entire route. The optional right/left prompts reuse 右 and 左 from Suzhou with recorded speech, tones above the Hanzi and on-demand hints; they never award a successful recall.

## Geography and art

- The [park’s South Gate route, option 3](https://www.discoverzhangjiajie.org/en/guidebook/routes/index.html) informs the order, including the transfer after the stream. This is a compressed game route. It omits the Huangshizhai detour and museum; the shuttle and upper transfer stand in for longer journeys. The fork, individual stairs, overlooks and photo story are inventions, not hiking directions.
- [Hunan’s description of Golden Whip Stream](https://enghunan.gov.cn/hneng/Tourism/TourHunan/Zhangjiajie_1/TouristAttractions_12/202004/t20200417_11958147.html), [Yuanjiajie](https://www.discoverzhangjiajie.org/en/attractions/yuanjiajie/index.html) and [UNESCO’s Wulingyuan listing](https://whc.unesco.org/en/list/640/) inform the wooded valley, sandstone columns and elevated views.
- Native 32 px paving, cliff, waterline, stairs, ford and railing tiles support the route. The walking views use original layered pixel scenery, not the cinematic background. The three-bay lift is an editable orthographic 3D scene under `parts/`. Only its centre car travels. The project’s painted overlook appears as a skippable reveal when you take the picture.
- `Environment/Footpath` is the walking surface. NPC feet block paths, not entire bodies. Named markers, actors and exits in each scene drive navigation; the shuttle and the top of the lift are transitions, not additional invisible walkable terrain.

## Editing and testing

Edit the five native scenes in `scenes/chapter_08_zhangjiajie/`. The optional recipes overwrite **only** this chapter’s generated files. Commit or back up manual edits before invoking them; neither runs at launch.

```sh
python tools/paint_wulingyuan.py --write       # Pillow 10+; original atlas, textures and props
python tools/build_wulingyuan.py --replace-scenes  # five locations and lift
godot --headless --editor --import
PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --script tests/zhangjiajie_trail.gd
PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --script tests/native_locations.gd
```

Before merging layout edits, inspect the shelter sign, both stream crossings, bus wheels, car floor, ridge rail and player silhouette at both 640×360 and wide-phone aspect. Check that the close, hint, skip and photo controls remain reachable.
