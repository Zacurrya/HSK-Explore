# After Wumen: the night before the first ride

**Story route.** After the painted escape, keep the actual bridge, traveller and camera. Lin Tao no longer occupies the crest. The player has a moment alone before a single timed vibration and a message from Tao. The message, not a thought in the workshop, reveals the theft and sets the meeting at the Forbidden City, Beijing. Calling him is optional. Checking the pocket opens the souvenir stamp book, which is distinct from the travel document used earlier in the game.

Walk down the western flight, meet the boatman on the lower path and climb to Ms Chen's lighted window. The report and consulate call give the traveller time to decide what to do. Teach 北京 here; the line and recall for 他想去北京 are offered only with 他, 想 and 去 already in the word book. The path dips around the willow to the paired lanterns and the mechanic's courtyard. Dusk changes to dawn in that room. No vehicle is issued until the end of the loan conversation. The parked jade moped uses the right-facing region of the same sheet as the ride.

**Save boundaries.** The route IDs are `wumen_afterglow`, `panmen_help`, `panmen_office`, `panmen_yard_gate`, then the original `suzhou_moped_shop` and `road_hangzhou`. The reveal flag and return stop are committed together. The additional visited_suzhou flags indicate delivery (resume the unacknowledged text silently), reading, attempted callback and finishing the pocket check. Returning after that check puts the player back on the crest without Tao or another alert. A Pingjiang memory replay returns to the memory menu's host area. Existing completion saves still offer the old onward shortcut, and a workshop save with a key does not offer another loan.

**Place and art.** Suzhou's [Panmen Gate description](https://english.suzhou.gov.cn/szsenglish/szcmyz/202512/6a849c0db7df40848cdd91234e5ed0b4.shtml) and [Panmen water landscape](https://www.suzhou.gov.cn/szwgjyhsj/yhsjjbgk/202110/3ad7341d62c24548bd075701ca6bbeda.shtml) informed the bridge, canal, Ruiguang Pagoda silhouette, light plaster, tiled roofs and amber lights. The towpath, staff, office and workshop are fictional, compressed for gameplay. The Moat and Lantern quay are separate scenes. Neither a street map nor travel advice.

The checked-in native scenes are authoritative. For deliberate rebuilding use `python tools/build_suzhou_afterglow.py --write` from the project root (Pillow; shares Wumen's offline drawing routines). This writes a 48-cell 32 px atlas with no margins or gaps, its editable TileSet, a separate props sheet and the two scenes. Save manual scene edits separately before rebuilding. No generator is loaded by the game.

**Audio.** 北京 (both voices), 北京见！ (Tao) and 他想去北京。 (both voices) are complete synthesized utterances, not stitched syllables or native recordings. Rendered with the stock Kokoro 82M v1.1 zh ONNX voices zm_010 and zf_001, speed 0.91, using the offline renderer in `tools/render_missing_mandarin.py` with this five-item batch. The pinned model, speaker IDs, licence and output paths are recorded in `assets/data/audio/mandarin_sources.json`. Only 24 kHz mono Vorbis clips ship. The old Hong Kong farewell is no longer indexed. Standalone vocabulary remains readable in existing saves.

**Recheck.** Use fresh test profiles only, after Godot import:

```sh
PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --script tests/wumen_bridge.gd
PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --script tests/suzhou_afterglow.gd
PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --script tests/moped_campaign.gd
```

For screenshots use a display instead of `--headless` and set `SNAP` to a writable filename prefix. `PHONE_VIEW=1` renders a landscape 844×390 window with a simulated touch stick and action button, not a physical device. Inspect the crest before/after, message clearance, dusk path, dual-lantern gate, workshop and dawn against the player and actual first ride.
