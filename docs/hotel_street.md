# Shanghai: the block outside River Hotel

This is a fictional hotel on a compressed Huangpu-inspired block. The pale
stone frontage, stone-framed brick entrance and ground-floor shops draw on
[Nanchang Road and Joffre Terrace](https://english.shanghai.gov.cn/en-CultureHeritage/20250725/93ec733f2c7348dabd94a45fc394ecc5.html),
[Huangpu's restored shikumen lanes](https://english.shanghai.gov.cn/en-CityTour/20250325/a0b2498d73b74b658da4f279ee3d3684.html)
and [Huaihai Road's plane trees and older facades](https://english.shanghai.gov.cn/en-SpecialtyShoppingAreas/20260302/9759e03487194de9aef38d681d997e24.html).
The separate cycle lane and its break at the side street follow Shanghai's
[guidance on cycling and pedestrian crossings](https://english.shanghai.gov.cn/en-LocalRules/20241219/e9e354426f6b4c9e97fc368ad1be5251.html).
This is not a surveyed street. The aperture between the hotel and the noodle
shop is an alley mouth across the path, not an additional travel exit.

## Scene and controls

The taxi drop-off and first-night walk share
`scenes/chapter_02_shanghai/parts/hotel_street_district.tscn`. This scene has
no live meshes, 3D camera, 3D viewport or render-to-sprite storefronts.
The taxi keeps its starting frame. The night walk follows the traveller
down by up to 88 px as they approach the cycle strip, exposing two lanes
of moving traffic. The road is scenic: keep wheels and feet on the safe
side of the kerb. Keyboard, joystick and tap-to-walk share the same
footprints; obstructed taps use the existing 8 px walk grid. The zebra
crossing is walkable and the dashed cycle strip crosses the alley mouth.

- `Architecture`: eleven native-size, independently movable Sprite2Ds from
  `hotel_street_fronts.png`. Plaques are children of each shop. Preserve
  the hotel and convenience-store entrances at x=320 and x=1680.
- `Paving`: 32 px zero-margin, zero-spacing TileMapLayer. Four variants
  each for walkway, tactile strip, cycle lane, kerb and road. `WetMarkings`
  adds only site-specific paint, grilles, light pools and reflections.
- `Road`: original 2D Shanghai vehicles, each with a beam and wet reflection;
  use signed speeds, negative for the far lane. Traffic wraps off camera.
- `PaintedTrees`: ten existing tree sprites and matching trunk footprints.
  Move the corresponding grille and foot box with a tree. The normally
  idle, 2D-only foreground canvas carries only the trees actually in front
  of the traveller. The existing rain animation draws last.
- The seven residents, parked bicycles, store interior, recall words and
  save format are unchanged. The orange guest bubble uses the passerby's
  actual foot point; interaction stays at the approach point on the pavement.

`python3 tools/build_hotel_street.py` (Pillow) writes the original raster
sources offline. Only pass `--write-scene` to deliberately restore the
authored example placements; the default preserves editor changes.

## Review

After importing, run:
```sh
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless -s tests/hotel_street.gd
```
Use a fresh save directory per run. On a graphical display, omit
`--headless`, set `NIGHT_CAPTURE` to an existing absolute directory and
use `--resolution 640x360` or `PHONE_VIEW=1` with `--resolution 844x390`.
The latter is simulated landscape touch, not a physical phone test.

The test checks the painted block and tree depth, trunk collision, two-way
detours across the alley, scrolled taps, rental payment, mounting, parking,
both doors, the automatic passerby stop and 五块 reply, lift, corridor and
room 1708's first-night save flag. `tests/seven_eleven.gd` separately
covers the full bread, water and cashier interaction.

Check the eight matched shots for discontinuities across the street seams,
curb/tyre clearance, plaque and bubble legibility, visible doors and canopy
overlap: arrival, west, crossing, café, east, ride, shop and recall.
