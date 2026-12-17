# S08 · The window seat

After boarding at Pudong, the player sits in the aisle seat beside a mum and her daughter. Counting the passing lights leads to 真快！ and recall of 快. An attendant comes down the aisle. The mum helps unpack 您要水吗？ and gives the player a supported alternative, 面包. Water, bread and a polite refusal all lead to Longyang Road. Choosing what you want is personal and ungraded. The separate reply card checks whether you can carry that intent out in Mandarin. It plays the attendant’s question and each option, but shows no English gloss until feedback. A first unassisted attempt is scored once, a miss gets a short prompt and retry, and asking for help first is unscored. The bread hint and order never grant either 面包 or 包. The shop still introduces 面包; baggage is 行李.

## What is real and what is staged

- [Shanghai’s transport guide](https://english.shanghai.gov.cn/en-Transportation/20240102/44f499a17b324b25996f2d58fcbf5f23.html) identifies the Pudong–Longyang journey and its 300 km/h maximum. The display depicts the train at speed, not a simulation of acceleration.
- The [standard-class seating photograph](https://theraillife.wordpress.com/2018/07/08/a-tram-a-maglev-and-frustration/) and [Pudong–Longyang photo walkthrough](https://jamesinchina.com/guides/shanghai-maglev-pudong-t2-longyang-road.html) inform the three seats each side of the aisle, blue-green upholstery and speed display. The scene shows a single bank of rows facing the same way, not the full coach.
- The trolley and conversations are fiction for practice, not a claim of catering on the short Maglev service. The [standard carriage video](https://commons.wikimedia.org/wiki/File:Transrapid_Shanghai_maglev_train_ride.webm) and [interior photograph](https://commons.wikimedia.org/wiki/File:2009_Shanghai_Maglev_interior.jpg) inform the light moulded walls, shallow overhead racks and end door with an independent display. The side windows maintain a fixed slotted frame and glass highlights while the landscape moves. All new art is original. Characters use the shared traveller layers.

## Editing

Open `scenes/chapter_01_arrival/maglev_cabin.tscn` in 2D. The 32 px carpet, seats, props, sightlines and position markers are saved nodes. Moving a passenger moves that seat and its accessories together. Move the `SpawnPoints/PlayerSeat` marker with the player if changing seat. `FromVestibule`, `ServeRow` and `ContinueDownAisle` control the trolley. Six windows use independent offsets and opposite motion on each side.

The normal native-location generator does not write this scene. Use `python3 tools/build_maglev_cabin.py --replace` with Pillow **only** when deliberately rebuilding its art, tileset and layout from source. This overwrites manual edits. Reimport in Godot afterwards.

## Reproduction

Use an isolated save per run. The cabin test boards the correct car, checks the actual passenger sheet, typed recall, a moving trolley plus immediate advance, a moved service stop, fixed window trim with moving terrain on both sides (rendered run), disjoint reply buttons with playable audio, wrong/right/hint handling, a single first-attempt score, branch props, the metro handoff and an older custom save.

```sh
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/maglev_cabin.gd
```

For real rendered frames, run on a display without `--headless`, set `SNAP` to an existing directory ending in a slash. Set `PHONE_VIEW=1` for an 844×390 simulated landscape viewport instead of 640×360. Compare the child, offer, mum, choice and all handoffs. The first rendering exposed an overlap between the three long answer buttons. The test now checks each button’s actual rectangle and clicks its centre, not just its callback.

Also run `tests/pudong_journey.gd` normally and with `CUSTOM=1`, plus `tests/arrival_vocabulary_pacing.gd`, `tests/rolling_stock.gd`, `tests/line_two_arrival.gd` and `tests/native_locations.gd`.
