# Chongqing draft: market lane and hotpot visit

This is the food visit in the Chongqing chapter and its independent preview. Its service interactions do not grade the story or word ledger. The street and family shop are fictional, at real district scale compressed for gameplay. Jiefangbei is a walkable stop before Cangbai Road.

## Native scenes and routes

| Native scene | Arrival / returns | Own exits |
| --- | --- | --- |
| `cq_food_lane` | `SpawnPoints/from_shibati`, `from_hotpot_shop`, `from_jiefangbei` | `Exits/to_shibati`, `to_hotpot_shop`, `to_jiefangbei` |
| `cq_hotpot_shop` | `SpawnPoints/from_food_lane` | `Exits/to_food_lane` |

The west lane connects to the lower Shibati route. The **解放碑 →** east sign describes the direction of the onward trip, not an assertion that Hongyadong starts at the next door. The shop's stairs climb the front pocket off the lane; the space inside has a central aisle and two separate approach points. Scene widths are set on the author roots and layer collisions are native rectangles. The common, editable 3D subviewport holds the two nine-grid pots.

## Integration hook

Instantiate `scripts/chapter_09_chongqing/food_visit.gd` per Journey. For the three draft locations (including `cq_shibati_lower`), call `update_prompts(game)` before generic interaction to get the nearest local encounter ID, and `interact(game,id,done)` when selected. Let `done` restore the active chapter HUD normally. It returns false for unowned interactions; normal exits and conversations still work. No internal caller writes the released chapter registry.

- `confirm_levels` uses the vertical-street owner's `EncounterAnchors/confirm_levels`. Each direction is taught once before the two-way check. A wrong answer reveals captions and retries the same step.
- `walk_food_lane` is optional; the guide moves without dragging/locking the player. `food_vendor` is an optional pointer to the red sign.
- `cook_listen_order` models two complete orders with selectable voices and pinyin. The player places a small practice order before either of the two table quests can proceed.
- After the cook's models, either table can be served first. Their actual interaction anchors and spoken orders are distinct: the left table asks for two portions, the right for one. No compass points to a preferred first table. A correct delivery fills the appropriate plate(s) in the world; a wrong answer delivers nothing. `completed(game,"serve_two_tables")` still means both tables were served. Existing one-table and two-table saves are honoured, and leaving and returning does not drop an order. Local checkpoints are in `chongqing_food_draft`.

- `hotpot_seat` is enabled only after both tables are served. Take a seat to watch a portion of tofu skin go into a nine-grid pot and lift it into a bowl with chopsticks. The steps repeat the previously taught phrase without a new test. Leaving early does not award `share_hotpot`; eating changes the replies at the market and river. This is memory-only in the connected route.

## Art and audio provenance

32×32 zero-margin painted modules, contours and native scenes are original for this game. The slate walkway, retaining masonry, bounded plazas and commercial alleys borrow from the [Chongqing government's Shibati restoration briefing](https://www.cq.gov.cn/hdjl/xwfbh/detail.html?interviewId=1706&siteId=589) and [municipal district redevelopment report](https://admin.cq.gov.cn/zwgk/zfxxgkml/zdlyxxgk/ggwh/ly/zxdt/202510/t20251024_15110103.html) (restaurant setting compressed; not an exact floor plan). The [CCTV account of the nine-grid tradition republished by Chongqing Daily](https://app.cqrb.cn/shishi/2024-09-08/2018399_pc.html) informs the nine-cell red-broth model, and a [Chongqing municipal account](https://jjc.cq.gov.cn/web/aritcle/web/content_1455372276314628096.html) shows 豆皮 at a local table. No external artwork is copied.

The four whole phrases are synthesized Standard Mandarin (Kokoro-82M v1.1 zh, stock `zf_001` and `zm_010`, matching the project's existing [voice provenance](VOICES.md)); not voices from Chongqing or recorded Sichuan speech. They honor existing Master mute and voice selection. Captions are always available and shown by default when muted. Offline regeneration lives in `tools/render_chongqing_food_voice.py`; it does not write the released voice registry.

## Checks

The scoped Godot test loads the native scenes into the live Journey location host, checks both-way paths and collision clearance, moves the guide, activates the spoken lesson and both quizzes, retries missed answers, checks save and ledger isolation, and optionally captures actual desktop and phone-sized frames. The connected route test also exercises the optional courier order, leaving a meal early, the completed supper and both directions of the Shibati–Jiefangbei–Hongyadong link.

```shell
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/chongqing_food_visit.gd
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/chongqing_table_order.gd
```
