# Native Journey locations

Open any playable .tscn in a chapter folder in Godot's Local scene tree. Journey is a persistent session/controller with a LocationHost beneath World; the host swaps real PackedScene instances, preserving vocabulary, save state and story transitions. Static position, size, texture and node hierarchy live in the scene, not runtime initialisation.

Pudong's continuous terminal is a composite of separate editable gate, corridor, rest-area, information, baggage-passage, customs and rail-link scenes. The rest of the journey uses individual hotel, shop, transport and city scenes. Metro variants are separate for their different signage.

Run tools/generate_location_scenes.gd explicitly in the script editor to regenerate missing scenes from editor-only recipes. Existing .tscn files are never overwritten. Runtime does not read recipe JSON. Commit your scene edits normally. The original chunk baker is retained for legacy fallback only.

The shared controller still runs moving actors, lessons, save state, scrolling, weather and scripted close-ups. Journey's old painter is retained as a compatibility fallback and for dynamic foreground effects. F6 on a location displays its static environment; play Journey for the full game.

Marker2D spawns, objectives and exits are used in the Jiangnan chapter, and selected airport/hotel spawns and objective X coordinates are wired. Suzhou locals and restaurant tables feed the existing navigation data. Shop, baggage carousel and Hongqiao geometry feed their legacy movement solvers. Other interaction/collision coordinates remain in the original gameplay data and need further migration before arbitrary fixture moves can be assumed safe.

Run the headless smoke test after importing the project:

    godot --headless --path . --script res://tests/native_locations.gd

Also run the existing journey regression tests and manually check the transitions, dynamic foreground layering, animated views, and curriculum. The migration has been statically checked for scene recipe asset references but has not been executed in Godot.

## Chapter folders (directly under scenes/)

- `chapter_01_arrival` contains the opening flight, arrival window, Pudong, immigration, baggage claim, the Maglev and the Line 2 transfer.
- `chapter_02_shanghai` contains the hotel, shops, Line 10, Yu Garden, the Bund and Hongqiao.
- `chapter_03_suzhou` begins aboard the express and continues through Suzhou.

Use `LocationHost.scene_path` (backed by `location_registry.gd`) to resolve a location by key. After generating missing scenes, run `tools/update_transit.gd` from the Godot script editor to migrate original transit fixtures. It skips updated scenes. Keep the affected scenes closed during migration. Move a Reader group with its Tap, Pad and lane markers. The ticket counter owns its interaction marker.

Run `tools/update_dining.gd` from the script editor to add escalators to the departures hall and build the 3F gallery and separate café interiors. Each escalator has editable ride and landing markers. Each café has its own counter and exit markers.

`chapter_01_arrival/parts/` contains the continuous terminal and link-walk subassemblies. Open their parent location to edit the complete walkable environment. `shared/layouts/` contains older compatibility layouts, not additional gameplay scenes. `shared/journey.tscn` is the persistent session; `ui/` holds reusable full-screen interfaces. Stable location keys are independent of file paths.

## Chapters 4–7 greybox draft

See [HSK1_GREYBOX_REVIEW](../docs/HSK1_GREYBOX_REVIEW.md) for location index and limitations. Open the native scenes directly in the editor. Use tools/generate_hsk1_greyboxes.gd to restore missing drafts; the main route is not yet linked. New scenes use only native placeholder shapes, no existing artwork.
