# Editable world layouts

Run `tools/generate_world_layouts.gd` explicitly from Godot's script editor (File > Run / Ctrl+Shift+X). It calls the headless baker and saves native scenes here. Existing layouts are never overwritten.

Open the generated .tscn file from Local, move or resize the individual textures, signs or floor tiles, save, and run the game. The journey replays the saved nodes in its original drawing order and camera coordinates. This lets the existing moving actors and occlusion continue to work. When a layout is absent, the old painter is used unchanged.

Airport floors are generated as TileMapLayer nodes using the existing 32px TileSet. Multi-cell fixtures are TextureRect nodes with native atlas regions. Signs are Label nodes. Some locations have multiple chunks so animated content can remain between scenery layers. Layout scene edits affect appearance only; collision, objective locations, route coordinates and moving actor paths still use their existing gameplay data. Do not move gameplay-critical objects far without updating those data.

The generated layout files can be committed as normal scene assets. Only regenerate a specific scene by deliberately removing or renaming that layout. The editor script never runs automatically.
