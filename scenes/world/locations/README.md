# Journey locations

Open any .tscn here in Local, without running Journey. These are real PackedScenes instantiated beneath World/Locations, not drawing instructions replayed by the runtime. Static positions, dimensions, atlas regions and marker coordinates are saved here. A shared Journey session retains the book, save state, walking and narrative transitions while the LocationHost swaps each location.

The checked-in locations are generated from editor_location_recipes.json by tools/generate_location_scenes.gd (run explicitly in Godot). The generator skips existing files. It is safe to modify scenes directly; the recipes are not used at runtime.

The migration is incremental: the old renderer still owns moving people, animation, dialogue, rain, and the remaining locations that do not yet have a native scene. For the native locations, named static chunks are suppressed in the old renderer. The camera offset is the only runtime movement of the whole location. Spawn/objective markers for Jiangnan and selected Pudong spawns feed the original progression logic; moving Suzhou locals updates their interaction positions. Shop collision shapes are currently reference geometry until the movement solver is migrated. Other world collision coordinates remain legacy data.
