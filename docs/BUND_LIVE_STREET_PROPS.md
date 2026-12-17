# Editable 3D street props on the Bund

The vehicles, trees and globe lamps along the landward Bund now use original native Godot meshes. The existing street layout, protected cycle lane, crossings, facades, ground collision shapes, river panorama and NPC anchors remain 2D and unchanged. The vehicles are staged local scenery, not new moving traffic or hazards.

- The teal single-deck bus has a roof climate pod, doors, separate windows and inset wheel hubs. Red cabs have a roof sign and molded cabin; the pearl saloon uses its own enamel and trim.
- The plane tree includes a cast tree grate, mottled segmented bark, branch geometry and independently faceted green crowns. The streetlamp has a tapered post, a raised socket, curved supporting arms and five opal globes.
- References: [Shanghai municipal guide to the Bund](https://english.shanghai.gov.cn/en-ScenicSpots/20231205/584672cc6d044eabb5f7f6fc9049a19f.html) locates the riverfront along East Zhongshan No. 1 Road; [a photograph of East Zhongshan Road at the Bund](https://commons.wikimedia.org/wiki/File:East_Zhongshan_1st_Road_and_the_Bund.jpg) informs the roadway setting; [Shanghai's guide to city plane trees](https://english.shanghai.gov.cn/en-CityTour/20240422/f4c5f9d652c94b22bbcd391be2f73a4e.html) informs the street planting. These are original, stylized models, not exact copies of vehicles, bus liveries, lamp fixtures, or surveyed tree locations. No references are bundled as textures.

## Authoring and verification

Open the five independent scenes in `assets/models/shanghai/bund/` to edit geometry and materials. `scenes/chapter_02_shanghai/parts/bund_live_props.tscn` holds a single transparent 1920 × 680 viewport, fixed orthographic camera, shared lighting and all 27 placements. It receives no player input. The fixed 3D scene is rendered at native resolution on load and retained for scrolling, with no repeated 3D passes while walking. At scene scale it is composited nearest-neighbour, behind the journey character renderer.

The native scene instances and transforms are the source of truth. `tools/recipes/bund_live_props.json` records their original world-pixel anchors and headings so explicit editors can rebuild the projection. The editor-generated city source recipe instances the shared 3D part once. Neither generator runs automatically; both refuse to overwrite existing resources unless explicitly passed `-- --replace`.

```sh
godot --headless --script tools/build_bund_live_props.gd
godot --headless --script tools/build_bund_live_layer.gd
godot --headless --script tests/bund_live_props.gd
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/bund_city.gd
```

Visual acceptance uses real 640 × 360 gameplay frames at the Fuzhou crossing and the adjacent sidewalk, with camera and player position matched to the established level.
