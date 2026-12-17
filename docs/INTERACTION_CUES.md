# World interaction cues

A small, gold four-point glint with a second spark means **use, inspect or learn**.
A mint, open doorway with a lit step means **take this route**. Shape, not just
colour, distinguishes the two. Speech bubbles are for people. The opening guide
uses the exact two textures seen in play.

Use [InteractionCues](../scripts/journey/interaction_cues.gd). Draw at native
resolution, centred on the authored marker, with nearest filtering. For new
non-person objectives add the stable source ID to `INTERACTABLES` if the
interaction is an object, or use the path default for entrances. Never parse
the objective copy. Never bake a marker into the tile or prop below it. Keep
the original foot target, approach, hit area and dialogue priority separate.
The cue yields to the traveller if their silhouettes intersect. A cue must not
reveal an unavailable choice or advance progress.

- **Campaign and Scene Preview:** the same Journey renderer handles active
  goals, ticket machines, readers, Maglev doors, taxis, dining areas,
  lockers, district paths and eligible return gates. A filled bottle changes
  the glint to the onward doorway. A bag glint tracks the moving case, not a
  new moving walk target. The two Longyang connectors appear after payment.
  A shared vocabulary anchor still exposes its word in the editor; it never
  shows a person's dots. The legacy shop marker named `Chevron` stores only a
  coordinate. It is not artwork.
- **Zhangjiajie:** each interactive destination keeps its saved `Beacon`.
  Exits and the climb shortcut use doorways; overlooks, photography and the
  call use glints. Lift construction markers and rest bays are not beacons.
  The ridge trip remains gated by the photo.
- **Chongqing:** rail entrances, street exits, fixtures and the river lookout
  use the same two textures. On the district road use the travelling compass
  instead of covering distant signed streets with doorway icons. An inn or a
  table that is not available must not show a cue.
- Leave actual road markings, conveyor directions, transit signage, the
  bicycle and boat steering lessons, menu/history arrows, the moving moped
  compass and narrative speech bubbles alone. They are **not** exit targets.

## Verify

`godot --headless --script tools/build_interaction_cues.gd` rebuilds the two
tiny original pixel sprites. Import in the editor before testing. Run
`PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/interaction_cues.gd`.
Use a fresh data folder for every test. Run the relevant chapter traversal
and interaction tests as well. For visual review capture matched 640×360 and
844×390 frames of an object, an occupied doorway, an available return and
both standalone previews. Check that letters, heads and sills remain clear.
