# Translation prompts: give the line a reason

A situation can support several natural replies. If the exercise only accepts a particular word or sentence, the task must name that source and the language to answer in. A story or NPC card establishes why the player is saying it; the existing practice card presents the actual task. The situation card does not grade, grant credit or repeat on a retry.

* **Pudong:** “What are you holding?” could describe a passport, bag or ticket. The player now thinks about showing their ticket; the next prompt asks for the Mandarin word for *ticket*.
* **Suzhou dining car:** asking for “something to eat” did not tell players that only bread was accepted. The attendant now explains the order and the shared card asks for *bread*. Later the player reports the daughter’s request: “She wants bread.”
* **Road residents:** all 116 authored encounters across chapters 4–9 now supply a short situation and a source line matched to the answer tokens. A recovered notebook frame uses its own context, not the current NPC’s. Existing model and teach-before-test checks remain.
* **Tower:** all 11 authored sentence-build tasks now use the actual English source. A paused challenge keeps its question order, score and position across wording updates. No new vocabulary or accepted answer was added.
* **Reverse recall:** the English word card explicitly asks for English; a pinyin-reading exercise asks for pinyin, not an English translation.

The review included 191 positional practice beats in chapter data (95 recall, 64 order, 20 compose, 9 blank, 3 vocabulary recall), the separate resident frames, the tower bank and shared/runtime prompt producers. This is an inventory, not a count of rewritten lines or a claim of playing every branch. Genuine fare-listening, counting, noticing a sign or choosing a personal preference are not disguised translation tasks; those retain their information gap.

**Regressions:** `tools/audit_road_curriculum.py` enforces meaningful, separate resident fields. `tests/road_residents.gd` drives all resident UI sequences; `tests/express_coach_walk.gd` covers the orders in the physical coach; `tests/recall_recovery.gd` checks the airport ticket context, earning credit once, and English reverse recall; `tests/tower_capstone.gd` checks resuming an older in-progress ticket without losing score. These are scoped Godot fixtures, not one continuous new-game save.
