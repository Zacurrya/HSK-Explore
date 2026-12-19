# Game design rules

Reference this file when making art, content, code, or layout decisions for the game. If a requested change conflicts with a rule, call out the conflict and keep the game consistent unless the project owner changes the rule.

1. **16-bit pixel art:** All game art uses a coherent 16-bit pixel-art style, with crisp edges, and a limited palette. Keep texture filtering nearest-neighbour; do not blur, anti-alias, or mix in photorealistic assets.
2. **Assets live under `/assets`:** Store all art, audio, and authored content assets under `assets/`, organized by type as documented in `assets/README.md`. Do not leave or add game assets at the project root.
3. **Exploration leads:** The player explores places across China on foot. Learning is woven into characters, shops, journeys, and discoveries rather than replacing the world with a sequence of lesson screens.
4. **Teach in context:** Introduce Mandarin through an in-world situation, then give the player a quick chance to recall or use it. Keep explanations short and useful at the moment they appear.
5. **Lessons use modal cards:** Learning stays in a compact modal over the live game world. Keep the set of card types consistent: dialogue, teaching, recall, and feedback. Use the shared implementations listed in [AGENTS.md](AGENTS.md#gameplay-teaching-and-testing); no chapter-local learning card types or restyled copies. Do not replace the world with a full-screen lesson flow.
6. **Curriculum stays traceable:** Keep vocabulary and lesson content in data files separate from scene logic. Use `table/curriculum_act1` in `assets/data/shared/dialogue.json` as a rough authored guide. Its `ai_rules` describe intended in-game NPC behavior; they are not instructions for coding agents. Treat OCR-derived textbook content as unverified until checked against the page images; do not invent later lesson content and present it as textbook material.
7. **Make the world feel like China:** Use researched, specific locations and everyday details. Prefer accurate local context over generic visual shorthand.
8. **Keep play approachable:** Movement, interaction, and language prompts should be easy to understand with keyboard, touch, and controller input. Never make an ungraded recall question a permanent blocker to exploration.
9. **Keep the inspiration original:** Use Wagotabi as a high-level reference for combining travel, exploration, and language learning. Do not copy its characters, maps, writing, UI, or distinctive art.
10. **Teach Hanzi in context.** Introduce the written form alongside the spoken word or sentence the player is using, in the same encounter or at an immediately connected in-world action. Show why reading it matters here (a sign, label, note, order, or clue); never assign a generic “Read with [NPC]” objective or interrupt a scene with unrelated characters. Teach the form through a short mnemonic, its visible components, or stroke order where useful. Retrieve it later in another meaningful context, using bare Hanzi choices without pinyin or picture hints during a blind check. Keep written-form progress separate from spoken vocabulary and boss scores, and treat mnemonics as memory aids, not historical etymology.
11. **Vocabulary pictures:** Every current and planned HSK 1 vocabulary item must map to a semantic picture in `assets/data/vocab_icons.json`. Reuse meaningful visual symbols for closely related words; add a new atlas tile when needed. Preserve illustration and icon cues on teaching cards and the vocabulary book, but hide any image that gives away the meaning on an assessment.
12. **Native scene authoring:** Design and edit static levels and UI in the Godot editor. The saved scene or resource is authoritative. Do not generate layouts with scripts or recipes; validate the native scenes rather than regenerating them.

13. **Give the player a reason first.** A player should be able to say “I’m doing this because…” without reading the objective card. Let a character ask for something, let the player notice a relevant clue, or let a real need arise (hunger, a missing bag, a promise). Establish it before or as the HUD changes. Don’t rely on a line heard only after reaching the target or on an optional NPC the player might miss. If the reason is already clear, don’t interrupt play to explain it again.

### Location text in the world

Do not float an additional name over a landmark, guide, or objective. Keep necessary station, safety, location signs like those encountered in real life. Put other signage on plausible physical fixtures, Chinese first when
appropriate, with concise English where beginners need it for navigation.
Teach unfamiliar names in a nearby optional fact or an appropriate existing
lesson, with pinyin above Hanzi and the English gloss underneath; a decorative
name should never gate travel or count as required vocabulary.

### Cinematic and character continuity

Use composed pixel art as the default for standalone cinematics. Live 3D is an option, not a requirement: keep it when the captured shot looks better, and retain editable 3D where it supports gameplay and meaningful depth. Use the original playable traveller and NPC sprite style. Inspect both scale and silhouette against the rest of the scene.

