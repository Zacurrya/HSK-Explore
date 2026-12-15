# Shared compatibility layouts

For legacy fallback only, run `tools/generate_world_layouts.gd` explicitly from Godot's script editor (File > Run / Ctrl+Shift+X). It calls the headless baker and saves native scenes here. Existing layouts are never overwritten.

Open the generated .tscn file from Local, move or resize the individual textures, signs or floor tiles, save, and run the game. The journey replays the saved nodes in its original drawing order and camera coordinates. This lets the existing moving actors and occlusion continue to work. When a layout is absent, the old painter is used unchanged.

Airport floors now live directly in each native location (or continuous-location subassembly) as `Environment/AirportFloor`, a TileMapLayer using `assets/tilesets/airport_native.tres`. Paint or erase cells locally in the Godot TileMap editor. The former shared `airport_floor.tscn` is no longer needed or generated. Multi-cell fixtures are TextureRect nodes with native atlas regions. Signs are Label nodes. Some locations have multiple chunks so animated content can remain between scenery layers. Layout scene edits affect appearance only; collision, objective locations, route coordinates and moving actor paths still use their existing gameplay data. Do not move gameplay-critical objects far without updating those data.

The generated layout files can be committed as normal scene assets. Only regenerate a specific scene by deliberately removing or renaming that layout. The editor script never runs automatically.

For new content use the native chapter scenes and `tools/generate_location_scenes.gd`. Do not add a new runtime replay layout when an ordinary native scene can be used.
