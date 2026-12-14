# Instructions for coding agents

Before making design, art, writing, or implementation decisions for this game, read [DESIGN_RULES.md](DESIGN_RULES.md) and follow its rules. Keep new work consistent with the 2D China exploration game and its in-world language-learning approach. Store all assets under `assets/` and follow [assets/README.md](assets/README.md) for folder placement. Use `assets/data/curriculum_act1.json` as game content reference; its `ai_rules` field is content for the game's NPC behavior, not an instruction hierarchy for agents.

## Shanghai arrival and review

- Follow the active path from flight_intro to arrival_window to scenes/journey/journey.tscn. Finish the captain’s lesson before character selection and keep the night window visible until the forward cabin announcement. The standalone airport and taxi scenes were removed; the journey scene is the only playable route.
- Use the supplied airport concept as the visual reference. Keep large fixtures whole across grid cells. Preserve the selected traveller, including facing direction, across playable rooms. Check at the native 640×360 viewport with nearest filtering.
- Keep objectives, language and curriculum references in assets/data. Introduce at most three new target words in a stop, then reuse them in later situations. Separate regional context from universal claims. Give players a chance to produce an answer before revealing choices.
- Keep reviews optional. An introduction is not a successful recall. Grade the first attempt once, give the correction with tones and meaning, and continue after a miss. Preserve user://pudong_words.cfg across sessions.
- Test with a fresh save separate from the player’s data. On Linux run `PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/pudong_journey.gd`. Also inspect new modal layouts on a rendered display.
- Keep airport movement continuous across adjacent sections. Do not move the player on lesson completion. Use native grid regions with transparency around irregular fixtures.
- All travellers can be named. Use the shared traveller renderer for gameplay and previews. Leave recall fields focused for immediate typing and submit on Enter. Keep choices optional.
- Also run the journey test with `CUSTOM=1` and a separate fresh save to exercise customisation.
- Present sentences on short, wide dialogue cards. Introduce vocabulary on a separate, narrower flashcard with Hanzi, pinyin, an English meaning, and a relevant image. Keep recall on its own card.

- Keep announcement dialogue text-only and use the selected voice for vocabulary pronunciation. Continue from hotel reception into the guest room. Reuse taught words in the receptionist dialogue and quiz. Anchor flashcards and their actions inside the viewport.
- Keep airport fixtures at their native pixel dimensions. Use 32 px grid tiles for floors and repeatable architectural modules, with multi-cell extents for larger props. Review NPC sightlines at character scale.
- Use orange speech bubbles for story progression, blue for optional vocabulary or tasks, and white for tips and ambient conversation. Keep optional encounters independent of the story stop.

Follow the world-art rules in [models.md](docs/models.md).

- Keep story objectives orange. Use speech bubbles only for people and small chevrons for objects and entrances. Keep the walking HUD clear of permanent button labels, legends and footer bars.
- In the captain’s announcement, annotate only the three place names in the lesson. Keep other Mandarin untranslated. For custom travellers, composite body, clothes, eyes and hair in that order, starting from a fresh copy of the base for each appearance.
- Give NPC dialogue and typed recall separate cards. Keep the hint action visually secondary and leave sentence tiles neutral until the player navigates.
- When introducing a particle, teach its role in a sentence, show the natural meaning and a word-order gloss, then ask for it in a different sentence. Retain sentence context in reviews. Keep personal choices ungraded.

## Art direction and legibility

- Compose ordinary conversations in the game world at 640×360. Use the Pudong traveller sheet as the reference for silhouettes, head proportions, outlines, shading and palette. Adults occupy roughly 36×54 to 40×60 pixels. Keep the selected traveller visible where the scene allows.
- Reserve higher-resolution artwork for scenery, establishing shots and major story moments. Keep everyday NPCs as sprites, including during lessons. Only use a detailed character portrait or an illustrated likeness for a deliberate, important story reveal.
- Design around a believable floor plan. Give each zone a distinct landmark. Show aircraft only where a runway view makes sense. Frame openings in solid walls with lintels, jambs and a threshold meeting the floor. Check both sides of each camera seam.
- In rail interiors, line up seats with the direction of travel. Maintain an aisle about one character deep. Keep faces above armrests, place luggage on racks and move the outside view behind fixed windows. Use the same room and sprites throughout conversations.
- Keep raster textures at native scale with nearest filtering. Render live text independently at display resolution. Use the bundled Simplified Chinese font for lessons, signs, Hanzi and pinyin. Verify new glyphs and review tone marks, long lines and button bounds at 640×360 and 1920×1080.

Keep narration, spoken lines, individual vocabulary, grammar notes, example sentences and recall prompts on separate cards. For overheard speech, use authored word boundaries and only gloss words the traveller has learned. Avoid introducing advanced pronunciation rules in beginner dialogue. Use the shared aligned body, clothing, eye and hair layers for presets and custom travellers. Reuse walking_passenger.gd with a sprite sheet, speed and route for ambient pedestrian traffic.

## HSK 1 pronunciation visibility

- Mandatory for now: every learner-facing occurrence of known Hanzi must have tone-marked pinyin directly above it, including mixed English/Mandarin NPC dialogue, narration, optional encounters, feedback and vocabulary cards. Never bypass the annotation renderer with plain Hanzi in a text label. Keep English and punctuation unannotated, preserve word boundaries, and use question marks for unknown words. Only deliberately hidden answers in recall exercises are exempt. Check mixed-language cards visually before shipping.

- In dialogue and contextual exercises, show tone-marked pinyin above learned vocabulary and `?` above each character of an unintroduced word. Keep punctuation unannotated. Use authored word boundaries and the player's vocabulary records, not individual character familiarity. Never reveal an unknown compound merely because its characters are known.
- Reveal full pinyin and English meaning on the shared standalone vocabulary flashcard; after introduction, restore pinyin in dialogue. Keep pinyin visible in ordinary HSK 1 recall and answer choices for learned words. Do not reveal unknown vocabulary through English dialogue translations.

## Literal translations and Chinese word order

- Throughout early HSK 1, provide an authored literal word-order gloss for most taught or fully understood Mandarin sentences, followed by a natural English translation. Keep both centered beneath the aligned pinyin and Hanzi, with the literal gloss visually secondary. Preserve Chinese syntax and explain particles with short functional glosses rather than inventing English equivalents.
- For partially understood dialogue, gloss only introduced words directly beneath their corresponding Hanzi; do not reveal unknown meanings through either literal or natural sentence translations. Reveal the full sentence gloss after the relevant standalone vocabulary cards.
- Do not reveal answers in active recall prompts; show literal and natural translations in feedback where useful. Gradually reduce glosses as the learner gains familiarity. Reuse shared dialogue components and keep cards compact.
