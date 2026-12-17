# Shanghai: the block outside River Hotel

This is a fictional hotel on a compressed Huangpu-inspired block. The pale
stone frontage, stone-framed brick entrance and ground-floor shops draw on
[Nanchang Road and Joffre Terrace](https://english.shanghai.gov.cn/en-CultureHeritage/20250725/93ec733f2c7348dabd94a45fc394ecc5.html),
[Huangpu's restored shikumen lanes](https://english.shanghai.gov.cn/en-CityTour/20250325/a0b2498d73b74b658da4f279ee3d3684.html)
and [Huaihai Road's plane trees and older facades](https://english.shanghai.gov.cn/en-SpecialtyShoppingAreas/20260302/9759e03487194de9aef38d681d997e24.html).
The café sits inside a recessed stone gate; the lane visible behind its
counter is not a new playable exit. It is not a surveyed map of Shanghai.

`hotel_exterior.tscn` and `night_street.tscn` share
`parts/hotel_street_district.tscn`. Building and tree instances are editable
meshes under each viewport's World node, with reusable source scenes in
`assets/art/models/shanghai/hotel_street/`. The orthographic building pass
shares coordinates with the native paving. A second, normally disabled
pass displays only trees that need to overlap the player; it instances
the same mesh resources. Keep each tree's two positions, authored
collision footprint and ground grille together if moving one.

`python3 tools/build_hotel_street.py` (Pillow) explicitly rebuilds
the staging and meshes. The game does not run this code. The 32 px,
zero-gutter pavement source provides four variants for each of these
strips: grey paving, tactile paving, cycle lane, kerb and carriageway.
There are no changes to the 7-Eleven interior, day-cycle route, walking
width, tree collision footprint, lesson IDs, story doors or NPC positions.
The bicycle visual now scrolls with its existing world interaction point.

## Review

Run `PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/hotel_street.gd`.
The smoke test exercises the original street's camera limits, trunk clearance, each seam,
paid bicycle mount/dismount and the real shop, street and hotel transitions.

Matched in-game rainy views use the same traveller state at native 640×360:
(312,260) taxi arrival, (476,278) hotel/rentals, (652,245) west seam,
(1042,245) café/stone-gate shop, (1290,281) east seam, (1665,247) 7-Eleven,
and (864,295) riding. Landscape 844×390 checks use fractional canvas scaling
at the hotel, café and shop. These are cloud-rendered Godot views, not
on-device performance measurements.
