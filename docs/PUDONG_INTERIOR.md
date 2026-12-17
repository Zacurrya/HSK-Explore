# Pudong arrivals interior pass

This pass preserves the existing terminal art, travellers, staff sprites and lesson IDs. The [Shanghai Airport passenger maps](https://www.shairport.com/enpd/jichang/index.html) and the [airport’s published arrival-area facility improvements](https://www.shanghaiairport.com/ensh/xwg/info_itemid_42547.html) informed the terminal facilities and signage. These are deliberately compressed, game-specific rooms, not a survey of a particular gate or a guide to navigating the real airport.

## First-run path

Jet bridge → moving walkway → self-service drinking water → signed Arrivals door → T2 arrivals guide (M) → escalator, lift or stairs, all to the same 2F landing → documents marshal → passport queue → bag information and claim → green customs channel → rail link. The T2 duty-free view and baggage-agent stop remain in the existing story chain after the passport floors. There is no gallery/immigration choice, no false restroom target and no alternate choice of passport route. The gallery remains an independent authored location, not a detour offered to a new player.

- The visible stainless cabinet, red/blue taps and English station sign identify a facility, not a speaking staff member. The interaction point is an editable child marker of that object; its prompt appears in the HUD. The lesson still teaches 水, 热 and 冷 before the hot/cold selection. The real staff member with the bottle follow-up is the T2 arrivals guide.
- Arrival foot traffic is layered between the animated moving walkway tread and its front glass. Editor-owned actors retain their original art and waypoints, but the walkthrough paints them once at their actual foot depth.
- The vertical escalator has native 3D rubber rails, colored glass, posts, comb plate and end casing, around the original animated step tiles. Foreground pedestrians keep the main walkways clear of its landing. The escalator's authored tunnel marker defines the latter part of the transfer animation; the lift and stairs still reach their corresponding existing spawn points on 2F.
- The mesh scenes are under `assets/models/pudong`, with a small isolated subviewport in each map fixture. `tools/build_pudong_interior_fixtures.gd` is an explicit authoring script, not gameplay code. It never overwrites fixtures without `-- --replace`.

## Verification

With a fresh temp user-data directory, run `PUDONG_TEST=1 godot --headless --script tests/pudong_interior.gd` and `PUDONG_TEST=1 godot --headless --script tests/pudong_t2.gd`. The first drives the terminal threshold, uses touch and mouse targets at the cabinet and door, checks the old restroom marker is inactive, takes the three water recalls through the existing cards, and checks the required arrivals guide. The second walks the guide path and all three connectors to the proper 2F handoff, continues to the next station target and checks the duty-free passage.

Actual Godot desktop and simulated landscape-mobile comparisons were inspected for the dispenser, walkway, M approach and lift/stair signs, transfer and 2F landing. Additional gameplay images cover the welcome guide, documents marshal, passport queue, information desk, baggage belts, duty-free aisle and rail link. The unmodified full journey regression on the development base is blocked before flight by unrelated missing pronunciation clips, starting at 认识. The fixes do not supply or bypass missing voice assets.
