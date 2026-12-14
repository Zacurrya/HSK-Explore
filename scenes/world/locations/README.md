# Native Journey locations

Open any .tscn in this folder in Godot's Local scene tree. Journey is a persistent session/controller with a LocationHost beneath World; the host swaps real PackedScene instances, preserving vocabulary, save state and story transitions. Static position, size, texture and node hierarchy live in the scene, not runtime initialisation.

Pudong's continuous terminal is a composite of separate editable gate, corridor, rest-area, information, baggage-passage, customs and rail-link scenes. The rest of the journey uses individual hotel, shop, transport and city scenes. Metro variants are separate for their different signage.

Run tools/generate_location_scenes.gd explicitly in the script editor to regenerate missing scenes from editor-only recipes. Existing .tscn files are never overwritten. Runtime does not read recipe JSON. Commit your scene edits normally. The original chunk baker is retained for legacy fallback only.

The shared controller still runs moving actors, lessons, save state, scrolling, weather and scripted close-ups. Journey's old painter is retained as a compatibility fallback and for dynamic foreground effects. F6 on a location displays its static environment; play Journey for the full game.

Marker2D spawns, objectives and exits are used in the Jiangnan chapter, and selected airport/hotel spawns and objective X coordinates are wired. Suzhou locals and restaurant tables feed the existing navigation data. Shop, baggage carousel and Hongqiao geometry feed their legacy movement solvers. Other interaction/collision coordinates remain in the original gameplay data and need further migration before arbitrary fixture moves can be assumed safe.

Run the headless smoke test after importing the project:

    godot --headless --path . --script res://tests/native_locations.gd

Also run the existing journey regression tests and manually check the transitions, dynamic foreground layering, animated views, and curriculum. The migration has been statically checked for scene recipe asset references but has not been executed in Godot.
