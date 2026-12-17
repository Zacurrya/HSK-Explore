# Suzhou bridge escape

The reveal is a native scene, `scenes/chapter_03_suzhou/bridge_escape_cinematic.tscn`. Edit the camera push anchor, canal plate, two portrait crops and near bridge rail there. The canal plate and two-cel transparent atlas are original hand-painted-style pixel assets generated from the game's Suzhou palette and existing Lin Tao costume references; the playable Lin Tao and Wumen Bridge scenes are unchanged.

The first beat frames Lin Tao directly. The existing rotor foley starts offscreen; after a 0.62 s auditory lead he appears in black and gold. Nearest-neighbor UV displacement moves the loose hair and trailing fabric separately from his face. The stone rail occludes the portrait crop, and the small camera push keeps the cards and frame readable. The last authored rotor narration is no longer skipped. The original wide ladder pickup, salute, farewell plate, final departure, replay and completion paths remain.

Run the branch-specific test with a clean save:

```sh
PUDONG_TEST=1 TAO_AUDIO=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --script tests/suzhou_bridge_cinematic.gd
```

The audio option samples PCM from the isolated rotor bus while the portrait is still in the calm pose. The native viewport uses 640×360; the scene is also framed and visually checked at 844×390 with mobile fractional canvas scaling.
