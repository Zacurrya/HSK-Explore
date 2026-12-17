# Shanghai Metro station sets

The Longyang Road Line 2 platform and East Nanjing Road exit previously reused the same strip of Pudong terminal artwork. The new sections are original, compressed architectural interpretations, not measured reproductions.

- **Longyang Road:** the [Shanghai government airport guide](https://english.shanghai.gov.cn/en-Individuals-Transportation-PublicTransport/20260813/7366238930024ac8b22e5adf82217bd8.html) identifies the Maglev connection here. The [Longyang Road Line 2 station photograph](https://commons.wikimedia.org/wiki/File:The_Line_2_Platform_of_Longyang_Road_Station_in_Shanghai_2025.jpg) anchors the screen-door rhythm, glazing and metal piers. The set uses cool metal and glass with a green wayfinding band and leaves the existing path to the platform stairs clear.
- **East Nanjing Road:** the [municipal Metro map](https://english.shanghai.gov.cn/en-Latest-WhatsNew/20240924/b625d488216241f78f743cd87a40df0c.html) distinguishes the Line 2 / Line 10 interchange from Longyang Road. The [East Nanjing Road concourse](https://commons.wikimedia.org/wiki/File:The_Line_2_Concourse_of_East_Nanjing_Road_Station_in_Shanghai_2025.jpg) anchors the stone finish and restrained wayfinding. Its retained exit sign sits above a recessed staircase instead of an airport door.

The mesh parts are editable in the two saved `scenes/chapter_01_arrival/parts/` scenes. Each uses one isolated nearest-filtered orthographic viewport behind the native 2D floor, signage, travellers, ticket reader and interactions. No 3D collisions or runtime layout generation. To recreate the original mesh sets intentionally, run `python3 tools/build_shanghai_metro_architecture.py`; the checked-in scene instances and editor recipes are authoritative for placement.

Verification: `godot --headless --script tests/shanghai_metro_architecture.gd`. Visually checked each saved scene from its native 640×360 camera against the 503cc31 revision using Godot Compatibility rendering.
