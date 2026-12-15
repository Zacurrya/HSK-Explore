# HSK Explore roadmap

[Opening cinematics](../assets/art/ui/previews/opening.jpg) · [Arrivals and Suzhou updates](../assets/art/ui/previews/arrivals_suzhou.jpg) · [Airport screenshots](../assets/art/ui/previews/pudong.png) · [Hotel, metro and waterfront screenshots](../assets/art/ui/previews/hotel_metro.png) · [Hotel and onward journey](../assets/art/ui/previews/journey.png) · [Content and artwork guide](../assets/README.md#where-to-edit-a-lesson)

## Playable route

| Chapter | Journey | Language in context |
| --- | --- | --- |
| 1 · Arrival | Pudong gate → moving walkway → water and optional gallery → arrivals guide → document hall → immigration → mezzanine → baggage services → information → reclaim → customs → Maglev → Shanghai hotel | Refill a bottle, prepare a passport, locate bags, count them with 个, ask about a ticket with 张 and recognise a fare in 块 |
| 2 · Shanghai | Room 1708 → landline or early exit → reception → convenience store → return to bed → dream → breakfast → East Nanjing Road → Line 10 → Yuyuan Bazaar → Yu Garden → Bund → Huangpu ferry → Lujiazui → Oriental Pearl Tower → Line 10 transfer → Hongqiao | Recall food and drinks, build compound words, tell a passer-by where you’re going with 去 and describe what’s happening with 正在 |
| 3 · Canals at Dusk | Depart Shanghai Hongqiao on a high-speed train → Suzhou Station lockers → walk or call a taxi → Pingjiang Road bridge → meet Lin Tao → market and garden in either order → canal ride → bridge finale | Order noodles, steer the boat, spot and count fish, and revisit Shanghai and Suzhou with Tao |

The first glimpse of Suzhou is a dream. The player wakes in Shanghai. Chapter 3 starts aboard the departing train. After meeting Tao, visit Shuangta Market and the lotus pond, then return to the bridge. The current escape unlocks a journey passport and a route diagram. The planned revision replaces it with a souvenir stamp book and chained Mandarin-only clues; the ultimate confrontation moves to Beijing's Forbidden City. See the planned continuation below. See the [Suzhou layout](SUZHOU.md).

The airport follows the [Pudong international arrivals sequence](https://www.travelchinaguide.com/cityguides/shanghai/pudong-airport.htm). Immigration precedes bags and customs, with a separate transfer to rail. The gallery and desks are fictional. The hotel takes inspiration from the [Shanghai EDITION’s public areas on several floors](https://www.editionhotels.com/shanghai/restaurants-and-bars/). Floor 5 breakfast, the guest corridor and the street route are game locations. Both maps compress distances and omit real-world intermediate steps.

The opening runs from the flight to the cabin and then `scenes/shared/journey.tscn`. Keep the night window through the initial announcement and finish the captain’s lesson before character selection. The foreigner queue stages two passengers before the player. Line 2 and both Line 10 trips use a machine, a ticket reader and an exit reader.

## Hongqiao and number recall

The [Hongqiao station guide](https://www.travelchinaguide.com/china-trains/shanghai-hongqiao-station.htm) and [departure hall photograph](https://www.travelchinaguide.com/images/photogallery/2012/hongqiao-railway-station.jpg) informed the B1 metro transfer, 2F waiting hall with paired gates and 1F platform. The game compresses the station to ten numbered gates on each side. Trains, times and bookings are fictional. [View the station and lessons](../assets/art/ui/previews/hongqiao.png).

A fresh main-route run through the first hotel night counted distinct graded locations in the word book. Four, five and 在 had none. 他, 她, 哪儿, 行李, 张, 块, 茶, 要 and 不是 each had one. This measures recorded practice opportunities, excluding ungraded dialogue and incidental use in sentence builders.

- Edit the story in `assets/data/chapter_routes.json`. Visitors introduce 1–3 and 4–6 before the clerk covers 7–9. Read the gate separately from the coach and seat. Remember the one-handed eight after helping Amina, then use the coach number on the platform.
- Edit seven optional conversations in `assets/data/chapter_02_shanghai/hongqiao.json`. The porter revisits location and luggage, the barista and tea seller 我想买 and 7-Eleven vocabulary, the guide pronouns and ongoing actions, and the volunteer ticket ownership and negation. Maya and Eli need help on the B side.
- Keep booking destinations aligned with the boards in `scripts/chapter_02_shanghai/hongqiao.gd`. The hall spans 112 × 25 tiles. Leave a clear path on both sides of the seating.

## Next pass

1. **Playability and continuity.** Walk every route without test shortcuts, including wrong answers, skipping the phone, leaving and returning, loading old saves and interrupting a review. Save the exact intermediate airport room and position. Check keyboard, controller, touch, pathfinding around barriers, moving walkway entry, step alignment and both landings.
2. **Vocabulary pacing.** Audit all older conversations, app tutorials and optional encounters against the three-word limit, counting unseen components. Split long exchanges across physical stops. Add useful word parts beyond the current examples, with alternate senses for ambiguous characters. Review the Mandarin, glosses, tone changes, synthesized clips and old hard-coded labels with a native speaker.
3. **Spaced recall.** Current reviews use fixed due intervals and delayed retries by answer count. Recall Guy offers missed items at room exits on the main route. Review the remaining lesson checks and app prompts, test multi-day scheduling and add more sentence practice.
4. **Airport and city art.** Replace the remaining code-drawn fixtures and flat wall sections with modular raster art. Add varied crowds, an accessible alternative to the escalator, a second baggage service interaction and more distinct signs. Give each shop an individual interior, add hotel common areas and lift controls, and finish the older UI, signage, sprite and audio consistency pass. Check the riding pose in every direction.
5. **Travel depth.** The station locker and taxi ride to Pingjiang Road are playable. Verify routes, fares and geography before treating them as travel guidance. Carry the same wallet and receipts across transport and shops as described in [the budget plan](TRAVEL_BUDGET.md).
6. **Next story beats.** Implement the revised Suzhou escape and stamp book, then the chained Hangzhou → Huangshan → Jingdezhen → Wuhan chapters below. The older joint-travel proposal is superseded by Tao's departure.

## Shanghai expansion (native scenes authored; playtesting pending)

See [Two sides of Shanghai](SHANGHAI_EXPANSION.md): expand Yu Garden, take the Dongjin ferry across the Huangpu to Pudong, explore Lujiazui and visit the Oriental Pearl Tower before travelling to Hongqiao. Preserve the Suzhou reveal and the existing 300-word curriculum; the new Chapter 2 word beats are recorded as early evidence in the 300-word ledger; later encounters remain recovery opportunities. The ferry motion, elevated tower cinematic and playable Line 2 segment still need polish.

## Planned HSK 1 continuation (not yet playable)

Detailed [curriculum and story specification](HSK1_CHAPTERS_04_07.md) and [300-word coverage ledger](../assets/data/hsk1_chapters_04_07_plan.json).

| Chapter | Region and story | Challenge / reward |
| --- | --- | --- |
| 4 · A Journey of Your Own | Hangzhou, Zhejiang: independent travel, guesthouse family, West Lake and tea village | Tea Master; regional seal and next clue |
| 5 · Above the Clouds | Huangshan, Anhui: weather, lodge, fog and group assistance | Mountain Keeper; regional seal and next clue |
| 6 · The Porcelain Letter | Jingdezhen, Jiangxi: ceramics, work, orders and deliveries | Porcelain Master; regional seal and Wuhan clue |
| 7 · The Yellow Crane | Wuhan, Hubei: campus, language exchange and Yellow Crane Tower ascent | Elderly teacher in white and gold; first major boss, HSK 1 golden seal and HSK 2 clue |

Tao swaps the traveler's passport for the souvenir stamp book in Suzhou (resolve actual travel identity with the proposed hidden-pocket gag). Hear the helicopter before the first-person camera looks up, lower a ladder, grip the bottom rung, salute while lifted. Give only the first Hanzi/pinyin clue; each mini-boss gives the next, with no automatic English and no revealed future route. The first major boss is in Wuhan, not Beijing. Beijing's Forbidden City is the eventual Lin Tao confrontation. All future regions remain planning only; HSK 2+ destinations are not locked. No Hong Kong finale in the new canon. Existing runtime dialogue and save keys are unchanged until the gameplay implementation pass.

## Regression checks

Import using Godot 4.7 first. Use a new directory for each run to protect player saves.

```sh
godot --headless --editor --import
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/pudong_journey.gd
CUSTOM=1 PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/pudong_journey.gd
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/travel_apps.gd
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/jiangnan.gd
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/hongqiao.gd
```

The tests drive the game and place the traveller at some objectives. On a rendered display, set `SNAP` for Jiangnan or `TRAVEL_SNAP` for the phone and gallery to an absolute filename prefix. Inspect captures at 640 × 360 and 1920 × 1080. Check for clipped text, unlabelled doors, hidden targets, NPC overlaps and scenery cutting across window frames.
