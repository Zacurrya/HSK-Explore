# Runtime ownership audit

The inventory at the start of this audit contained 57 project-owned GDScript files (42 runtime, 9 tests, 6 editor tools; third-party addons excluded). All were inspected at least at function/signature and content-call level. This is a static review, not proof that every scene or interaction works.

## Boundaries

| Responsibility | Owner |
| --- | --- |
| Static geometry, collisions, markers, layouts | native chapter/shared .tscn scenes and .tres resources; not legacy tooling or recipe copies |
| Scene mounting and session-facing location state | scripts/journey/location_host.gd (delegating wrappers) |
| Room key to scene path | scripts/journey/location_registry.gd |
| Markers, collision rectangles, world size, foot boxes | scripts/journey/location_geometry.gd |
| Click-to-walk route solving | scripts/journey/location_routes.gd |
| Residents, crowds, story actors, dialogue binding | scripts/journey/location_actors.gd |
| Interaction bubbles and per-frame prompts | scripts/journey/location_prompts.gd |
| Camera follow and per-frame scenery sync | scripts/journey/location_camera.gd; chapter adapters `*_scene_sync.gd` in scripts/chapter_01_arrival, chapter_02_shanghai and chapter_03_suzhou |
| Session, save, transitions | Journey host, word_book.gd, chapter_route.gd |
| Authored dialogue and lesson targets | assets/data, chapter-specific data |
| Common beat dispatch | scripts/journey/lesson_sequence.gd |
| Shared dialogue, written recall and components | scripts/ui/lesson_cards.gd |
| Character voices | scripts/ui/character_speech.gd; manifest registry |
| Whole-sentence typed input and matching | scripts/ui/sentence_input.gd |
| Character rendering | scripts/characters |
| Chapter-specific world actions and cinematics | scripts/chapter_* |

## Remaining issues (not yet migrated)

- journey.gd was 3,027 lines. It remains the active script of scenes/shared/journey.tscn; it is not the editor scene generator. Move airport inspection, baggage, hotel/night walk, transport, player input/movement, and exercise state into cohesive controllers incrementally. Keep public callbacks while migrating. Do not make a new monolith or split solely by line count.
- taxi_dialogue.gd and journey.gd still contain authored dialogue and exercise prompts. arrival_window.gd contains tone lesson content in code; migrate these into chapter data, using the existing services/pudong data keys and preserving exact word boundaries and text.
- The Suzhou route is largely data-driven but the chapter route still owns special beats, and the Suzhou voice/challenge files contain chapter-specific behavior. Keep story-specific steering and cinematics local; shared learning UI stays shared.
- world_renderer.gd retains native-chunk checks and procedural fallback drawing. Audit actual native scene coverage and screenshot comparisons before deleting fallback code. Some dynamic effects and editor bake helpers are legitimate and must remain.
- Several UI cards are assembled at runtime, including custom exercises. Static layouts should become authored reusable native Control scenes over time, without changing current lesson order or geometry.
- Generic dialogue variants (annotated/overheard vs fully explained), recall feedback and grading paths still need parity review. Avoid changing learning behavior merely to unify code.
- Tests and editor tools are separate from runtime. Change static layouts only in their native scenes; do not regenerate them. Preserve existing saved keys and scene UIDs.

## Validation

Run headless project import plus tests/pudong_journey.gd (default and CUSTOM=1), tests/jiangnan.gd, tests/suzhou.gd, tests/suzhou_walks.gd, tests/travel_apps.gd and tests/native_locations.gd with independent fresh saves; compare rendered screenshots at 640x360 and 1920x1080. These checks were not executed in the remote-only audit. Test tone marks, punctuation, Hanzi and pinyin sentence input, unknown compounds, and one-time story interactions.

## Follow-up extraction

- Extracted 109 feature methods from Journey into hotel, airport encounters, transit, player motion and learning exercises controllers. Journey retains compatibility callbacks and save/session state. Existing scene paths, chapter keys and native scene layouts are unchanged. Player input/motion uses the same authored collision/marker hooks.
- Authored literal dialogue, questions, pinyin and token arrays in migrated controllers and taxi are now in chapter-specific JSON. Tone guidance, examples and questions live in chapter 1 pudong.json. Generic UI labels and several mixed dynamic prompts remain in code; migration is not exhaustive. Fixed stale arrival data paths in WordBook.
- Legacy drawing remains because layout_canvas.gd still has both painter and baked-replay paths and only two shared baked layout files remain. Native location tests inspect recipe roots and specific geometry, but do not prove fallback coverage for every runtime mode. Do not delete those paths blindly. Future removal requires per-room visual parity and explicit native chunk checks, particularly moving/foreground layers.
- Validation: static method/JSON reference checks performed during extraction; Godot import, gameplay, visual parity, and full regression suite not executed from this connector.

### Follow-up checks

- The Maglev phase enum is now owned by the transit controller and shared by Journey/player movement. Shared sentence and UI helpers are imported by feature controllers directly.
- Added a debug-only, once-per-chunk warning whenever legacy layout drawing is actually reached; use it with the existing visual tests to identify the remaining fallback calls without flooding the log. No fallback geometry was removed.
- Added tests/runtime_architecture.gd to load the real Journey, verify feature delegation and arrival data, and exercise shared sentence normalization and the moved translation card. Execute with a disposable user-data directory. This is a test addition, not a recorded passing run.

## Session naming and further extraction

The former journey.gd is now game_session.gd. The native shared Journey scene retains its stable path and root node name. The script UID is preserved. Extracted 48 additional methods to traveller customisation, session cards, vocabulary review, interactions and the existing exercise controller. Public callbacks continue to delegate to preserve existing tests and scene behavior. The old 3,027-line file has now become a 1401-line coordinator. The native world layouts, save keys and chapter IDs have not been changed. Unknown compounds in contextual dialogue are matched at their authored word boundary before deciding whether to show pronunciation; previously a known component could leak the reading of an unknown compound.

The controller extraction still shares session state through its host; it is not a complete dependency-inversion rewrite. Godot import and visual regression tests must still be run.

## NPC ownership migration

See [NPC dialogue architecture](NPC_DIALOGUE_ARCHITECTURE.md) for the migrated scene actors, shared dialogue IDs and WordBook progress API, remaining legacy paths, and verification checklist.
