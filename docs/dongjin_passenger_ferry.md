# Dongjin passenger ferry

**Route:** East Jinling Road → Dongchang Road, across the Huangpu facing Lujiazui. The [Shanghai transport guide](https://english.shanghai.gov.cn/en-Transportation/20250910/65267b72530645bdacc119d56380d363.html) identifies the Dongjin as a daytime pedestrian ferry. [Hongkou district’s description of the Dongjin fleet](https://www.shhk.gov.cn/xwzx/002002/20090929/d1b464dc-771f-4aeb-8c41-b6c6b69a7f26.html) documents two passenger levels and a viewing deck. The design is a game-scale interpretation of that passenger experience, not a survey or a replica of a specific vessel. No external photographs are bundled.

## Visual review and decisions

| Stop | What regressed in the released redesign | Decision in this pass |
| --- | --- | --- |
| Departing pier | The added shelter and rectangular grate sat in front of a second pavilion. A floating English label competed with the actual sign, and the ticket officer overlapped the kiosk. | One sheltered boarding throat, flanked by rails; reader clear of the officer, name on the fascia. The existing editable ferry is moored behind the shelter, partially in frame at near-bank scale. Its fixed berth view renders once. |
| Lower saloon | Flat grey-green walls and speckled floor shared one value range. Pairs of isolated seats looked like monitors, while the stairs ended against a flat wall. | Reinstate the old cabin’s warm wood and long views in *new*, editable materials and fixtures. Sea-green jointed seat cushions, a reader using the existing character art, soft window light, ivory deckhead and an open stair throat make the passenger room readable at native size. |
| Upper deck | A bare slab, isolated fittings and the little stair head read as a section of pavement. Earlier attempts also put the aft benches outside the player’s usable depth range. | Weathered boards rather than cabin-coloured boards, steel rail, shelter over the descending stairs, seated-height benches, rescue rings and a passenger facing the skyline. Seat feet anchor native Y-sorting; the traveller and suitcase can pass behind and in front. |
| Crossing / balcony | The promenade strip was magnified 1.76–1.9×. The hull and river lost their share of the frame, and the straight close-up rail cut through the buildings. | Reuse the original broadside composition and the actual ferry mesh. Grade the old painted skyline toward warm daylight rather than abruptly changing to night; sample it once into a 752×376 indexed matte that pans at native pixel scale. Hold the moving boat for about 3 seconds. Cut to a separate, identifiable passenger-height look over the water: a corner rail recedes out of frame, leaving the skyline visible from base to spire. No fixed player hand or body. |
| Arrival | The room name floated over the skyline; nothing at the spawn communicated stepping off a ferry. | The public landing now has its own shore-side shelter with 东昌路渡口 on the fascia. The existing plaza, NPCs and route continue beyond it. |

## Story, assets and verification

The saloon commuter and upper-deck passenger remain optional blue conversations: recall 茶 and 票 only if previously studied. Neither gates the crew or the crossing. Keep the editable lower/upper rooms, the existing 3D ship and normal story IDs. The crossing may be watched or skipped.

The shore-to-ship route uses both real Dongjin terminals: the East Jinling Road pier on Puxi and the Dongchang Road pier on Pudong. Extend the existing covered East Jinling gangway into a 3-by-4-cell grating platform so the current boarding target is on the visible deck. At Dongchang, keep the landing inside the existing Lujiazui plaza scene and give it a matching 6-by-3-cell walkable deck with a 2-by-3-cell grating threshold, the same canopy and ticket machine. The arrival spawn stays on this floor, so the player walks off the landing into the plaza rather than appearing beyond the station. Both use the existing `dongjin_passenger.tres` 32 px atlas; the cabin, city streets and crossing remain the established scenes.

The municipal transport guide identifies the Dongjin Line as a daytime pedestrian route between East Jinling Road Ferry Pier and Dongchang Road Ferry Pier. A November 2026 Shanghai government article reports self-service ticket stations at both piers, with a separate screen for schedules and riverside route information. Layout references: [Shanghai transport guide](https://english.shanghai.gov.cn/en-Individuals-Transportation-PublicTransport/20260813/474fc35ff5a54d51aeeb68b2cb981088.html) and [Shanghai ticket-station report](https://english.shanghai.gov.cn/en-Latest-WhatsNew/20261120/9bc15216333f460ea070fdc0720c8724.html).

The dedicated room/fixture recipe is `python tools/recipes/dongjin_passenger_spaces.py`. The atlas is forty native 32 px cells, without margins or gutters. The deck/cabin light, furniture, passengers and steps remain distinct scene elements rather than a flattened background. The two shores and crossing composition are independently editable. Original scenic pixels are in `assets/art/backgrounds/dongjin_pudong.png`; the derived daylight cinematic does not replace the entire Bund panorama.

To reproduce the route check, use a new temporary `XDG_DATA_HOME`, `PUDONG_TEST=1`, an existing `OUT` directory, and a rendered Godot window:

- `godot --rendering-method gl_compatibility --script res://tests/dongjin_passengers.gd`: route to the pier, known-word recalls, both sides of a bench, both stairs, full crossing, arrival/save checkpoint at 640×360.
- `PHONE_VIEW=1 godot --rendering-method gl_compatibility --script res://tests/dongjin_passengers.gd`: unknown-word branch and touch skip at 844×390. This is a simulated phone-sized window, not physical device testing.
- The X11 capture saves actual window pixels as `window-*.png`. Compare boarding with the same feet position; the two rooms at spawn; the hull at ~1.65 s; the lookout *after* the dissolve rather than while the screen is dark; and the same disembarkation checkpoint. Also inspect the traveller in front of and behind a bench.
- Adjacent regression suites: `native_locations`, `bund_city`, `shanghai_models`, `waterways`, `npc_dialogue_tracking`. Check logs for engine assertions, not just the exit status.

The shared interaction symbols are owned by the separate UI pass; their appearance is not part of this ferry review.
