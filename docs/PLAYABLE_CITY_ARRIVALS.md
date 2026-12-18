# Arriving by moped

Finishing or skipping a film is not a parking action. On a first campaign crossing, both routes put the rider on the same road. The player pulls into the marked bay, gets off with the regular contextual action, then walks into town before meeting the original objective. Parking or talking to someone on the way awards no learning credit.

| Source and existing travel | First playable arrival | Entering on foot |
|---|---|---|
| Suzhou repair yard; dawn recap and canal road | Donghe canal landing | Follow the handrail and lanterns into the existing guesthouse lane. |
| Longjing tea shop; chapter recap and westbound road | Tangkou foothill lane | Leave the bike below the steps and climb towards the lodge. |
| Huangshan summit; recap, river descent and rainy shelter | Kiln workers’ entrance | Collect the same moped after the rain, ride to the kiln street, park, then pass the unloading cart and enter the market. Its original courtyard film now runs at the entrance, not at the shelter. |
| Jingdezhen kiln; recap and river road | Existing Wuchang riverfront | Stop at the actual cycle rack, walk over to the taxi, then take the district ride. Returning by taxi leaves the traveller at the car on foot. |
| Yellow Crane Tower; road summary and First Bridge ride | Forest Park south approach | Park outside, ask the hiker or walk past the trail map into the original forest gate. |
| Tianmen; final phone call and explicit onward ride | Liziba riverside approach | Park in the roadside bay, descend the opening in the retaining wall, then follow the rail east into the west edge of the existing viewing plaza. No moped or cycle lane on the stairs. |

These are compressed, fictional connecting streets. They follow the already referenced physical settings rather than claiming that any particular curb, inn, parked vehicle or storefront exists: [Donghe and Wuliu](HANGZHOU_TERRAIN.md), [Huangshan access and foothill walks](HUANGSHAN_TERRAIN.md), [Taoxichuan industrial pottery district](JINGDEZHEN_MAPS.md), [Wuhan travel](WUHAN_GEOGRAPHY.md), [Forest Park south entrance](ZHANGJIAJIE.md), [Liziba and the hillside](CHONGQING_LIZIBA_RAIL.md). Shanghai’s existing metro, coach, ferry, Maglev and Suzhou station boarding scenes remain independent. Returning to a previously unlocked late chapter still uses its existing save rather than repeating a first arrival.

The kiln entrance is fictional, inspired by the workshops and courts of [Taoxichuan, documented by the project architects](https://davidchipperfield.com/projects/cultural-district-jingdezhen). The gate, props and materials are original image-generated pixel masters, not photographs or traced branding. The pavement is authored as a modular tile set; the gate, header, furniture and vehicle remain independently editable.

## Implementation and regression

Each new entrance is an editable 1024×480 native scene with a road, paving, vehicle and pedestrian markers and collisions. The other destinations reuse their local authored kits. Jingdezhen's loading lane instead has an original cutout brick gatehouse, bowl handcart, greenware shelf, drying trestle and 32-pixel paving, masonry, drainage, curb and parking tiles. The physical doorway is clear between blocking jambs; the same sill cuts into the destination courtyard, and the parked moped remains outside on return. No runtime map stamping. `tools/author_city_arrivals.py NEW_STAGING_DIRECTORY` creates a *new* staged set and never replaces the checked-in scenes. The physical approach and parked checkpoints hold no learning state. Chapter 8/9 progress is not marked active before walking through the entrance.

`tests/city_arrivals.gd` exercises the six crossings with actual movement and contextual actions from seeded preceding stages, including both late-chapter parked restores. With `PUDONG_TEST=1` and a fresh `XDG_DATA_HOME`, use Godot Compatibility and an optional absolute `ARRIVAL_SHOTS` folder for native captures; `PHONE_VIEW=1` uses 844×390, screen-tap movement and the on-screen action. The bridge test covers the same playable arrival via either normal completion (`BRIDGE_AUTOPLAY=1`) or Skip. The onward campaign test starts from a completed Wuhan checkpoint and traverses the mountain, rail and curriculum route; it is not a fresh New Game run.
