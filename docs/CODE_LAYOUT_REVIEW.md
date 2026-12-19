# Code and level layout review

## Implemented

- Descriptive scene filenames replace six legacy lesson-code or ambiguous variant filenames. LocationHost keeps the original room keys, so saved stops, curriculum data, renderer routing and generator recipes remain compatible.
- `chapter_route.gd` and `regional_world_renderer.gd` describe the shared cross-chapter route and renderer more accurately than `jiangnan.gd` / `jiangnan_art.gd`.
- Shanghai taxi dialogue, sentence normalization and answer checks are now in `scripts/chapter_01_arrival/taxi_dialogue.gd`; Journey keeps forwarding methods for existing callers.
- Suzhou Station is a single continuous 640 × 736 location: lower arrivals platform, two walkable escalator lanes, upper concourse with luggage locker and exit. Waiting room and information office are separate enclosed locations with doorway transitions and optional recall of known words. Native Walkable rectangles define the path, including the inaccessible gaps and platform edge. Existing station fixtures and exit/locker markers remain on the upper floor.
- South Square had two identical door sprites at the same position and an uncropped bench sheet at the origin. The entrance and bench are now named native texture nodes with explicit atlas regions, and the entry marker follows the actual door. The upper concourse uses the matching outward-facing door.
- New locations and the station expansion have editor recipes; the generator only creates missing scenes. Existing manual scenes are not regenerated.

- Removed the ten obsolete root-level location copies and the parallel Suzhou station scene after checking their paths and scene UIDs against the surviving project resources. The active chapter scenes remain authoritative; older manual variants are recoverable in Git history.

- Removed the disconnected prototype LearningRoom scene and script, plus the unused service NPC factory, interaction router, scene, dialogue and bubble scripts and their UID sidecars. Current Journey learning cards and NPC interactions remain intact. Checked path and script UID references before deletion. Retained intentional developer entry scenes, editor tools, curriculum reference artwork and dynamically loaded assets.

## Remaining migration priorities

| Area | Finding | Next step |
| --- | --- | --- |
| Game session | 1401 lines after extracting feature controllers | Reduce compatibility delegates after checking call sites; keep session orchestration and state here |
| TerminalArt | Large renderer with native and procedural compatibility paths | Extract chapter-specific transit rendering and migrate static geometry to native nodes before removing fallbacks |
| LocationHost | Split into location_registry, location_geometry, location_routes, location_actors, location_prompts and location_camera plus chapter `*_scene_sync.gd` adapters; the host keeps scene mounting and compatibility wrappers | Migrate callers and tests to the components, then delete the wrappers |
| PronunciationLibrary | Large generated vocabulary/audio mapping | Separate generated data from lookup and playback |
| Airport / metro | Large scenes with individual TextureRects and older compatibility chunks | Continue TileMapLayer migration, verify walkable bounds and fixture overlaps in Godot |
| Shanghai / Suzhou | Some backgrounds are reused as wall plates; station wall now uses the existing Hongqiao window atlas instead of a floor crop | Inspect in editor at 640 × 360, check door, train edge and escalator alignment, then refine assets |

## Validation

Run `godot --headless --script tests/native_locations.gd` and `PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/suzhou_walks.gd`. Also run the Pudong journey and taxi regression before further extraction. Escalators are walkable connections, not motorized conveyors. Godot visual and runtime tests are still required.
