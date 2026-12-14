# Native Journey locations

Open any .tscn in this folder in Godot's Local scene tree. Journey is a persistent session/controller with a LocationHost beneath World; the host swaps real PackedScene instances, preserving vocabulary, save state and story transitions. Static position, size, texture and node hierarchy live in the scene, not runtime initialisation.

Pudong's continuous terminal is a composite of separate editable gate, corridor, rest-area, information, baggage-passage, customs and rail-link scenes. The rest of the journey uses individual hotel, shop, transport and city scenes. Metro variants are separate for their different signage.

Run tools/generate_location_scenes.gd explicitly in the script editor to regenerate missing scenes from editor-only recipes. Existing .tscn files are never overwritten. Runtime does not read recipe JSON. Commit your scene edits normally.

The shared controller still runs moving actors, lessons, save state, scrolling, weather and scripted close-ups. Journey's old painter is retained as a compatibility fallback and for dynamic foreground effects. F6 on a location displays its static environment; play Journey for the full game.

Marker2D spawns, objectives and exits are used in the Jiangnan chapter, and selected airport/hotel spawns are also wired. Suzhou locals and restaurant tables feed the existing navigation data. Shop and Hongqiao collision rectangles feed their legacy movement solvers. Other interaction/collision coordinates remain in the original gameplay data and need further migration before arbitrary fixture moves can be assumed safe.
