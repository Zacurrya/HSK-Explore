# Shanghai Metro Line 10

## What is playable

- East Nanjing Road: the paid Line 2 transfer remains distinct from the public ticket hall. The paid route walks from a green Line 2 stairfoot past an original ceramic street relief to the lilac Line 10 stair, without tapping a second fare reader. The public route still uses its existing machine and entry reader. Both reach the same westbound screen-door platform marked for Yuyuan and Hongqiao.
- Yuyuan Garden: the original in-car lesson now lets you off at a warm-stone Line 10 platform. Take the signed stair to the exit hall, tap the original reader and follow Exit 3 / Fuyou Road toward the old city. This is the Line 10 approach, not a depiction of the separate Line 14 platform.
- Hongqiao Railway Station: the original train arrives at a wider, cooler underground Line 10 platform. Go upstairs to the west station's B1 metro exit. Tap out before the public-side waiting area and follow the 2F departures sign. The existing ID checkpoint and high-speed rail arrival film remain.

These are condensed game layouts, not station floor plans. The same Line 10 lilac signage, glass screen-door language, tactile paving and floor cues tie the rooms together. Stair geometry decorates the 2D walking plane; it does not change player physics. Both original in-car scenes, train assets, fare-state readers and all lesson beats are retained. Platform screen doors are closed architectural scenery; the existing interaction at the indicated doors changes to the authored on-board scene.

## References and adaptations

- [Shanghai: public transport in and around East Nanjing Road](https://english.shanghai.gov.cn/en-EasyShanghai/20240726/03e801d21cbf4b12b5cbf898fd71f05e.html) identifies Lines 2 and 10.
- [Built Heritage station field research](https://link.springer.com/article/10.1186/s43238-021-00024-y), Fig. 9, documents the Line 10 artwork representing the street above. The game's relief is a new original illustration, not a reproduction.
- [Shanghai: Yu Garden](https://english.shanghai.gov.cn/en-ScenicSpots/20231205/dc76893b94c248d195eaf7f4d44c6597.html) lists Lines 10 and 14; [the station guide](https://www.ditietong.cn/en/cities/shanghai/stations/yuyuan-garden/guide) maps Exit 3 to Henan South Road and Fuyou Road. Stone and lattice materials are game design choices.
- [Shanghai: Hongqiao station](https://english.shanghai.gov.cn/en-PressRelease/20250124/6d287af57da74cd4a3d6734e4eba6072.html) identifies Metro Lines 2, 10 and 17; [the rail station guide](https://english.shanghai.gov.cn/en-TravelServices/20240513/2f4c60d4aee24cbc8b4c9b074ff9e5e8.html) separates B1 arrivals/transport connections from 2F departures. The board displays illustrative rather than real departure times.

## Editing and checks

The seven parts under `scenes/chapter_02_shanghai/parts/line10_*` each contain one orthographic SubViewport and editable 3D geometry. Edit mesh positions, distances and materials there. Explicit `TileMapLayer` nodes, authored navigation/entrance/exit anchors and bilingual-capable labels are in each room scene. Floors require the shared Shanghai Metro Finishes TileSet. There are no runtime layout generators and no render-per-prop textures. The optional Python authoring sources `tools/build_line10_stations.py` and `tools/layout_line10_stations.py` describe provenance, and the generated files are checked in.

Use an isolated save directory for travel tests:

```sh
PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --script res://tests/line10_passenger_route.gd
PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --script res://tests/metro_gates.gd
PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --script res://tests/shanghai_station_passenger_flow.gd
```

The targeted route check uses real player motion, native pathfinding, both paid-to-concourse arrivals, gate invariants and reset, and the existing HSR film. Visual checks use actual Godot Compatibility output at 640×360 and an 844×390 landscape phone-shaped window, not a physical phone benchmark.
