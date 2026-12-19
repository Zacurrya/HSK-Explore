# Story continuity: from the first announcement to Yellow Crane Tower

**Campaign boundary:** chapters 1–7. The last scored HSK 1 encounter is in Wuhan. Lin Tao is waiting at the Forbidden City in Beijing. The player has not reached him there. The two [chapter drafts](CHAPTERS_08_09_DRAFT.md) can be explored separately; neither silently extends the campaign.

## The first question

On a video call, “Can you hear me?” is a connection check. When Tao says it out of habit at the Pingjiang bridge, two years of calls become real. On the phone after Wumen, he refuses to listen. Leave the answer for the eventual meeting. The protagonist can still care for him and be angry that he took their passport.

### Through the first meeting

| Stop | What the player knows and does | Protect in a rewrite |
| --- | --- | --- |
| 1 · Cabin → Pudong | Three names stand out in the announcement. The player wishes it were possible to replay the captain like one of Tao’s voice notes. | The captain is doing his job, not teaching the player. Let the learner unpack the words separately. |
| 1 · Arrivals → hotel | The passport is real and in use. The player negotiates arrivals, immigration, luggage, rail and the hotel transfer. | Keep 行李 as luggage. 面包 is taught whole at the shop; knowing bread doesn’t mean the learner knows 包 by itself. |
| 2 · Room 1708 → dream | Tao is the online language partner who once confused a spoon with a fork. The promise of two bikes and his aunt’s broth is a reason to go. The traveller practises saying hello. | Do not move the player to Suzhou in their sleep. 我朋友 and 我的朋友 can both work here. 我的行李 needs 的. |
| 2 · Wake → breakfast | The phone buzzes **before** the text. The train is in the afternoon. The player says their friend is in Suzhou, not Tao claiming his friend is already there. | Keep 你朋友的行李: the link to the friend can drop; the one before luggage remains. At the lift, two example sentences are rehearsal, not a change of destination. |
| 2 · Yu Garden → Bund → ferry → Pearl → Hongqiao | The traveller has a day of their own before meeting a friend. The river crossing, tower approach, station gates, coach and seat lead to the train. | Keep the lunch and afternoon distinction clear. Hongqiao is a departure; the walk to the Pearl is not a station transfer. |
| 3 · Express → Suzhou Station → Pingjiang | A green jacket lets the player recognise Tao. His first words arrive without a video delay. | Keep locker and taxi choices optional. This is the first in-person meeting, **not** the sunset confrontation. |
| 3 · Market and garden | Either visit may come first. His aunt’s shop pays off the ride promised in the dream. The pair have to be able to say “we”. | The Yu Garden and Suzhou examples at the moon gate are imagined departures from Shanghai. Avoid sending the player back to a place they just left. No hindsight about the theft. |

### After the ride

1. **Suzhou, Wumen at sunset.** Use the boat and bridge to recall previous encounters. Tao’s farewell is 北京见！ The helicopter and painted escape end before the phone buzz. The text explicitly says he took the passport and names the Forbidden City. Do not spoil the theft with a narrator card or drop the news into a casual exchange at the workshop.
2. **Panmen, evening to first light.** The optional call, pocket check, stamp book, boatman and Ms Chen’s help make the consequences concrete. The stamp book is a souvenir, not ID. The traveller reports the theft, calls the consulate and decides to go to Hangzhou for their own sake. The workshop offers a loan, a night’s rest and then the first ride. Keep the [afterglow save boundaries](SUZHOU_AFTERGLOW.md).
3. **Hangzhou.** Through the guesthouse lane, guesthouse and West Lake to Longjing, the traveller learns from people other than Tao. The tea master points out the bent pine that Wen painted on a cup. That invitation to look for the real tree is the reason to ride west. The two possible checkpoint words are 茶 and 去.
4. **Huangshan.** Leave the moped at the lodge. Climb past the shelter and clinic. The keeper suggests sending Wen the traveller’s sketch. The player decides to carry it to her instead. The return walk and longer journey are compressed, not a ride down the summit steps. Checkpoint words: 左 and 右.
5. **Jingdezhen.** Through the workshop, showroom and lunch shop to Wen’s kiln. A sketch given freely earns a conversation: the traveller identifies Tao in a photograph beside Wen’s old sketch teacher, Ms He. A note on the reverse explains why Ms He wrote to Wen: Tao traded one of Wen’s pine cups for a travel-wallet repair, and the passport inside did not belong to him. Wen sends the traveller to her friend Qiu Wen’s bookstall with the photograph. Wen is the porcelain painter. Checkpoint words: 碗 and 三, recalling the earlier order rather than introducing a new painting lesson at the exit.
6. **Wuhan.** Optics Valley, the skybridge and Dream Plaza lead to the river and five floors of Yellow Crane Tower. At the book fair Bookseller Qiu recognizes her friend’s yellow binding thread and tells the traveller where Ms He is working. Ms He handled the passport herself; she wants the traveller’s account, not Tao’s. Only after listening does she reveal she is He Xiangu, the first formal Immortal encounter. The review lets the player answer from first-hand experience: name, direction, bowls, wanting to do something, time. Ms He passes on Tao’s Beijing destination without endorsing his claim to their progress. Beijing is a narrative promise, **not** an unlocked exit.

The cup, sketch and photograph are described in dialogue. They are not inventory items or new save requirements. Road sections represent parts of longer journeys; no claim is made that a real route, accommodation or border crossing works without identification.

## Preview and future writing

- [Zhangjiajie](ZHANGJIAJIE.md) is Mei’s story. Aligning the gap between two peaks and returning her father’s black-and-white view in colour matters more than identifying a tree again. The key action is composing the photograph, distinct from drawing a pine on Huangshan.
- [Chongqing](CHONGQING_PREVIEW.md) is a handwritten list carried from the rail stop through the hillside streets to Auntie Zhou. Local choices can change the riverfront payoff. Do not imply the player has already helped the tables if they walk straight to the lookout.
- **Beijing, proposal only.** Tao, by the Forbidden City: “Can you hear me?” The player: “I could hear you on the bridge. You hung up on me.” Let him return the passport before he gives an explanation. Give the traveller time to answer, or leave. An apology cannot depend on a quiz score. Do not use this proposed dialogue as a report of an implemented scene.

## Regression checks

Keep the checkpoint opening to one short story beat, then select only words in the player’s records. An empty pool skips cleanly. Existing saves may have missed the pine, may omit an entire vocabulary category or may already have completed Wuhan. The teacher’s repeat line restores the Beijing destination without awarding another score. Keep the standalone city vocabulary separate from plot destinations.

With Godot imported, use a separate disposable save per command:

```sh
for check in pudong_journey arrival_vocabulary_pacing tao_phone_alert breakfast_to_noodle_shop suzhou_garden wumen_bridge suzhou_afterglow hangzhou_journey moped_campaign yellow_crane_front_walk story_continuity mandarin_audio; do
  PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --script "tests/$check.gd" || break
done
```

The story test places the player at saved-stop equivalents. It exercises no matching words at the summit, a four-question fallback review, a reload and a return to the completed teacher. The tower walk covers five primary prompts. Review real renders at both 640×360 and a phone-sized landscape viewport. Include the typed input and previous green feedback bubble: the tower prefix needs room on the same line as each question.
