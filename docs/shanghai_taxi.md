# Shanghai taxi presentation

The East Nanjing Road pickup, occupied sedan, driver dialogue and hotel departure now share editable 3D taxi/driver models. The sedan uses a fictional turquoise fleet scheme and a demonstration plate. The driver sits on the left, faces the road and holds the steering wheel. The cabin model includes an actual seat back/headrest; only its lower edge blends into the original painted dashboard. The Bund side-window shot and rain-clipped windshield plate are preserved.

## Gameplay and editing

- `scenes/chapter_01_arrival/taxi_presentation.tscn` contains separate exterior and rear-seat cameras. The native 3D meshes can be edited independently of the saved viewpoints. The pickup finishes at the original 4.1-second point; the hotel taxi still waits three seconds before pulling away. Cabin vocabulary, the hotel spawn and its next objective are unchanged.
- The optional second ride appears **after** the existing Dongchang Road dialogue. Walk leaves you on foot. Taxi pans the actual east-bank scene as the cab moves along the paved lower-edge pullout toward the plaza. It takes you to the existing tower approach, not to the ticket desk or past the tower lesson. Skip reaches the same marked drop-off. No money or ticket is taken; the ferry, metro, cycleway and moped routes are unaffected.
- Move the daytime pickup and destination through `Objectives/TaxiPickup` and `SpawnPoints/TaxiDropOff` in `day_lujiazui.tscn`. The [municipal citywalk route](https://english.shanghai.gov.cn/en-FAQs-StudyinShanghai/20251124/9f1658ae899240d19c52784bddfed782.html) links the ferry landing, Lujiazui and the tower; the playable block and short ride are compressed.

## Rebuild and test

```sh
blender -b --factory-startup -P tools/build_shanghai_taxi.py -- /path/to/fresh-output
# Review the two models, then replace their GLBs in assets/art/vehicles/.
godot --headless --import
PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless -s tests/shanghai_taxi.gd
```

The matched desktop and simulated wide-phone renders show the driver through the side glazing and behind the cabin seat, without covering the lesson or moving its controls. The route check exercises the real curb gate, the hotel spawn and departure, and daytime Walk, Ride and Skip. Set `TAXI_CAPTURE` to an existing folder on a real display to save the Godot frames.
