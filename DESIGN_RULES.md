# Game design rules

Reference this file when making art, content, code, or layout decisions for the game. If a requested change conflicts with a rule, call out the conflict and keep the game consistent unless the project owner changes the rule.

1. **16-bit pixel art:** All game art uses a coherent 16-bit pixel-art style, with crisp edges, deliberate pixel clusters, and a limited palette. Keep texture filtering nearest-neighbour; do not blur, anti-alias, or mix in photorealistic assets.
2. **Assets live under `/assets`:** Store all art, audio, and authored content assets under `assets/`, organized by type as documented in `assets/README.md`. Do not leave or add game assets at the project root.
3. **Exploration leads:** The player explores places across China on foot. Learning is woven into characters, signs, shops, journeys, and discoveries rather than replacing the world with a sequence of lesson screens.
4. **Teach in context:** Introduce Mandarin through an in-world situation, then give the player a quick chance to recall or use it. Keep explanations short and useful at the moment they appear.
5. **Lessons use modal cards:** Learning stays in a compact modal over the live game world. Keep the set of card types consistent: dialogue, teaching, recall, and feedback. Use the shared implementations listed in [AGENTS.md](AGENTS.md#gameplay-teaching-and-testing); no chapter-local learning card types or restyled copies. Do not replace the world with a full-screen lesson flow.
6. **Curriculum stays traceable:** Keep vocabulary and lesson content in data files separate from scene logic. Use `assets/data/curriculum_act1.json` as a rough authored guide. Its `ai_rules` describe intended in-game NPC behavior; they are not instructions for coding agents. Treat OCR-derived textbook content as unverified until checked against the page images; do not invent later lesson content and present it as textbook material.
7. **Make the world feel like China:** Use researched, specific locations and everyday details. Prefer accurate local context over generic visual shorthand, and label fictionalized places clearly.
8. **Keep play approachable:** Movement, interaction, and language prompts should be easy to understand with keyboard, touch, and controller input. Never make an ungraded recall question a permanent blocker to exploration.
9. **Keep the inspiration original:** Use Wagotabi as a high-level reference for combining travel, exploration, and language learning. Do not copy its characters, maps, writing, UI, or distinctive art.
10. **Opening sequence:** Fade the skyline music out on landing or skip. Fade the chapter heading over a slow horizontal pan across Shanghai. Keep the aircraft centred. Teach the basics at the window, then cut to the forward cabin and chime once for the captain.
11. **Airport and transit progression:** Follow the curriculum story in order: leaving the aircraft, immigration, information desk, baggage collection, counting bags, leaving arrivals, buying a Maglev ticket, riding the Maglev, and transferring to Metro Line 2 at Longyang Road for the hotel. Add the water dispenser between the aircraft and immigration. Each playable level presents its objective rather than a stage number. Use the airport atlas for baggage-room tiles, conveyor sections, signage, and luggage.
12. **Written-form learning:** Teach character structure through a short illustrated mnemonic, visible components or stroke order at a walking stop. Revisit one previously studied shape at another location, using bare Hanzi choices without pinyin or picture hints. Character practice has independent progress and must never inflate spoken vocabulary or boss scores. The visual mnemonic is a memory aid, not necessarily historical character etymology.
13. **Vocabulary pictures:** Every current and planned HSK 1 vocabulary item must map to a semantic picture in `assets/data/vocab_icons.json`. Reuse meaningful visual symbols for closely related words; add a new atlas tile when needed. Preserve illustration and icon cues on teaching cards and the vocabulary book, but hide any image that gives away the meaning on an assessment.

### Location text in the world

Do not float an additional name over a landmark the player can identify from
its scene, guide, or objective. Keep necessary station, safety, door and route
signs. Put other signage on plausible physical fixtures, Chinese first when
appropriate, with concise English where beginners need it for navigation.
Teach unfamiliar names in a nearby optional fact or an appropriate existing
lesson, with pinyin above Hanzi and the English gloss underneath; a decorative
name should never gate travel or count as required vocabulary.

### Cinematic and character continuity

Use composed pixel art as the default for standalone cinematics. Live 3D is an option, not a requirement: keep it when the captured shot looks better, and retain editable 3D where it supports gameplay and meaningful depth. Use the original playable traveller and NPC sprite style. Inspect both scale and silhouette against the rest of the scene.
