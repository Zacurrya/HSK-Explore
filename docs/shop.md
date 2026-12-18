# Shanghai night shop

Open `scenes/chapter_02_shanghai/convenience_store.tscn`. Edit the two saved child scenes under `parts/`, not the generated import cache.

* **seven_eleven_tiles.tscn:** 32 px nearest-filtered Floor and BackWall layers. Source 1 in `assets/tilesets/seven_eleven.tres` is a 6 × 4 opaque atlas, no margins or spacing. Row 0 has four porcelain variants followed by left and right returns. Rows 1–3 contain two nine-slices: ribbed mat in columns 0–2, tiled wall with trim and skirting in columns 3–5. Repeat the central row/column to extend. Source 0 is retained for earlier layouts.
* **seven_eleven_stage.tscn:** select Interior → World → Fixtures in the 3D editor. The eight main fixtures and hinged drinks door are separate imported GLB instances. One live orthographic camera frames 640 × 360 at 24 px/metre, following the shopper with a slight orbit. The front of each cabinet is local +Z. Items behind the low shelves are occluded from this same viewport. The clerk, signs, discovery items, markers, 2D traveller and movement are separate from the meshes.
* **convenience_store.tscn:** move the objective marker for its walking target. Its legacy Chevron child is only a coordinate, not a floating graphic. Keep both gondola footprints as independent collision bodies and check both sides of the central aisle. If moving fixtures, adjust their floor shadows, signs, markers and collision in tandem. The lesson remains bread and water at 五块 each; the player supplies 十 for the total, then reads 十块.

## Rebuild and verify

Use fresh output paths, review the results, then replace only the matching art files, preserving import sidecars. Normal game startup requires neither Blender nor the recipes.

```sh
blender -b --factory-startup -P tools/build_shop_models.py -- /path/to/new-models
godot --headless -s tools/build_shop_tiles.gd -- /path/to/new-floor.png
godot --headless --import
PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless -s tests/seven_eleven.gd
godot --headless -s tests/native_locations.gd
godot --headless -s tests/workwear.gd
```

For screenshots, set `SHOP_CAPTURE` to an existing writable folder and run the store test with a display instead of `--headless`. Review at character height. The route covers the street, both pickups, the cashier's typed lesson and basket total, and the exit back to the passerby. It also tests camera projection against the collision bounds.

Before/after review in Godot Compatibility: the empty band above the rear wall and duplicated left-hand racks are gone. Bread now has warm shelving and a matching cue instead of pointing at a row of bottles; the cool blue chiller opens toward the shopper. The clerk's bubble sits above the uniform, not to the right of the till. At 640 × 360 the aisle hides the traveller's feet only when behind it, and the exit cue sits below the traveller on the mat. Checkout was also compared at desktop and simulated wide-phone sizes, not on a physical phone.
