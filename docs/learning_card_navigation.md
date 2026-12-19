# Authoring learning cards

A chapter supplies **content, actions and grading**, not new views or coordinates. Use the existing entry points. A study card must not implicitly record a correct answer, and browsing previous text must not execute an earlier callback.

| What the player sees | Entry point |
|---|---|
| NPC note, narration, grammar note, optional Skip | Journey’s `_note`, backed by `SessionCards` |
| Spoken model with annotated words and glosses | `LessonCards.present_dialogue` (also the night/taxi path) |
| New vocabulary or a vocabulary correction | `SessionCards.present_vocab` with the existing flashcard |
| Typed word, translation, hint choices or reminder | `VocabularyReview.present_prompt`, `present_choices`, `present_reminder` |
| Whole-line translation | `SentenceInput.show` or `compose` |
| Listening, replay and feedback | `Listening.story` / `practice` |
| Sentence blocks, input and correction | `LearningExercises`; actions inside `sentence_builder_typing.tscn` |
| Character study, recognition, notes and picture clues | `HanziLessons` and `hanzi_card.tscn` |

For instance, `game._note("Tea master", text, next)` is the entire authoring call. No positioning is needed. When extending a **shared** card, `scenes/ui/card_content.tscn` owns the wrapping/scrolling body and `card_footer.tscn` owns the history/Back, secondary and primary slots. Do not create a new card per scene. Densely written cards scroll their body without pushing the actions offscreen. The typed row has one implementation for word and whole-line responses.

**Back:** a small bare arrow in the lower left, with an independent touch target, focus tint and accessible name. Never turn “Skip”, “Pause here”, “Show answer” or “Keep walking” into a misleading history arrow. A phone-launched recall gets one return action, not a second visually identical arrow. The original native arrival and Hanzi cards share the same arrow treatment.

**What is not converted:** Older chapter-specific panels and some specialised exercise bodies still have fixed rectangles. Examples are `airport_encounters.gd` (passport/origin), `maglev_lesson.gd` (fare/seat), `taxi_dialogue.gd` (branch-specific prompts), `mini_lessons.gd`, and `learning_exercises.gd::_translation_match`. Their common history action uses the same arrow at the lower-left edge, outside a legacy panel when its interior has no reserved slot. The builder's slots and word bank still use measured word widths; their controls live in its native scene. Hanzi's recognition grid/art are native and retain their stable node paths. Migrate remaining fixed bodies to the relevant existing entry point when touching them. Do not rewrite phone navigation, character rotation, cycling or unrelated minigames as learning cards.

Regression entry points: `tests/shared_card_layout.gd`, `tests/taxi_translation_cards.gd`, `tests/hanzi_picture_clues.gd`, `tests/hanzi_practice_path.gd`, `tests/phone_practice_notifications.gd`, `tests/sentence_builder_typing.gd`, `tests/chaotianmen_recall.gd`, and `tests/listening_cards.gd`. Use a disposable `PUDONG_TEST=1` save; check native and phone-sized rendered views.
