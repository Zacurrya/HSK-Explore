# Splitting the former journey folder

Do not rename `journey` to another catch-all. The native `scenes/shared/journey.tscn` is the persistent session, not a reason every script it calls should live beside it. Keep its PackedScene path, node names and save IDs stable. Move owners by responsibility in small, behavior-preserving patches.

## First move: interaction geometry and chapter ownership

- `scripts/shared/interaction/interaction_reach.gd` compares traveller feet against a point or fixture footprint and returns a sortable distance. The prompts, interaction controller, campaign route and Chongqing use the same rule so the displayed prompt and actual interaction agree.
- `scripts/shared/interaction/walkthrough_threshold.gd` detects entry into an authored doorway from outside. Shanghai, Suzhou, Zhangjiajie, Chongqing and the campaign route all reuse it. Keep proximity and crossing as separate rules: walking *near* an object is not the same as crossing a doorway.
- Former `station_dining.gd` → `scripts/chapter_02_shanghai/hongqiao_dining.gd`: only Hongqiao owns the café, guest delivery and platform excursion. Moving the behavior to its one real caller makes more sense than putting another service in shared.
- Both helper scripts, the dining script and their three UID sidecars moved unchanged. Only explicit resource paths changed. No forwarding copies, subclasses, autoloads or changes to room IDs were necessary.

## Preview session boundary

The menu/picker still launches the ordinary `scenes/shared/journey.tscn`. Its host owns the WordBook and marks that instance memory-only **before** applying the traveller or entering any room. The preview strip (`scripts/ui/scene_preview_session.gd`) resolves the picker entry, requests the appropriate existing room handler, checks the mounted world, and owns returning to the picker. It does not hold the host, write a save, or implement a lesson. Escape during a station shot still skips that shot before returning on the next Escape. Ordinary campaign and notebook entry never mount the strip.

## Pudong passport inspection boundary

- `passport_inspection_stage.gd` owns the arrivals queue markers and movement, the temporary passport prop, and the cleared-hall positioning and objective. It takes the world/UI it actually animates plus the traveller’s display name. It cannot save, grade, open routes, or build new location layout.
- The existing Chapter 1 `airport_encounters.gd` owns inspection dialogue and shared lesson continuations. It asks the session to advance **only after** the desk closes. The session still owns the current stop/card, the HUD, the separate character-customisation passport, and the shared vocabulary sequence used beyond Pudong.
- The `S03` room and save checkpoint, native scene paths, and session script UID are unchanged. Clearing the officer exchange and returning from the mezzanine are separate entry points; a return sets the cleared state without replaying or grading the exchange.

## File review: next isolated patches

The priority is mixed ownership, not line count. Snapshot before the passport extraction:

| Existing owner | Size | Next isolated change |
| --- | ---: | --- |
| `game_session.gd` | 1,513 lines | First audit still-live callback APIs and separate other feature-only behaviors. Move the host to `scripts/session/play_session_host.gd` only after it is focused; preserve the native root scene and existing script UID. |
| `chapter_route.gd` | 1,048 | Separate room mounting/activation from chapter specials one validated feature at a time. Keep stage IDs and dynamic return paths stable; migrate routing separately from code moves. |
| `world_renderer.gd` | 902 | Inventory native-scene coverage before moving or deleting compatibility painters. Keep traveller/dynamic effects distinct from obsolete static layout and preserve draw order. |
| `player_motion.gd` | 545 | Its ten methods conceal a long frame dispatcher. Add keyboard/touch tests for each travel mode before extracting chapter-specific motion; share foot/reach math, not whole controllers. |
| `interaction_controller.gd` | 386 | Separate interaction selection from dispatch by following existing reach helpers and feature call sites, not by creating a global registry with host access. |
| `word_book.gd` | 322 | Keep one persistent writer. A later paths-only move must check compatibility, fresh/resumed versions and memory-only previews. |

Shared card and audio ownership are separate from this pass. A focused script is allowed to be long; size alone is not grounds to split a cohesive UI.

## Next owners for the 34 remaining scripts

Proposed boundaries, **not** directories already shipped. Keep existing feature folders when possible; don't create an empty scaffold or move everything at once.

| Destination / reason | Existing basenames under `scripts/journey/` |
| --- | --- |
| `scripts/session/`: session composition and lifetime; split feature-specific input out before renaming the controller | `game_session`, `interaction_controller` |
| `scripts/world/`: mount the current native world and query its authored nodes. Keep the existing LocationHost split together. | `location_host`, `location_registry`, `location_geometry`, `location_routes`, `location_actors`, `location_prompts`, `location_camera` |
| `scripts/world/`: world motion, rendering and lighting. Separate genuine runtime effects from compatibility-only static painting before removing either. | `player_motion`, `world_renderer`, `regional_world_renderer`, `layout_canvas`, `china_map_art`, `inn_light`, `regional_audio` |
| `scripts/progression/`: campaign route, onward handoffs, entry/restore, lessons and stored outcomes. Keep route changes separate from file moves; `word_book` is save-sensitive. | `chapter_route`, `beyond_wuhan`, `city_arrivals`, `landmark_arrivals`, `road_handoffs`, `road_residents`, `checkpoint`, `classic_written_route`, `lesson_sequence`, `word_book` |
| Existing `scripts/shared/story/`: loads dialogue records addressed by stable encounter IDs | `dialogue_catalog` |
| Existing `scripts/shared/interaction/`: visual world prompt paired with a saved reusable PackedScene (not the HUD) | `interaction_bubble` |
| Existing `scripts/shared/`: shared viewport for rolling stock and fare-gate behavior. Keep generic fare hardware separate from route/purchase logic. | `rail_view`, `metro_gate` |
| Existing `scripts/ui/`: objective tab, phone reminder, ungraded road end title and preview picker catalogue. The HUD does not own progression. | `interaction_cues`, `phone_practice_reminder`, `road_recap`, `scene_preview_catalog` |

**Migration order.** Move pure leaf components first. Move the LocationHost family as a unit in a **paths-only** change; do not re-split its working collision/camera/crowd responsibilities. Move presentation fallback layers only after every still-supported native scene and dynamic foreground path is accounted for. Move session/save/route owners last, outside concurrent chapter changes. If different responsibilities inside a single script actually change together differently, separate behavior in a subsequent commit, not in the path migration.

**Checks for each move.** Search tracked scripts, scenes, resources, manifests, test fixtures, tools, editor plugins and docs for old paths, basenames, UIDs and dynamically assembled paths. Update real callers; keep each `.gd.uid`. Import in Godot, verify `ResourceUID` resolves the preserved value to its new path, run `tests/native_locations.gd`, then exercise the owning interaction with a disposable save. Check resume for persistent features. A script-loading check alone does not prove playable behavior.
