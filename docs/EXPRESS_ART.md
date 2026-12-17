# Hongqiao–Suzhou: the Fuxing express

The playable train is a **side cutaway of three connected spaces**: a Car 04 second-class seating bay, the end vestibule, and a Car 05 buffet with a small seating area. It is an adaptation, not a drawing establishing a particular trainset or exact consist on the Shanghai–Suzhou route.

## What the references actually informed

- [China Railway 12306 carriage diagrams](https://www.12306.cn/index/view/station/train_intro.html): use the CR400AF diagrams to distinguish the 3+2 second-class rows and central aisle, end doors and WC from the catering zone. Seven visible rows compress the distance between playable stops; this is not an entire 75-seat car in miniature.
- [Onboard photograph of CR400AF-2187 Car 8 second-class rows (N509FZ)](https://commons.wikimedia.org/wiki/File:Car_8_second_class_seat_rows_on_CR400AF-2187_(20240403121933).jpg): broad upholstered back, small pale headrest cover, fixed base, overhead racks and windows. The seat design should read at the avatar's native size; it does not need a movable 3D chair.
- [Onboard Fuxing dining-car photograph, China Train Guide](https://www.chinatrainguide.com/train/images/fuxing-train-dining-car.jpg) and [China Railway onboard food guidance](https://kyfw.12306.cn/otn/gonggao/dining.html): a compact service counter, chilled food display and equipment integrated into cabinetry, rather than a detached restaurant. The references informed materials, proportions and use, not traced or redistributed pixels.

## Constructing/editing the kit

Run `python tools/art/express_coach.py` with Pillow. The three original AI-generated material/prop studies in `assets/art/props/express_coach/source` are input art, not screenshots of this game. The generated kit crops them, limits palettes, reconstructs alpha masks, and pairs them with hand-authored native-pixel shadows, deck tiles, trimmed edges, counters and thresholds. The source directory is excluded from Godot import. Preserve nearest-neighbour filtering.

- Keep the seat's cushion and frame **behind** the actual custom avatar; only the armrest cutout belongs above the seated avatar. No seated outfit is baked into a chair. Near rows and fixed furniture have explicitly separate layers.
- Don't paste a static view into the window art. Open alpha apertures reveal the existing continuous moving Shanghai–Suzhou panorama. Horizontally adjoining display strips must stay aligned so a bridge can move behind more than one window.
- Keep the WC pocket, sliding leaf, and suitcase separate. Removing the player's bag must visibly clear the shelf, stay cleared on reentry, and not remove other passengers' luggage.
- In the buffet, the server belongs **between** the galley and its counter. Feet should be hidden by the counter, not drawn over its front. The service signs need enough space not to collide with one another or the HUD.

## Visual release test

Use `tests/express_coach_walk.gd` with a fresh temporary save, a real Godot renderer and a capture prefix. Check both 640×360 keyboard and 844×390 simulated touch. Capture boarding/walking, seated, both sides of each gangway, WC closed/open, dining service, after suitcase collection, and arrival. Compare at native size. State separately whether a physical phone was tested; automation is not a substitute for that test or for judging the rendered result.
