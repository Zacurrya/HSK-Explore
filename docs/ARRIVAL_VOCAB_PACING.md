# Arrival vocabulary pacing

The Pudong information desk introduces **行李** as the everyday word for
luggage. The objective can still identify the yellow **suitcase** as a physical
object without teaching “suitcase” as the meaning of 行李. The carousel uses
the same noun in the older traveller’s question, the answer, and the spaced
grammar checks. Count the cases in the scene, then model 个 with 人 and 这个
as “this one”; do not teach the unnatural general pattern “一个行李”.
The first Maglev checkpoint and its recovery list match the words and sentence
patterns the player has met. Existing stage IDs, saves and learned records are
not migrated or removed.

The Maglev attendant offers water, preserving accept/decline practice. The
street baker teaches egg tart, not bread. **面包** is introduced as one whole
word at 7-Eleven’s shelf, then recalled at the cashier. It is not a compound
lesson and never unlocks **面** or **包** by itself. The optional Hongqiao
porter explicitly models **包** in the context of a missing shoulder bag,
distinct from the suitcase/luggage at Pudong. The later market review ignores
unlearned targets if the porter is skipped.

Use the actual paths with a disposable save:
```sh
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/arrival_vocabulary_pacing.gd
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/seven_eleven.gd
```
