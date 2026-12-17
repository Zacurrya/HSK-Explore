# The historic blocks in 3D

The four landward buildings keep the original pixel-art elevations, positions and street silhouettes. Their masonry, cornices, roof steps, portals, recessed glazing, and return walls are now actual geometry. The Metropole has the stepped vertical massing, the mansion has a smooth bowed bay, and the red-brick book arcade has individually modelled shop canopies. Pixel materials retain the original tile-side palette and lit windows.

These are stylised, playable façades. They are not scale documentation of entire buildings or traversable interiors. The [Shanghai heritage office’s Fuzhou/Jiangxi and Hankou references](https://english.shanghai.gov.cn/en-CultureHeritage/20250801/e239e090258a4420a8506557f9c17d9a.html) describe the intersection’s curved corners, the Metropole’s stepped Art Deco exterior, and the Municipal Council site. [Shanghai’s Fuzhou Road bookshop guide](https://english.shanghai.gov.cn/en-BookstoresLibraries/20240905/a6a7873538d340b9b5c1f57de4c60cab.html) informs the composed bookstore block; it is not a claim that each illustrated shop is a specific business.

## Edit or rebuild

- Open `scenes/chapter_02_shanghai/parts/bund_architecture.tscn` directly in Godot's 3D editor to move the four independent instances. Their GLBs also open in Blender with the included materials and named geometry groups. Source elevations are unchanged in `assets/art/props/bund_city/`.
- The single orthographic view lives in `parts/bund_facades.tscn`. It views the 1920-pixel block at 24 px/metre and uses modest yaw as the camera scrolls. It renders only when its band is visible and its view changes. The imported meshes are not painted onto four individual TextureRects.
- The existing walk blockers and feet/objective anchors are in `bund_city.tscn`, separate from the 3D art. No ferry, NPC, road, cycleway, tree or panorama positioning changed in the façade pass.
- To rebuild, run `python3 tools/build_bund_facades.py /path/to/fresh-output` with Pillow. The tool writes standard GLBs with embedded, nearest-sampled PNG materials and refuses to overwrite existing files. Review before replacing files under `assets/art/props/bund_facades/`; preserve the import sidecars with embedded images and LOD disabled.

```sh
godot --headless --import
godot --headless -s tests/bund_facades.gd
PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless -s tests/bund_city.gd
```

The first oblique Godot captures exposed noisy interruptions across glazing and small ledges in the awnings. The final models replace those with full recessed bays, a smooth mansion bow and continuous projecting awning planes. In-game comparisons at character height check the original masonry colours, entrances, building bases and adjacent assets. Separate oblique model views show the returns and roof volumes.
