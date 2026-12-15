# Instructions for coding agents

Before making design, art, writing, or implementation decisions for this game, read [DESIGN_RULES.md](DESIGN_RULES.md) and follow its rules. Keep new work consistent with the 2D China exploration game and its in-world language-learning approach. Store all assets under `assets/` and follow [assets/README.md](assets/README.md) for folder placement. Use `assets/data/curriculum_act1.json` as game content reference; its `ai_rules` field is content for the game's NPC behavior, not an instruction hierarchy for agents.

Store cinematic-only backgrounds, close-ups, and cutscene animation layers under `assets/art/cinematics/<chapter>/`. Keep reusable gameplay textures, tilesets, characters, and UI in their normal folders. When moving art, preserve its Godot import UID and update all scene, script, data and editor-recipe references.

## Godot architecture: editor-side generation and scene boundaries

- Keep the project shallow and feature-oriented: chapter locations under `scenes/chapter_NN_name/`, chapter-specific code under `scripts/chapter_NN_name/`, shared game session and location hosting in `scripts/journey/`, reusable characters in `scripts/characters/`, reusable scene components in `scenes/shared/`, and UI in `scenes/ui/` and `scripts/ui/`. Shared content stays in `assets/data/`; chapter-specific content goes in `assets/data/chapter_NN_name/`. Editor-only recipes live in `tools/recipes/`. Do not create a second parallel folder hierarchy for the same location. See [the project structure](docs/README.md).

- Generate static world geometry, UI layouts and reusable scene templates at **editor time**, using Godot `@tool` scripts extending `EditorScript` (or equivalent explicit editor tooling). Save the result as native, committed `.tscn` scenes and `.tres` resources. Assign ownership to generated nodes so they appear in the Local scene tree and persist on save. AI-authored scenes must be visually editable without running the game.
- Treat saved scene files as the source of truth for static layout. Store positions, dimensions, scale, textures, atlas regions, tile cells, anchors, styles, static NPC placement, collision shapes, interaction areas, spawn points, exits and waypoints in native scene nodes/resources. Runtime scripts must not recreate, redraw, or reset authored static layouts in `_ready()`, `_process()`, or `_draw()`. Do not use a runtime draw-command replay of a scene as a substitute for actual scene instances. Use native containers and anchors for responsive UI, preserving authored layout settings.
- Keep generators explicit, deterministic where practical and non-destructive: never regenerate automatically on scene load or game launch, and never overwrite existing scenes or manual edits unless explicitly requested. Commit generated scene files alongside the generator and its inputs. When modifying an existing environment, inspect its current scene and preserve unrelated editor changes; do not rebuild it wholesale from a recipe.
- **A scene boundary is a location boundary that requires a transition to enter** (for example, entering a hotel from the street, taking a lift to another floor, entering a separate guest room through a transition, boarding a train, or entering a shop through a loading/fade transition). Give each such location its own saved `.tscn` and load/unload it through the shared location/session controller. Do not pack all locations into Journey or another monolithic scene.
- Adjacent rooms, corridors, outdoor blocks and other areas that the player can walk between continuously without a scene transition belong to the same playable location scene. Use child nodes, layers, groups or reusable PackedScene subassemblies to organise them; these are not separate gameplay scene boundaries. A dialogue, curriculum stop, objective change, camera scroll or room label alone is not a reason to switch scenes. Preserve continuous walking across airport sections and other seamless areas.
- Use `Node2D` roots for world locations, `Control` roots for full-screen UI, `TileMapLayer` with the existing 32 px TileSets for repeatable world tiles, reusable sprite/NPC/prop scenes, `Marker2D` for authored coordinates, and `Area2D` / `CollisionShape2D` for interactions and obstacles as appropriate. Tie gameplay to these nodes rather than duplicate their coordinates in scripts or JSON. Moving a static NPC, fixture or entrance in the editor should move its associated interaction or collision geometry where appropriate.
- Keep runtime code focused on behaviour: player movement and customisation, NPC AI, animations, weather, camera scrolling, dialogue, curriculum, save state and transitions. Runtime spawning and transform changes are appropriate for genuinely dynamic objects and animations, but should use editor-authored starting positions, paths and dimensions rather than reset them to hardcoded defaults. Keep shared systems separate from location-specific behaviour; preserve player identity, vocabulary and narrative state across transitions.
- Group world locations directly in `scenes/chapter_NN_name/` by the chapter that owns the location. Register new chapter paths in `LocationHost.scene_path`. Put seamless reusable subassemblies in the owning chapter’s `parts/` folder. These do not define playable transitions. Reuse the same location on a return visit and keep shared assets in one place.
- The current migration uses chapter folders directly under `scenes/`, `scripts/journey/location_host.gd` and `tools/generate_location_scenes.gd`. Use these as the starting point, but treat remaining procedural static drawing and legacy coordinate fallbacks as migration debt, not patterns for new content. Where existing files subdivide continuous locations, prefer composing those pieces into the same playable location rather than introducing artificial transitions.
- Before shipping changes, inspect the scene in the Local editor, verify that manual position/size edits survive play and regeneration, test the actual transition and any seamless walking boundaries, and run the relevant Godot regression tests (including `tests/native_locations.gd` for location changes). Report any untested behaviour or remaining runtime layout overrides.

## Gameplay, teaching and testing

- Keep large fixtures whole across grid cells. Preserve the selected traveller, including facing direction, across playable rooms. Check at the native 640×360 viewport with nearest filtering.
- Keep objectives, language and curriculum references in assets/data. Introduce at most three new target words in a stop, then reuse them in later situations. Separate regional context from universal claims. Give players a chance to produce an answer before revealing choices.
- Keep reviews optional. An introduction is not a successful recall. Grade the first attempt once, give the correction with tones and meaning, and continue after a miss. Preserve user://pudong_words.cfg across sessions.
- Test with a fresh save separate from the player’s data. On Linux run `PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/pudong_journey.gd`. Also inspect new modal layouts on a rendered display.
- Keep movement continuous across adjacent sections. Do not move the player on lesson completion. Use native grid regions with transparency around irregular fixtures.
- All travellers can be named. Use the shared traveller renderer for gameplay and previews. Leave recall fields focused for immediate typing and submit on Enter. Keep choices optional.
- Also run the journey test with `CUSTOM=1` and a separate fresh save to exercise customisation.
- Present sentences on short, wide dialogue cards. Introduce vocabulary on a separate, narrower flashcard with Hanzi, pinyin, an English meaning, and a relevant image. Keep recall on its own card.

- Use the selected voice for vocabulary pronunciation. Reuse taught words in contextual dialogue and quizzes. Anchor flashcards and their actions inside the viewport.
- Keep fixtures at their native pixel dimensions. Use 32 px grid tiles for floors and repeatable architectural modules, with multi-cell extents for larger props. Review NPC sightlines at character scale.
- Use orange speech bubbles for story progression, blue for optional vocabulary or tasks, and white for tips and ambient conversation. Keep optional encounters independent of the story stop.

Follow the world-art rules in [models.md](docs/models.md).

- Keep story objectives orange. Use speech bubbles only for people and small chevrons for objects and entrances. Keep the walking HUD clear of permanent button labels, legends and footer bars.
- For custom travellers, composite body, clothes, eyes and hair in that order, starting from a fresh copy of the base for each appearance.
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

## Runtime ownership and authored dialogue

- The shared Journey scene (game_session.gd) is a runtime session host, not a world-layout generator. Keep location geometry in native scenes; remove static fallback drawing only after validating native coverage. Do not remove Journey merely because editor-generated locations exist.
- Store NPC dialogue, narration, translations, authored prompts and lesson sequences in chapter data under assets/data. Keep generic UI labels and presentation strings in UI scripts. Chapter scripts own branching, cinematic timing and world actions, not authored language text.
- Reuse scripts/journey/lesson_sequence.gd for common authored beat dispatch, scripts/ui/lesson_cards.gd for shared dialogue/written/component cards, scripts/ui/character_speech.gd for character voice manifest lookup, and scripts/ui/sentence_input.gd for sentence normalization, input and feedback. Add generic behavior there rather than copying it into another chapter. Keep compatibility wrappers until callers and tests are migrated.

- Feature controllers should own their chapter interactions; Journey compatibility callbacks delegate to them. Keep player input/movement in player_motion.gd and exercise presentation in learning_exercises.gd. Store authored text in the corresponding chapter JSON, with stable descriptive keys and explicit token arrays. Do not add new static runtime drawing fallbacks.

- Use descriptive feature filenames: game_session.gd owns session coordination, interaction_controller.gd owns interaction dispatch, traveller_customisation.gd owns character setup, session_cards.gd owns shared cards and vocabulary_review.gd owns recall/review. Keep runtime location IDs stable when renaming files and move .uid sidecars with scripts.

- Use descriptive filenames for location-specific behavior and cinematic controllers; avoid generic chapter.gd, arrival.gd or art.gd names. Keep shared route data in assets/data/chapter_routes.json; do not rename existing saved room/stage keys when renaming files.

## NPC dialogue and tracking

- Use saved NPC nodes in the location scene (NPCs group or a fixture's authored NPC child); each interactive character has a stable dialogue_id. Never spawn, position or redraw static NPCs from dialogue coordinates in runtime code. Editor tools may create and save them; moving the node must move the interaction and bubble. Moving actors may animate from editor-authored starting positions/waypoints, not invented runtime coordinates. Migrate legacy rendering before claiming full compliance.
- Register new dialogue data in assets/data/dialogue_catalog.json; common beat syntax is scripts/journey/lesson_sequence.gd. Dialogue IDs do not include coordinates or display names. Separate content, NPC placement and completion. WordBook is the only learning and encounter progress writer; do not introduce another vocabulary save or session-local completion flag. Use first-attempt prompt IDs for retries and keep HSK core and supplemental counts separate. Repeatable optional reviews remain available after first completion.

- A checkpoint must only assess sentence patterns already demonstrated and independently constructed in its preceding required lessons. Do not infer syntax mastery from a list of learned words. Begin with short one-clause sentences; demonstrate phrases and their order before combining them. Revisit the full original NPC sentence after teaching its parts.

- Add native instances of scenes/shared/interaction_bubble.tscn to NPCs and objects. Its exported dialogue_id or vocabulary_word identifies content, and its relative transform and interaction_offset define editable placement. Do not hardcode new bubble positions or object-discovery coordinates in render scripts. Use saved TileMapLayers for airport floors; never refer to the deleted airport_floor.tscn.

- Teach 的 beyond ownership with noun association (上海的饭店) and descriptive modifiers (漂亮的鱼), contrast noun phrases with subject-predicate sentences. Teach time expressions before the verb and 正在 directly before the action; accept both valid initial-time and subject-initial variants when ordering tiles. Do not teach that 正在 itself means a clock time.

- Shanghai extension geometry is saved under chapter_02_shanghai/parts and authored with tools/generate_shanghai_expansion.gd plus its recipe. Preserve existing native scenes, use stage-bound InteractionBubble nodes for story NPCs, and use metadata/world_width and world_height only for locations that opt into expanded native camera/movement.
