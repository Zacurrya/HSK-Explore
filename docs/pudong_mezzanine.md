# Pudong T2: post-immigration mezzanine

This is the playable `S03 → balcony → claim` link, not the earlier choice of M-to-2F stairs, lift or escalator. The player emerges onto the upper landing after passport control, descends behind the front glass, then leaves for the existing arrivals shops en route to baggage reclaim. The shared avatar, passport and written lesson state are not replaced. No new chapter gate was added.

## What informed the artwork

- [T2 atrium and ceiling, Hunter Douglas](https://ap.hunterdouglas.asia/cn/en/project-details.php?id=113265) and [their illustrated linear-ceiling brochure, page 4](https://assets.hunterdouglasarchitectural.com/documents/ceilings/metalsystems/Final_-_HDCW518-7_LinearBrochure713_R4.pdf#page=4): warm soffit, branching ribs, steel supports and the cool curtain wall.
- [Markus Bahlmann’s Pudong T2 photograph](https://www.flickr.com/photos/cnmark/51983405526/) and the [2023 T2 interior photograph](https://commons.wikimedia.org/wiki/File:20230720_Interior_of_Terminal_2_of_Shanghai_Pudong_International_Airport.jpg): interior scale and relationship of traveller, handrail and glazing.
- [PVG apron photographs](https://www.spotterguide.net/planespotting/asia/china/shanghai-pudong-pvg-zspd/) inform the parked aircraft/airbridge sightline in place of a downtown skyline. [Air China’s passenger guide](https://m.airchina.com.cn/c/invoke/bdgl/sha@pgzhcn) and [the existing route notes](pudong_t2.md) describe the broader journey. This side elevation compresses the geography; it is not a surveyed reconstruction of a particular escalator. No reference photos were copied into the artwork.

## Authoring and movement

Open `scenes/chapter_01_arrival/day_balcony.tscn`. The airfield is an original illustrated background only. The soffits, posts, walkable slabs, portals, bilingual sign text, trolley, native T2 tiled floor, stair machine and foreground guard are separate editable elements. `Footpath` defines the incline and level landings. Keyboard/joystick follows it in either direction; screen taps project onto the same bounded axis. The selected traveller renders above the moving treads and beneath the near transparent balustrade.

The three normalized original art plates are stored under `assets/source/pudong_mezzanine/` (excluded from Godot imports). To regenerate into **new staging paths**, with Python and Pillow:

    python3 tools/recipes/pudong_mezzanine_art.py assets/source/pudong_mezzanine /tmp/new-mezzanine-art
    python3 tools/recipes/build_pudong_mezzanine.py /tmp/new-mezzanine-room.tscn

Neither command replaces anything already in the project. The first render exposed multiple problems: identical dark passage mouths, visible supports crowding the handrail, not enough ceiling to identify the architecture, and a diagonal steel deck that looked like a ramp. The upper sign is attached to the slab fascia instead of hiding behind the shared top-left objective card. Revisions reveal the real duty-free storefront at the edge of a clear lower threshold, lighten and reposition mullions, expose more of the canopy and use four phases of distinct treads behind the nearer glass.

## Reproducible check

With the project imported, a display available, a fresh disposable save, and an existing output directory:

    PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) MEZZ_SHOTS=/tmp/mezz-shots godot --rendering-method gl_compatibility --audio-driver Dummy --script res://tests/pudong_mezzanine_walk.gd
    PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) PHONE_VIEW=1 MEZZ_SHOTS=/tmp/mezz-shots godot --rendering-method gl_compatibility --audio-driver Dummy --script res://tests/pudong_mezzanine_walk.gd

The fixture seeds the already-completed passport conversation, interacts with its actual exit, descends, reverses direction, walks past the retained 人 lesson on its lower landing and opens arrivals shops just by walking across the door. Eligible readers study 人 before the threshold; simulated previous study and missing spoken prerequisites each remove the interruption without granting any new credit. The door itself never asks for E or a confirmation. It checks the saved avatar, layer order and feet against the incline. Screenshots are rendered at upper, middle and lower positions at 640×360 and 844×390 with simulated touch; the second run is not a physical-phone test. The dedicated T2 transfer regression and native-location loader are complementary checks, not full-campaign evidence.
