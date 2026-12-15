# Layout and curriculum audit — 2026-12-15

Scope: checked the main-branch location registry, editor recipes (52 unique keys after pruning), active Jiangnan progression, station scenes and relevant tests. This is a static audit, not a rendered Godot playtest.

## Changes
- Suzhou Station is a native concourse with existing rail floor TileSet, a waiting bench and plant from the Hongqiao atlas, locker and exit signs, and authored objective and return-spawn markers. South Square remains a separate transition. The interior aisle is clear; the bench and plant are outside the normal feet movement strip.
- Removed three variants unreachable through LocationHost.select: day_hall_exit, day_platform_exit and day_exit_normal. Removed their generator recipes and legacy bake jobs. The normal hall/platform and exit-mode exit remain.
- The previous recipe name allocator appended _2 to objective marker names when a spawn had the same name, although they belong to different groups. Found this pattern in 26 other location recipes. The shared host now honours the legacy objective marker if the canonical one is absent and a matching spawn exists. New station markers use canonical names.
- Removed a temporary Ziva DLL copy (not the extension library named by its .gdextension) and a redundant empty data-folder placeholder.

## Curriculum sequence
- Shanghai already introduces Suzhou, station and exit (bed, hall and train stops), and the people mini-lesson covers the written distinction between he and she. Station signs recall those earlier words rather than force a new introduction.
- Locker PIN is optional number recall; no new mandatory words or score.
- The restaurant recycles wanting, eating, noodles, numbers and bowls, and introduces 想, 苏式面 and 点. Keep the market/garden choice and existing garden-first guard.
- The boat retains contextual direction, counting, seeing and plural-pronoun work. Avoid shifting these into the station. The base Act 1 reference stops at S09; subsequent content is authored expansion, not a verified textbook transcription.

## Remaining review
- Inspect the station floor tile alignment, bilingual signage, sprites and fixture silhouettes at 640×360 and 1920×1080. Test both directions through South Square and locker retrieval after a save/reload.
- Run tests/native_locations.gd, tests/suzhou_walks.gd, tests/suzhou.gd (including GARDEN_FIRST=1), and the Pudong journey with a fresh save and CUSTOM=1.
- Review legacy runtime drawing and collision fallbacks room by room. Some continuous airport areas and metro variations still use separate locations or procedural layout paths; do not delete or combine these until their live transition and walking boundaries are verified.
- Preserve curriculum source references, reusable editor assets, documentation screenshots, and dynamically loaded pronunciation files. The follow-up cleanup below removes superseded unreferenced art and duplicate scenes; Godot import/runtime verification remains outstanding.

## Follow-up: unused-file cleanup

- Deleted 11 unreachable scene copies: `scenes/day_documents.tscn`, `scenes/day_dream.tscn`, `scenes/day_exit_exit.tscn`, `scenes/day_exit_normal.tscn`, `scenes/day_express.tscn`, `scenes/day_garden.tscn`, `scenes/day_pingjiang.tscn`, `scenes/day_platform_exit.tscn`, `scenes/day_platform_normal.tscn`, `scenes/day_rail.tscn`, `scenes/world/locations/chapter_03_suzhou/day_suzhou_station.tscn`. None of their exact paths or scene UIDs were found in the 171 surviving scene, script, project, data, resource, test and editor-tool files scanned. LocationHost and all 54 editor recipes resolve to chapter-owned scenes. Some old copies contain different manual layouts; the chapter versions were kept unchanged, and old versions remain in commit `a9a562687e9c9c5626a4f06d34603db997a46eef`.
- Deleted four superseded aircraft/skyline images, the unused skyline music loop, their five Godot import sidecars, and three empty placeholders in populated asset folders. Checked asset basenames and import UIDs, and the runtime music selector. The original curriculum guide is unchanged.
- Kept the explicitly reusable NPC template and helper scripts, debug scene, legacy compatibility layouts still called by the renderer, editor TileSets and generators, source/reference materials and all pronunciation assets. Identical pronunciation audio may be loaded by different Hanzi keys and is not redundant at the path level.
- Added a smoke-test assertion against recreating the old parallel scene hierarchy. Static checks only; Godot is unavailable in this environment.
