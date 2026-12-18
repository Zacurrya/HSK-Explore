# Hongqiao–Suzhou: the Fuxing coach

The existing Hongqiao ticket is for **coach 03**, seat **06D**. Walk down the actual platform, board through its door, find the D seat on the aisle of the two-seat bank, and get up whenever you like. Continue through the end vestibule to the buffet; return, take your orange suitcase from the rack and use the platform door for the original Suzhou arrival. This is not the airport Maglev.

## Plan and rails

The [12306 CR400AF plan](https://www.12306.cn/index/images/seatmap/seat01.jpg), [seat numbering](https://www.12306.cn/index/images/seatmap/seatinfo01.jpg) and [Qi & Zhou's CR400AF floor plan, figure 2](https://doi.org/10.1016/j.eng.2020.01.004) inform the 3+2 rows, gangway proportions and service spaces. The game shows seven rows, numbered 03–09, facing the same direction along a vertical aisle. The vestibule combines a sliding WC, a luggage rack and the exterior door. Beyond it is a compressed passage to the café in coach 05: the game does not imply that coaches 03 and 05 are adjacent on a real consist.

The player-sized seating, end doors and buffet remain editable scenes with collisions. Seat base → avatar lap and actual head/clothes → armrests is the seated draw order. On board, the space outside the cabin is deliberately blank on both sides. Don't paint a train flank, parapet, rails or landscape into that void. Stand at the buffet window and choose **Look out** to see the original moving Jiangnan panorama inside a window aperture. The exterior station cinematics are independent.

## What the woman asks

At a window table a mother stays with her settled daughter and asks whether you can collect their order. The daughter wants bread; Mum wants water. Each gives her own short Mandarin order using an existing complete synthesized recording. At the buffet the player must report the daughter's order in the third person, then recall Mum's. A wrong answer gets the existing shared reminder and another try; no tray appears until both are correct. Return to the actual window table to deliver it. An underprepared player can help in English without receiving credit for any unlearned Mandarin. Older saves and independent food/drink orders remain supported. The original bridge lesson and Suzhou transfer still occur.

## Verification

Run Godot with a new temporary XDG_DATA_HOME, PUDONG_TEST=1 and --script tests/express_coach_walk.gd. PHONE_VIEW=1 exercises screen touches at 844×390; the default is keyboard at 640×360. Set COACH_FIXTURE=assisted to check the underprepared profile; set SNAP to an existing directory plus trailing slash for actual frames. The fixture seeds earlier learning and starts on the real Hongqiao platform, not at the destination; it is not a whole-campaign or physical-phone test. tests/express_window.gd checks the connected panorama; tests/hsr_station_arrivals.gd separately checks natural and skipped station cinematic handoffs.
