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
- Retain unreferenced source/reference art documented in assets/README.md and potentially dynamically loaded pronunciation files. A complete unused-asset dependency audit needs local repository access and Godot import/runtime verification.
