# Pudong T2: post-immigration mezzanine

This is the playable `S03 → balcony → claim` link, not the earlier choice of M-to-2F stairs, lift or escalator. The player emerges onto the upper landing after passport control, descends behind the front glass, then continues right through the existing arrivals shops en route to baggage reclaim. Both levels continue offscreen indoors, in front of the uninterrupted curtain wall. Walk left from the mezzanine to return to the already-cleared passport hall, or left from the shopping concourse to revisit the lower landing. The shared avatar, passport and written lesson state are not replaced. No new chapter gate was added.

## What informed the artwork

- [T2 atrium and ceiling, Hunter Douglas](https://ap.hunterdouglas.asia/cn/en/project-details.php?id=113265) and [their illustrated linear-ceiling brochure, page 4](https://assets.hunterdouglasarchitectural.com/documents/ceilings/metalsystems/Final_-_HDCW518-7_LinearBrochure713_R4.pdf#page=4): warm soffit, branching ribs, steel supports and the cool curtain wall.
- [Markus Bahlmann’s Pudong T2 photograph](https://www.flickr.com/photos/cnmark/51983405526/) and the [2023 T2 interior photograph](https://commons.wikimedia.org/wiki/File:20230720_Interior_of_Terminal_2_of_Shanghai_Pudong_International_Airport.jpg): interior scale and relationship of traveller, handrail and glazing.
- [PVG apron photographs](https://www.spotterguide.net/planespotting/asia/china/shanghai-pudong-pvg-zspd/) inform the parked aircraft/airbridge sightline in place of a downtown skyline. [Air China’s passenger guide](https://m.airchina.com.cn/c/invoke/bdgl/sha@pgzhcn) and [the existing route notes](pudong_t2.md) describe the broader journey. This side elevation compresses the geography; it is not a surveyed reconstruction of a particular escalator. No reference photos were copied into the artwork.

## Authoring and movement

Open `scenes/chapter_01_arrival/day_balcony.tscn`. The airfield is an original illustrated background only. The soffits, posts, walkable slabs, bilingual directions, trolley, native T2 tiled floor, stair machine and foreground guard are separate editable elements. `Footpath` defines the incline and level landings. Keyboard/joystick follows it in either direction; screen taps project onto the same bounded axis. The selected traveller renders above the moving treads and beneath the near transparent balustrade.

The three normalized original art plates are stored under `assets/source/pudong_mezzanine/` (excluded from Godot imports). To regenerate into **new staging paths**, with Python and Pillow:

    python3 tools/recipes/pudong_mezzanine_art.py assets/source/pudong_mezzanine /tmp/new-mezzanine-art
    python3 tools/recipes/build_pudong_mezzanine.py /tmp/new-mezzanine-room.tscn

Neither command replaces anything already in the project. The first render exposed multiple problems: identical dark passage mouths, visible supports crowding the handrail, not enough ceiling to identify the architecture, and a diagonal steel deck that looked like a ramp. The upper sign is attached to the slab fascia instead of hiding behind the shared top-left objective card. The final version removes both vestibule façades. Programme signs point along the floor and are mounted in the physical space; the window does not become a door. Thinner mullions and four phases of distinct treads preserve a readable incline and leave the apron visible.

## Reproducible check

With the project imported, a display available, a fresh disposable save, and an existing output directory:

    PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) MEZZ_SHOTS=/tmp/mezz-shots godot --rendering-method gl_compatibility --audio-driver Dummy --script res://tests/pudong_mezzanine_walk.gd
    PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) PHONE_VIEW=1 MEZZ_SHOTS=/tmp/mezz-shots godot --rendering-method gl_compatibility --audio-driver Dummy --script res://tests/pudong_mezzanine_walk.gd

The fixture verifies that passport clearance is required, seeds only the completed conversation and then plays the actual threshold crossings on keyboard or simulated touch. It tests both round trips, checks that backtracking does not replay the passport exercise or change the save checkpoint, and verifies that the original 人 lesson still appears once when eligible. No transition itself uses E or a confirmation. The fixture also checks avatar, layer order and feet against the incline. Screenshots at upper, middle and lower positions are rendered at 640×360 and 844×390; there is no physical-phone test. The dedicated T2 transfer regression and native-location loader complement these runs rather than stand in for a full campaign.
