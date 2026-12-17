# Hongqiao–Suzhou express: CR400AF interior

## Rail references and what the game compresses

- Follow the [China Railway 12306 CR400AF seating plan](https://www.12306.cn/index/images/seatmap/seat01.jpg) and [numbering diagram](https://www.12306.cn/index/images/seatmap/seatinfo01.jpg). The baseline is the original eight-car CR400AF, not an extended formation and not the Shanghai airport Maglev. More detail: [Qi & Zhou, Fig. 2, CR400AF floor plan](https://doi.org/10.1016/j.eng.2020.01.004).
- **Car 04:** second class. Each visible bay is A/B/C, central passage, D/F. All seats are set for the same direction of travel. The full car has 75 seats; seven complete banks are portrayed to retain adult avatar scale and reasonable walking time.
- **Car 04 end:** wide gangway corridor, recessed external saloon/boarding door, a sliding lavatory door, large luggage shelving. These are plan-inspired fixtures, compressed into one room, not a centimetre-for-centimetre reconstruction or a claim that every CR400AF car end carries the same set.
- **Car 05:** the original eight-car plan has combined second-class seats and dining in car 05. Show the service-counter end, not a full sit-down restaurant. [China Railway 12306's dining FAQ](https://kyfw.12306.cn/otn/gonggao/dining.html) notes the dining location varies by formation and is usually near the train's centre.
- The dashed Jiangnan view samples one texture and preserves its time across the rooms. It evokes the transition from Hongqiao outskirts to low canals, villages and Suzhou; the exact surroundings are fictionalized. [Shanghai municipal travel guide to the Jiangsu rail corridor](https://english.shanghai.gov.cn/en-TravelAcrossChina/20250521/2cd76b748ca1433c98044118867371c5.html).

## Art direction and native authoring

- The player's seated hip anchor is `Interactions/SeatPose` in `day_express.tscn`. Move the D-seat base, armrest, pose and its aisle-side interaction marker together. Keep 64×96 avatar texel coordinates, derive the upper body from the selected player sheet, and bend trousers into a separate planted lower body. Draw back/cushion → character → nearest armrest. Foreground banks should occlude only what is physically between player and camera. No 3D or static avatar portraits.
- `assets/tilesets/express_car_tiles.tres` is a 32×32, zero-margin atlas shared by all three editor scenes: three vinyl variants, three anti-slip mat variants, and variant rows for the two edges. Doors, lavatory inset, luggage, counter, seats and armrests are separately editable Sprite2Ds. `python tools/art/express_coach.py` regenerates the original 1× fixture PNGs from source.
- The existing Fuxing arrival cinematics, region data and airport Maglev do not belong to this tile kit. Keep their resources unchanged.
- Optional vocabulary is recall here, not a new skill gate. Serve someone who knows the relevant words a counter bread/water exchange and a separate courtesy exchange. After pickup at the rack, the existing 桥 / optional 对不起 / 木 beats still precede getting off.

## Route and verification

`Hongqiao boarding → car 04 (sit at 06D / stand) ⇄ end vestibule ⇄ car 05 counter`. Return to the luggage rack, collect the suitcase, then use the external boarding door to disembark and start the ordinary Suzhou station segment. The platform door remains locked by the pickup objective until luggage is in hand. Coach position returns to the appropriate end after entering a neighboring room. Reloads preserve the vestibule and suitcase but never strand the avatar in the seated state. Scene previews use their separate profiles.

Run `tests/express_coach_walk.gd` with PUDONG_TEST=1 and a fresh XDG_DATA_HOME; PHONE_VIEW=1 exercises native screen events (no mouse emulation for navigation) and taps the Godot interaction button. Optional SNAP is an existing filename prefix. Review actual viewport captures of the seated player, open WC, suitcase and counter before release. `express_window.gd` and `hsr_station_arrivals.gd` independently check the panoramic strip and the existing station transfer cinematics.
