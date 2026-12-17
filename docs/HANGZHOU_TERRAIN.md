# Chapter 4: from canal lane to tea hills

Hangzhou is a five-room walk between the canal-road and foothills moped rides.
After the Suzhou passport incident the player does **not** arrive at the unused
Hangzhou station. That design study remains outside the campaign. All five
walking rooms can also be opened separately from Scene Preview.

## Geography and play

- **Guesthouse lane.** Three independently walkable stone crossings join two
  lived-in banks. Follow the paired lanterns across the Donghe. The spatial
  reference is the [Wuliu neighbourhood and its three Doufu bridges](https://jrsh.hangzhou.com.cn/content/2026-10/03/content_9328045.html).
  The shopfronts, homes and guesthouse are fictional, not addresses.
- **Guesthouse.** Walk either covered gallery around a planted water court,
  visit the breakfast counter and family, or take the far door. The fade
  represents travelling to West Lake, not two adjacent real-world buildings.
- **West Lake.** An optional guide meets the player beside the water and
  waits for them on the way to the pavilion. The 水 offer is not a toll.
  This is a compressed interpretation of [West Lake's shoreline, planted banks
  and causeways](https://whc.unesco.org/en/list/1334/). The playable crossing
  is not a surveyed copy of a particular causeway. The east-bank [Jixian
  Pavilion](https://hznews.hangzhou.com.cn/chengshi/content/2021-09/03/content_8045793_0.htm)
  remains an editable, orthographically viewed model on its original footing.
- **Longjing.** A second travel cut takes the player west, into tea country.
  Two pairs of staggered stairs cross three contour paths. Climb either side
  or switch sides midway to reach the pickers, trays and higher tasting room.
  The terraces are inspired by [Shifeng and the Shili Langdang approach](https://ori.hangzhou.com.cn/ornews/content/2023-03/06/content_8485185.htm)
  and the [Longjing growing area](https://www.ehangzhou.gov.cn/2018-08/15/c_271788.htm).
  The exact paths and shop are fictional. Real growers describe spreading
  leaves on bamboo trays in the shade, not roasting them outdoors.
- **Tasting room.** Walk among sorting baskets, fresh-leaf trays, tea tins
  and tasting tables. The tea master asks only about words already introduced
  before departure for Huangshan. The two road scenes are short travel
  transitions, not literal road maps or cycling directions.

The doorway cue over a plum-blossom inlay marks an open return path. Each native previous marker
can only return to its immediate predecessor; the moped legs are not rewound.
On a return trip the player reappears by the right doorway. Existing room
saves use the original room ID and the safe arrival marker. No new save
schema or orphan rail dependency.

## Lessons

One optional blue encounter per room reuses the original residents. The lane
models a bridge location, the daughter contrasts 我妈妈 with 我的妈妈, the
photographer describes a boat, the grower names the tea and the server models
a complete drink order. New vocabulary is introduced before a sentence;
players can use either family phrasing. Reopening a completed exchange does
not award credit again. Other unimplemented dialogue drafts remain dormant.
Existing white facts, Mei's guided walk and the tea checkpoint are separate.

## Editing

Open the room in `scenes/chapter_04_hangzhou/`. The saved room owns its
`NPCs`, `Objectives`, `SpawnPoints` and `Exits`. To move a person, move the
NPC and its child interaction bubble together; check the corresponding
objective marker. Change `Terrain` under `Environment` and the matching
`Collisions` and `Walkable` parts together. Fixtures are sorted by their base.
The host of the two road scenes lives in `scenes/shared/road_stops/`.

The new courtyard atlas has a 32-pixel, zero-gutter grid, nearest filtering,
opaque terrain and transparent fixtures. Every piece has a named source
rectangle in `assets/art/tilesets/hangzhou_courtyard.json`. The PNG is
original pixel work; no source photos or rendered characters are baked in.
`python tools/draw_hangzhou_courtyard.py` (Pillow) builds missing atlas files
and `python tools/build_hangzhou_spaces.py` authors missing saved scene
parts. Neither runs in the game. Supply `--replace` only to deliberately
repaint the generated files after checking manual editor edits.

West Lake keeps its existing native terrain and collision contours.
`Environment/District` adds the planted banks and moored skiff. The old
flat willows remain disabled so that two trees do not occupy one footprint.
The live model in `assets/models/hangzhou/west_lake_pavilion.tscn` has a
single camera in `parts/west_lake_landmarks_3d.tscn`. The rendering surface
is offset above the sort origin at the landing. Moving the sort origin
must not shift the projected jetty from `Environment/JixianLanding`.

## Checks and visual review

Run from the imported project with Godot 4.8. Each test uses a fresh profile.

```sh
for mode in tap keys stick; do
  PUDONG_TEST=1 HANGZHOU_CONTROL=$mode XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/hangzhou_journey.gd
done
for test in hangzhou_terrain west_lake_guide west_lake_pavilion scene_preview moped_campaign; do
  PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/$test.gd
done
# On a live display, not --headless:
out=$(mktemp -d)
PUDONG_TEST=1 SHOTS=$out XDG_DATA_HOME=$(mktemp -d) godot --rendering-method gl_compatibility --audio-driver Dummy --script tests/hangzhou_views.gd
```

The route test uses the movement solver, simulated keyboard actions, joystick
touch events or native click paths. It checks 41 NPC approaches, five optional
exchanges, all three bridges and four hillside stairways, return trips, save
restoration and the lodge handoff. The independent image test holds the
character at 25 fixed points at both 640×360 and 844×390. It is not physical
phone testing. Compare the same script on the parent commit for matched
views. The review caught a skiff drawn on paving, the grower path near a
tree, a screen hiding a vendor, duplicated trees, and competing lantern
pairs. The final checks place the boat on water, keep the doorways clear,
allow NPCs to be approached and reserve the lantern pair for the inn.
