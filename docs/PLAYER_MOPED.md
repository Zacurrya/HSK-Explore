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
