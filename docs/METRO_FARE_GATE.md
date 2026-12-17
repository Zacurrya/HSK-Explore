# Shanghai Metro fare gate

The five passenger readers (Longyang Road, East Nanjing Road, the Line 10 entry and exit rooms, and Hongqiao B1) now compose the same stainless gate hardware, with an angled reader, folding barrier leaves and closed/open status lights, in one live orthographic view each. See [Shanghai's metro boarding guide](https://english.shanghai.gov.cn/en-Individuals-Transportation-PublicTransport/20260813/f257d5c373db4da3a8bde717b9f46b27.html) for the actual gate and ticket options. The model is a compressed gameplay representation, not a specific equipment make or exact gate layout.

Edit `scenes/shared/fare_gate_kit.tscn` directly. Its static meshes were produced by the optional deterministic `tools/build_fare_gate_kit.py`; the asset never needs regeneration at gameplay startup. `MetroGate` still governs the authored Tap, Pad, LaneStart and LaneEnd anchors, checks the current gate state and holds the crossing closed while the leaves swing. The model script only presents that state. It does not mount a second physics system, create interactions or write save data.

`PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --script tests/metro_gates.gd` walks through the actual metro ticket and Hongqiao transfer sequence. In addition, the closed and open states were inspected in matched 640 × 360 actual Godot gameplay captures at the same player position.
