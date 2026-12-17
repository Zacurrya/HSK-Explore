# What can I do here besides the next conversation?

**Scope:** play and optional exploration, Chapters 1–9. This is a developer's playtest, not a measurement of enjoyment, completion time or retention. No extra mandatory objectives are proposed. Do not turn scenic pauses into new vocabulary cards.

## Evidence and limits

- Godot 4.8, project tree corresponding to main `273c1e7`. Used isolated Scene Preview saves to enter and walk in a representative room in each of Chapters 1–7. Captured actual game frames; not promotional art. Separately exercised the Zhangjiajie trail and Chongqing preview. All nine were sampled; this was **not** a fresh end-to-end run on this build.
- The independent earlier campaign manifest for `ce88ba317` records 137 progression states, 86 distinct rooms and 321 captures on one save through the then-current Wuhan ending. That run included Suzhou's optional market/pond and noodle ride and the Jingdezhen inn. Do not carry its old finale or vocabulary totals into the present campaign.
- The current [road-resident run](ROAD_RESIDENTS.md) counts **111 required contacts across 38 rooms on one progressed save**. Its 1,188 UI states include introductions and feedback, not 1,188 questions. This is why a new optional diversion should feel different to play, not be another conversation to clear.

| Ch. | What held my attention | What I would protect or change |
|---|---|---|
| 1 · Pudong | Walking away from the plane past other arrivals teaches the controls without a menu. | Keep this queue moving. At the first elective object the important discovery is “I can try this **or walk on**,” not its name. Avoid creating mandatory detours in a linear arrival. |
| 2 · Shanghai | Pudong's corridor gives way to an open waterfront; the Bund promenade and ferry reward looking across the river. | Keep an uninterrupted walk to the water before the next exchange. Let the ferry's balcony be a place to linger without another task popping up. |
| 3 · Suzhou | Following Lin Tao by bike changes the verb from “find a person” to “stay with a person.” Landmarks and a turn call matter in a way a speech bubble doesn't. | Preserve comments between turns and recovery after missing one. Dinner is the payoff; don't gate the shop on a perfectly timed ride. |
| 4 · Hangzhou | A guide on foot offers a reason to drift away from the direct route to the teahouse. | In the sampled lake entrance a player could read the first talk prompt as obligatory. Make leaving the guided detour and meeting back up legible, without another UI marker. |
| 5 · Huangshan | Both stair approaches are real choices. At the shelter, it's possible to see the benches and forecast area before speaking. | Both climbs feed into the same forward path. Give the quiet path and the direct path different experiences, rather than padding either with required NPCs. |
| 6 · Jingdezhen | Workshops, the pottery market and a voluntary overnight stop change the atmosphere. In the showroom I reached three distinct vases and couldn't do anything with them. | **Changed:** three playable replicas, three notes, a four-note personal phrase to hear back. No tune to guess, timer, score, prize or language gate. |
| 7 · Wuhan | The food hall's counter layout invites browsing; relative calm here contrasts with the tower assessment. | Keep one place to wander past the counters without triggering a quiz. No verdict here on separate in-flight tower art or question changes. |
| 8 · Zhangjiajie | A ford and a footbridge solve the same crossing differently. A physical lift, ridge-photo errand, climbing and five optional staircase bays make pauses voluntary. | Keep the freedom to skip bays and return after the family phone call. No need to attach another collectible to every landing. |
| 9 · Chongqing | A train through a building, optional alley, food lane and hotpot link spectacle to things done on foot. Parking and finding one's way again make the moped serve the city. | Preserve an easy return on foot and a no-rush river view. The waypoint shouldn't override the invitation to sit down to supper. |

## Three priorities, in order

1. **Give Jingdezhen one instrument, not another inspection prompt.** Implemented at the existing three-vase workbench in `porcelain_showroom`. Walk up to any vase, use the ordinary action, then walk to the right end and play the last four notes back. A nearby ceramics fan explains that the workshop made these pieces for playing. You can ignore it, leave mid-phrase or play with sound muted; only the most recent rim lights. This is an invented workshop activity using the game's existing porcelain cue. It is not a recording of a historical instrument or an invitation to handle a museum collection.
2. **Give the two Huangshan climbs different payoffs.** Candidate only: take the shorter ascent to the weather desk or a quieter overlook on the other path. At the overlook, sit and watch cloud reveal then conceal the landmark that the painter later points out; show it immediately on request, not after an enforced wait. Same uphill destination and same words either way. Test both from the lodge and on the return trip before authoring more stairs.
3. **Make it obvious that an offered tour is optional.** Candidate only: at West Lake, let the guide physically walk as far as a nearby lookout and indicate where she will wait. Walking away must leave the current story objective unchanged; returning should resume at the meeting point, not replay her introduction. Test both “went straight to tea” and “came back for the view.” This is about control of the player's time, not another recorded completion stat.

## Regression and visual checks

- `tests/porcelain_trio.gd`: three separate physical contacts, ordinary E key and simulated screen-tap on the existing action button, selectable notes and four-note replay, interruption, muted single-rim feedback and return to the previous exit. Serialized learned words and chapter stage unchanged. Never writes a campaign save. For screenshots set `OUT` to an existing directory, run in a real renderer, then repeat with `PHONE_VIEW=1`. Compared 640×360 and 844×390; not a physical phone.
- Real screenshots prompted two fixes: face the player **toward** the vase, and show just the latest rim when notes overlap. Matched before/after frames retain the same feet and camera. Existing shared lesson UI, doors and walk collision were not replaced.
- `tests/jingdezhen_market_layout.gd` passes. `tests/jingdezhen_journey.gd` passes from the approach through the road to Wuhan: 32 NPC anchors, five exchanges and 20 walks. No new blocker observed on this route; not a universal no-softlock claim.
- `tests/zhangjiajie_trail.gd`: rendered trip covered both stream routes, lift, ridge, Tianmen steps, optional bays, call and returns. `tests/chongqing_preview.gd`: rendered through the hotpot entrance; this capture process stopped under memory pressure. A separate complete headless run passed the connected rail, dinner, moped, river reveal and reverse route without changing the save. Do not treat a headless pass as visual review of its final frames.

See [one proposed post-Chongqing outing](BEIJING_RETURN_DRAFT.md).
