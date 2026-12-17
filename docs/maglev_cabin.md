# S08 · The window seat

After boarding at Pudong, the player sits in the aisle seat beside a mum and her daughter. An optional 4.4-second window cutaway at Chuansha leads into the girl counting the passing lights, 真快！ and recall of 快. An attendant comes down the aisle. The mum helps unpack 您要水吗？ and gives the player a supported alternative, 面包. Water, bread and a polite refusal all lead to the Longyang arrival platform. Choosing what you want is personal and ungraded. The separate reply card checks whether you can carry that intent out in Mandarin. It plays the attendant’s question and each option, but shows no English gloss until feedback. A first unassisted attempt is scored once, a miss gets a short prompt and retry, and asking for help first is unscored. The bread hint and order never grant either 面包 or 包. The shop still introduces 面包; baggage is 行李.

## What is real and what is staged

- [Shanghai’s transport guide](https://english.shanghai.gov.cn/en-Transportation/20240102/44f499a17b324b25996f2d58fcbf5f23.html) identifies the Pudong–Longyang journey and its 300 km/h maximum. The display depicts the train at speed, not a simulation of acceleration.
- The [standard-class seating photograph](https://theraillife.wordpress.com/2018/07/08/a-tram-a-maglev-and-frustration/) and [Pudong–Longyang photo walkthrough](https://jamesinchina.com/guides/shanghai-maglev-pudong-t2-longyang-road.html) inform the three seats each side of the aisle, blue-green upholstery and speed display. The scene shows a single bank of rows facing the same way, not the full coach.
- The trolley and conversations are fiction for practice, not a claim of catering on the short Maglev service. The [standard carriage video](https://commons.wikimedia.org/wiki/File:Transrapid_Shanghai_maglev_train_ride.webm) and [interior photograph](https://commons.wikimedia.org/wiki/File:2009_Shanghai_Maglev_interior.jpg) inform the light moulded walls, shallow overhead racks and end door with an independent display. The overhead cabin does not show the glass: the player only sees through it in the separately framed cutaway. All new art is original. Characters use the shared traveller layers.

## Chuansha and Longyang

- The camera looks south across Yingbin Expressway on the westbound approach through Pudong; roadside scenery travels east, left across this window. At 121.653° E, [the Maglev line](https://www.openstreetmap.org/way/230069187) is north of [the S1 carriageway](https://www.openstreetmap.org/way/71976172), so the road belongs on this side. [The city planning report for Chuansha](https://hd.ghzyj.sh.gov.cn/gtjdoc/dzkc/wxpg/pgbg/dty/202311/P020231101588605871347.pdf#page=7) places the Maglev and Yingbin corridor there. [Construction photographs of the Chuansha bridge crossing](https://app.xinhuanet.com/news/article.html?articleId=9e10cea0cbbaa59d073a44767ec6307b) and [the guideway study’s route map](https://lajss.org/index.php/LAJSS/article/download/309/292/1018#page=2) confirm the alignment. The dusk view is original pixel art inspired by this corridor, not a photographic reproduction of a single frame or a view of the Bund. The window’s reflection and furniture are fixed without a pictured player.
- [The real Longyang arrival platform](https://commons.wikimedia.org/wiki/File:Shanghai_Transrapid_Longyang-platform1.jpg) confirms the alighting side and curved canopy. The [photograph of a train pulling in](https://commons.wikimedia.org/wiki/File:Shanghai_Maglev_Train_Arriving_Longyang_Road_Station_(Feb_2026).jpg) informed the stepped approach. The edited Transrapid uses the same individual 3D cars as airport departure, without compressing the arrival door to fit all five cars. Its car-two sill aligns to a saved docking marker; the door opens after the train stops. The player walks to the exit stairs, then traverses the existing exterior connection to buy a Line 2 ticket.
- New saves remember the platform or transfer under the same S09 checkpoint. An older S09 save with no arrival sub-location still resumes in the ticket hall. There is no extra reader on the platform.


## Editing

Open `scenes/chapter_01_arrival/maglev_cabin.tscn` in 2D. The 32 px carpet, seats, props, sightlines and position markers are saved nodes. Moving a passenger moves that seat and its accessories together. Move the `SpawnPoints/PlayerSeat` marker with the player if changing seat. `FromVestibule`, `ServeRow` and `ContinueDownAisle` control the trolley. The cutaway layers and their end positions are editable in `maglev_chuansha_window.tscn`. The arrival platform, edge collision, car-two dock, landing and exit are nodes in `maglev_longyang_platform.tscn`. Rebuild the authored arrival assets only with `python3 tools/build_maglev_arrival.py --replace`.

The normal native-location generator does not write this scene. Use `python3 tools/build_maglev_cabin.py --replace` with Pillow **only** when deliberately rebuilding its art, tileset and layout from source. This overwrites manual edits. Reimport in Godot afterwards.

## Reproduction

Use an isolated save per run. The cabin test boards the correct car, checks the actual passenger sheet, typed recall, a moving trolley plus immediate advance, a moved service stop, automatic/early cutaway dismissal, fixed window frame and two differently paced layers, disjoint reply buttons with playable audio, wrong/right/hint handling, a single first-attempt score, branch props, the in-motion and skip arrivals, thresholds, physical footsteps, keyboard edge blocking, touch routing to the stairs, transfer, and resumed old and new saves.

```sh
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/maglev_cabin.gd
```

For real rendered frames, run on a display without `--headless`, set `SNAP` to an existing directory ending in a slash. Set `PHONE_VIEW=1` for an 844×390 simulated landscape viewport instead of 640×360. Compare the child, offer, mum, choice and all handoffs. The first rendering exposed an overlap between the three long answer buttons. The test now checks each button’s actual rectangle and clicks its centre, not just its callback.

Also run `tests/pudong_journey.gd` normally and with `CUSTOM=1`, plus `tests/arrival_vocabulary_pacing.gd`, `tests/rolling_stock.gd`, `tests/line_two_arrival.gd` and `tests/native_locations.gd`.
