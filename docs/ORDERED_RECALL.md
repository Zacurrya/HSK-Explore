# What the player has actually learned

The playable route is the source of truth. A dictionary entry, an overheard
line, an optional NPC, a preview save, or knowing the characters in a compound
is not evidence of having studied a word. A word record is not evidence of
having practised a sentence. This pass checks the seven campaign chapters;
it does not claim that a test run measures beginner comprehension.

## Route and grammar

| Required sequence | Preparation before recall | Later use |
|---|---|---|
| Arrival and first night | Immigration builds identity with 是 and puts 什么 in the answer slot. The airport links owners with 的, adds 吗 to a statement, then contrasts 个 and 这个. The first checkpoint uses five practised sentences. The shop introduces 面包 as a whole; it does not teach standalone 包 or 面. | The porter can still introduce 包 separately. A water miss no longer triggers a surprise sentence containing 喝. |
| Hotel and breakfast | Contrast 我朋友 with 我的行李. Put 在 + place before the action in 我在苏州等你. Breakfast teaches 面条, 吃 and 碗, then combines a number, a measure and a noun. | Build the cold-water and waiting sentences before the lobby check. |
| Yu Garden and the river | The fish model shows 正在 before an action. The rockery introduces 很, contrasts it with 是 and models 豫园很好看 before the builder. The next stop contrasts 鱼很漂亮 with 漂亮的鱼. Linking 的 can also connect a place to a noun. | A new subject for 正在, the location of time words at the Bund, then the longer train-ticket modifier. The ferry names the mode before 去 + destination, and points out a change with sentence-final 了. The Pearl deck can recover a missing 很 on an older save. |
| Rail and Suzhou | All five boarding sentences use earlier builds. Distinguish 在 + action from 在 + place. Contrast 要 + dish with 想 + action before the noodle drill. The second meal exchange follows a walking break. | Neither market-first nor pond-first requires an optional gate conversation. The dock covers 们, 我们 and 你们 even if that lesson was missed. Explicitly contrast 看 and 看见; ask 什么 in the object slot and count fish with 条 and 两. Wumen selects only complete, known rounds. |
| Hangzhou | 茶 and 去 come from Shanghai. The daughter models 我的妈妈 and 我妈妈 with aligned pinyin, including neutral-tone ma. | No required check depends on the optional guesthouse, lake or tea NPCs. |
| Huangshan | 左 and 右 are modelled on the canal before steering. | The summit reuses them; the optional clinic is not a prerequisite. |
| Jingdezhen | Three bowls are already part of the Suzhou order. | The kiln recalls 碗 and 三, whether or not the player stayed at the inn. |
| Wuhan | City residents work in isolation: the café reuses 你说中文吗, the conversation partner introduces 汉语, the timetable explains 点 after a number, the bookseller models 本, and the photographer contrasts friend terms without assuming 吧. | Yellow Crane Tower uses learned alternatives, preferring due or weak ones. An empty preview is not a scored victory. |

The guardrails cover sentence checkpoints, not only word lists. Missing
vocabulary and incomplete sentence practice trigger a short rule, model and
builder for the affected checkpoint sentence before scoring. A missing word
shared by several otherwise practised rounds is introduced once. Ordinary
play does not repeat these rehearsals. The warm-up is **not** a free answer.

A delayed exit review offers at most two eligible misses. It only uses a
sentence gap if the complete sentence was practised and its tokens can be
read. New misses retain the source tokens; old text-only gaps fall back to
the word instead of guessing what grammar the player knows. A standalone
particle can be reviewed without introducing unrelated nouns.

## Reproduce

Use a new, disposable save. The second and third scripts read the actual
first-night file and run in memory. No hand-built bank of required words is
loaded. The last script uses a separate empty save for interrupted-state tests.

```sh
export PUDONG_TEST=1
export XDG_DATA_HOME="$(mktemp -d)"
godot --headless --script res://tests/pudong_journey.gd
godot --headless --script res://tests/journey_to_garden.gd
godot --headless --script res://tests/ordered_campaign_lessons.gd
XDG_DATA_HOME="$(mktemp -d)" godot --headless --script res://tests/recall_recovery.gd
```

Use a real display instead of `--headless` and set `SNAP` to an existing
directory for representative lesson frames. Set `PHONE_VIEW=1` for an
844×390 layout; this simulates screen size, not a physical device.

- **First night to garden:** drives actual interactions and prompts, placing
  the player at the next objective rather than testing pathfinding. Verifies
  the first introduction, visible rule, translated model and later credit
  for 很. Checks that 正, 面, 条 and 包 were not silently learned.
- **Ordered lessons:** dispatches the actual lesson cards in route order.
  Exercises both Suzhou visit orders and a reduced route, validates all 15
  checkpoint prerequisites and eligible Wumen/road/finale tokens, checks
  aligned dictionary readings and runs the shared optional conversations
  from separate pre-visit snapshots. Checks vendor and local question data
  separately. Counts include repeats; they are not unique words or walked
  rooms. This is not a substitute for movement, Hanzi or film tests.
- **Recovery:** synthetic sparse word banks exercise late checkpoint entry,
  spacing, incomplete frames, standalone particles, weak review and empty
  pools. Navigation and timing have separate tests including
  `yu_garden_tour.gd`, `wumen_bridge.gd`, `noodle_feast.gd`,
  `checkpoints.gd` and `wuhan_journey.gd`.
- **Outside the campaign:** Zhangjiajie's optional direction and water cues
  show a voiced reading and allow a hint; the Chongqing preview models
  direction and order phrases before its two table checks. Neither preview
  supplies required campaign vocabulary. Keep their progress and tests
  separate. Draft encounter lists are not reachable lessons.
