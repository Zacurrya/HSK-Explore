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
  On the first outward trip an optional-to-watch painted shot looks west
  from Hubin One Park; skipping or finishing it reaches the same landing.
- **West Lake.** An optional guide meets the player beside the water and
  waits for them on the way to the pavilion. The 水 offer is not a toll.
  The [West Lake Museum](https://www.westlakemuseum.com/index.php/bwggk/bwgjj-en.html)
  describes a lake roughly 2.8 km east–west and 3.3 km north–south. The
  [UNESCO map](https://whc.unesco.org/en/list/1334/maps/) places urban
  Hangzhou on the east and the hills across the water. We compress walking
  distances, not the expanse of that view. Reach the water down the park
  promenade, then take a low stone jetty to the six-column, double-eaved
  Jixian Pavilion. This is **not an island**: the
  [reconstruction account](https://hznews.hangzhou.com.cn/chengshi/content/2013-03/09/content_4639109.htm)
  places the platform out in the lake and connects it to shore.
  The inset park crossing and exact paving pattern are artistic compressions.
  The lateral shore remains behind the main jetty; a second broad stone shelf
  seen in the first gameplay version has been removed. See the [lakeside side view](https://tuchong.com/3712573/139740357/)
  and [Hangzhou’s One Park description](https://www.hzzx.gov.cn/cshz/content/2022-03/06/content_8190801_0.htm).
  [Hangzhou's summer lotus photographs](https://eng.hangzhou.gov.cn/col/col811217/art/2026/art_c0ec5a9502aa4c4c9a5972e2427595f0.html)
  inform the planted shallows, not the entire surface of the lake.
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
not award credit again. Six conversations from the disconnected station study now have a single
playable home. The three blue conversations retain the original authored
IDs (no duplicate flashcard, save flag, lesson or required written turn):

| Station conversation | Where to find it now |
| --- | --- |
| Volunteer: here / over there | Park at Donghe; visit the volunteer between the bay and the canal. Mark where you are on the map. The vehicle model plays only if 车 is known. |
| Clerk: looking for someone / knowing an answer | Show the off-duty clerk in the guesthouse gallery the tea stamp. 知道 refers to knowing who stamped it, not personally knowing the man. |
| Map seller: which way? | Ask the wholesaler on the middle terrace at Longjing about two ways uphill. The original destination question is reused if 哪儿 is known. |
| Weekend visitor | The visitor by the boats at West Lake has one afternoon before the train home. |
| Commuter and baggage traveller | Two different guests in the guesthouse have just arrived: one finally got a seat; the other managed to forget an umbrella. |

The three white conversations keep their old completion IDs but never award a
grade. The existing bridge-location and guest-destination lessons still serve
their original roles. Speaking to none of these six changes the moped route,
the required resident order, the written ledger, or the tea checkpoint.
Other unimplemented dialogue drafts remain dormant.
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
The art-only `tools/draw_hangzhou_courtyard.py` (Pillow) creates the courtyard texture, atlas index and TileSet; it does not assemble game rooms.

Edit the saved 1,664×768 West Lake layout in `west_lake_walk.tscn` and its
native `parts/west_lake_terrain.tscn`, `jixian_banks.tscn`,
`jixian_walkable.tscn` and `jixian_collisions.tscn` sub-scenes. The open
water is a repeated original ripple image with a separate native depth gradient;
the promenade and jetty have independently editable geometry and stone finishes.
Do not regenerate these scenes. Restore missing parts from Git.
`tools/draw_hubin_fittings.py` creates only its scenery atlas.
`Environment/District` holds the individual bankside fixtures, boats and
benches. The six-post pavilion remains a live ortho model in
`parts/west_lake_landmarks_3d.tscn`; its front columns are about 102
native pixels apart (art calibration against the traveller, not a surveying
claim). The camera, viewport and vertical offsets are coupled: the rendered
toe must join the stone paving at `Environment/JixianLanding`, and must not
be clipped by the viewport. Its reflection samples that same model.
The 672×378 first-arrival painting is separate from the existing menu art;
only the east-bank approach plays it. Reentry/load/preview does not award
a word, restart the film or change a lesson.

## Checks and visual review

Run from the imported project with Godot 4.8. Each test uses a fresh profile.

```sh
for mode in tap keys stick; do
  PUDONG_TEST=1 HANGZHOU_CONTROL=$mode XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/hangzhou_journey.gd
done
for test in hangzhou_terrain west_lake_guide west_lake_pavilion jixian_lake_approach scene_preview moped_campaign; do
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
