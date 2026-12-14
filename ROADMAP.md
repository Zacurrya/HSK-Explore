# HSK Explore roadmap

[Opening cinematics](assets/art/ui/previews/opening.jpg) · [Arrivals and Suzhou updates](assets/art/ui/previews/arrivals_suzhou.jpg) · [Airport screenshots](assets/art/ui/previews/pudong.png) · [Hotel, metro and waterfront screenshots](assets/art/ui/previews/hotel_metro.png) · [Hotel and onward journey](assets/art/ui/previews/journey.png) · [Content and artwork guide](assets/README.md#where-to-edit-a-lesson)

## Playable route

| Chapter | Journey | Language in context |
| --- | --- | --- |
| 1 · Arrival | Pudong gate → moving walkway → water and optional gallery → arrivals guide → document hall → immigration → mezzanine → baggage services → information → reclaim → customs → Maglev → Shanghai hotel | Refill a bottle, prepare a passport, locate bags, count them with 个, ask about a ticket with 张 and recognise a fare in 块 |
| 2 · Shanghai | Room 1708 → landline or early exit → reception → convenience store → return to bed → dream → breakfast → East Nanjing Road → Line 10 → Yu Garden → Bund → Hongqiao | Recall food and drinks, build compound words, tell a passer-by where you’re going with 去 and describe what’s happening with 正在 |
| 3 · Canals at Dusk | Depart Shanghai Hongqiao on a high-speed train → Suzhou → Pingjiang Road bridge → meet Lin Tao → Shuangta Market or the garden loop | Read the destination, remember the landmark and introduce a friend |

The first glimpse of Suzhou is a dream. The player wakes in Shanghai. Chapter 3 starts aboard the departing train. After meeting Tao, follow the canal to Shuangta Market or the garden and loop back to the bridge. See the [Suzhou layout](SUZHOU.md).

The airport follows the [Pudong international arrivals sequence](https://www.travelchinaguide.com/cityguides/shanghai/pudong-airport.htm). Immigration precedes bags and customs, with a separate transfer to rail. The gallery and desks are fictional. The hotel takes inspiration from the [Shanghai EDITION’s public areas on several floors](https://www.editionhotels.com/shanghai/restaurants-and-bars/). Floor 5 breakfast, the guest corridor and the street route are game locations. Both maps compress distances and omit real-world intermediate steps.

## Next pass

1. **Playability and continuity.** Walk every route without test shortcuts, including wrong answers, skipping the phone, leaving and returning, loading old saves and interrupting a review. Save the exact intermediate airport room and position. Check keyboard, controller, touch, pathfinding around barriers, moving walkway entry, step alignment and both landings.
2. **Vocabulary pacing.** Audit all older conversations, app tutorials and optional encounters against the three-word limit, counting unseen components. Split long exchanges across physical stops. Add useful word parts beyond the current examples, with alternate senses for ambiguous characters. Review the Mandarin, glosses, tone changes, synthesized clips and old hard-coded labels with a native speaker.
3. **Spaced recall.** Current reviews use fixed due intervals and delayed retries by answer count. Recall Guy offers missed items at room exits on the main route. Review the remaining lesson checks and app prompts, test multi-day scheduling and add more sentence practice.
4. **Airport and city art.** Replace the remaining code-drawn fixtures and flat wall sections with modular raster art. Add varied crowds, an accessible alternative to the escalator, a second baggage service interaction and more distinct signs. Give each shop an individual interior, add hotel common areas and lift controls, and finish the older UI, signage, sprite and audio consistency pass. Check the riding pose in every direction.
5. **Travel depth.** Give Hongqiao its own departure hall and platform, expand the transfer and model the ride from Suzhou Station to Pingjiang Road. Verify routes, fares and geography before treating them as travel guidance. Carry the same wallet and receipts across transport and shops as described in [the budget plan](TRAVEL_BUDGET.md).
6. **Next story beats.** Tao takes the player to his neighbourhood noodle shop. Reuse 面条, order a bowl, ask for chopsticks, then share the bill. The next morning, collect a rental bike for a canal ride, meet his family and hear the story behind his grandfather’s ferry photograph. Plan the next city together.

## Regression checks

Import using Godot 4.7 first. Use a new directory for each run to protect player saves.

```sh
godot --headless --editor --import
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/pudong_journey.gd
CUSTOM=1 PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/pudong_journey.gd
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/travel_apps.gd
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/jiangnan.gd
```

The tests drive the game and place the traveller at some objectives. On a rendered display, set `SNAP` for Jiangnan or `TRAVEL_SNAP` for the phone and gallery to an absolute filename prefix. Inspect captures at 640 × 360 and 1920 × 1080. Check for clipped text, unlabelled doors, hidden targets, NPC overlaps and scenery cutting across window frames.
