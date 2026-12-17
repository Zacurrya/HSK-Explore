# Rules for game artwork

The default for world art is raster pixel sprites and tile textures. This includes characters, props, scenery and cinematic backgrounds. Do not use SVGs, vector illustrations or UI icons as world artwork. Author floor tiles on the 32 px grid, keep larger fixtures at native proportions and use nearest-neighbour filtering.

Use the player sprite as the scale reference for walkable scenes. Check silhouettes, object heights and tile seams at the native 640×360 viewport. Use separate raster layers for character customisation.

## 2.5D scenery and cinematics

Keep ordinary characters, movement, interactions and lessons on the 2D plane. Prefer authored 3D meshes for landmarks, interiors and substantial environmental props. Place real model instances together in an editable shared 3D scene; do not make every model into a separate fixed TextureRect. Tiles remain the walkable world contract, not the sole content of a new area. Selected landmarks, vehicles, buildings and cinematic shots may use original low-poly models, presented in a nearest-filtered, low-resolution orthographic viewport where practical. Use separate 2D collision and navigation shapes for the world. A model must not silently change a walking footprint, spawn, transition, camera direction or dialogue timing. Keep editable source or a repeatable builder with the game-ready model, and verify the silhouette against real references. Preserve existing coherent cinematic compositions; replace generic repeated gameplay panoramas with location-specific, continuous art.
