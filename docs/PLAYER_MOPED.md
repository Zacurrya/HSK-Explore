# Player electric moped

The road scenes use the selected Traveller, not a fixed rider. The original
standing sheet is untouched. On first mount the renderer keeps its four
directional heads, jacket, bag and blink, samples sleeve and skin colours
and composes the bent-limb, helmet and vehicle layers once per appearance.
Walking, rental bikes, ambient riders and the save schema are independent.

## Atlas contract

- Native 64×72 cells, columns down, left, up, right. Local (32,69) is the
  original movement and depth anchor, just below the tyres. The ground
  shadow belongs to the vehicle; don't add a pedestrian shadow too.
- `assets/art/vehicles/electric_moped.png`: four wheel phases. For a parked
  right-facing bike, use `Rect2(192,0,64,72)` at native scale. The rider is
  separate; this cell needs no other layer.
- `assets/art/characters/body/moped_rider.png`: rolling, then stopped. The
  foreground includes grips, the front cowl and the edges of the saddle.
  The stopped pose plants one boot; rolling poses use the footboard.
- Edit the pixel patterns in `tools/build_player_moped.gd`. Regenerate with
  `godot --headless --script tools/build_player_moped.gd -- --write`, then
  import in Godot. Keep the five dye colours reserved.

## Regression checks

Use a separate, empty user directory per run. From the imported project:

```sh
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/player_moped.gd
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/moped_campaign.gd
for view in 0 1; do
  capture=$(mktemp -d)
  echo "$capture"
  PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) PHONE_VIEW=$view MOPED_CAPTURE="$capture" \
    godot --rendering-method gl_compatibility --audio-driver Dummy --script tests/player_moped.gd
done
```

Godot 4.8 review against dbc3258: matched 640×360 gameplay and simulated
844×390 phone captures at the same zoom. Reviewed 40 poses per size (default
and a ponytail/glasses/backpack custom appearance, four facings, four rolling
phases plus a stop). The former standing legs covered the scooter and the
hands hung below the grips. The new hips stay on the saddle, hands meet
the bars, and the tyres turn without shifting the contact line. The planted
boot clears the back wheel on both profiles. Keyboard and virtual-stick
start/stop, a legacy four-field appearance restored on the road, all four
road entries, and returning on foot passed. The separate campaign test
checks the loan, follows the first ride, then validates paths, interactions,
checkpoints and save state through Wuhan. No physical phone was used.

## Post-passport chapter rides

Chapter 3 closes on the first borrowed ride. The next three titles follow
the last checkpoint and any optional exit recall, **before** the next
playable road. At Yellow Crane Tower the bridge shot is a memory of riding
into Wuhan; Continue returns to the tower, not a new chapter. This does not
replace the Chapter 1 result panel, change scores or award words.

The original 640×360 end titles live under
`scenes/shared/road_stops/cinematics/`. Edit the base scene for composition,
its four inherited scenes for route plates, and `assets/data/shared/dialogue.json` (record `table/road_recaps`)
for journal entries. Separate horizon, near-bank, guardrail and verge strips
travel at different whole-pixel speeds. Only the two closest strips repeat.
The rider uses `PlayerMoped.compose` with the current saved Traveller.
Rebuild the original layers manually with
`godot --headless --script tools/build_moped_postcards.gd -- --write`, then
`godot --headless --editor --import --quit`. Do not regenerate the vehicle.

These are compressed regional illustrations, not routes on a real road map:

- [Suzhou canal and bridge](https://english.suzhou.gov.cn/szsenglish/sz4ajjq/201911/39c24a78b929414cb00a80f1ec75865f.shtml): willow branches, white walls and dark tile by first light.
- [Hangzhou tea country](https://www.ehangzhou.gov.cn/2020-10/12/c_275033.htm): rolling rows of Longjing tea, pickers and a narrow farm lane.
- [Mount Huangshan](https://whc.unesco.org/en/list/547/): granite ridges, pines and a sea of cloud.
- [Jingdezhen industrial heritage](https://www.jdz.gov.cn/zwgk/zfgb/2024n/d12q/szfwj/t1008043.shtml): Taoxichuan-inspired brick workshops and chimneys at sundown.
- [Wuhan Yangtze River Bridge](https://english.wuhan.gov.cn/travel/tourist4attractions4an4incomplete4list/202110/t20211026_1819226.shtml): a twin-deck silhouette and city lights on water.

Skip to recap, Escape or early confirm settles the picture without leaving
the title. Once legible, Continue, E or accept finishes; absent input the
last frame holds. Quitting midway restores that readable frame from
`road_recaps.pending`; the first acknowledgement is saved with the arrival.
The word line counts distinct successful WordBook place records in this
chapter, **not** all introduced words or a first-attempt grade. It disappears
with no evidence. Run each test against a separate empty save:

```sh
for t in road_recaps moped_campaign story_continuity; do
  PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script "tests/$t.gd"
done
```
