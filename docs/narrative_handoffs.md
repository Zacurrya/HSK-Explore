# Finding the next part of the story

Give the traveller a reason to act and a way to recognise where to act. A HUD
objective is a useful fallback, not a replacement for either. Someone spotting
a missing owner on a delivery label can start a conversation; “Talk to
Courier” tells the player nothing about why the courier matters.

## What the game does

- The 116 authored resident encounters in 38 rooms have individual goals and
  short English observations (`lead`) in
  `assets/data/shared/dialogue.json` (record `table/road_residents/encounters`). The observations don't announce
  a new Mandarin word or reveal a tested answer. The clue for an already
  cleared or unnecessary recovery conversation must not be presented.
- `road_handoffs.gd` selects the next *actual* unfinished turn in the same
  room. When the room is clear, its final speaker's scene instead points to a
  local sightline, facility, choice, or person described in
  `road_residents/departures.json`. It doesn't set mission flags, change
  scores, or award knowledge. A generated legacy postcard doesn't promise a
  next resident.
- The resident card adapter can show this observation with the native green
  correct-answer receipt; only the story observation needs dismissing. There
  should never be a generic “That's it” modal followed by a second mandatory
  clue modal. Navigation remains optional reading; the normal objective and
  interaction bubble still work.
- In Ch4–7 the existing phone's contextual slot offers **Where was I?** in
  rooms with authored resident leads. It reconstructs the current situation
  from the saved room and encounter ledger. Suzhou's locker and old-town map
  still occupy this slot in their own areas. In Ch8–9 an early attempt to
  leave can bring up the clue, not a check-list order. Distant catch-up visits
  identify the place; a player doesn't have to remember the name of an
  anonymous sprite. Preview mode doesn't mark campaign progress.
- Put a lead where it can do double duty: the earlier conversation, the end
  of real feedback, or a useful observation at the door. Don't add a mandatory
  explanation at every entrance. A distant object, colour, or written sign
  alone is not an accessible hint. Confirm the landmark exists in the actual
  camera view; allow for backtracking and returns.

## Audit by chapter

| Chapter | What was checked / changed |
| --- | --- |
| 1 Pudong | Checked jet bridge, refill, immigration and baggage order. The arrivals guide no longer implies baggage comes first; the marshal points to the officer the passport is for. |
| 2 Shanghai | Reviewed hotel checkout, metro, Yu Garden tour, Bund–ferry–Pearl and Hongqiao gates. Linked the ferry to the earlier family memory, identified a riverside viewpoint, connected adjacent gates through the travellers' problems. The printed boarding card now says 06D, matching the actual seat. |
| 3 Suzhou | Checked the existing Pingjiang meeting, restaurant ride, Wumen reveal, phone message, quay office, workshop and first moped handoff. Most already have clear choices/reasons. Named the alley cat on return so missing its optional sighting doesn't make the restaurant line incomprehensible. |
| 4 Hangzhou | The twin lanterns mark the guesthouse; Sun’s family photos, West Lake and the tasting table carry the first local journey. The tea master's cup already leads to Wen's pine. |
| 5 Huangshan | Resident questions connect forecast, trail shelter, clinic and summit; no emergency, treatment or transport service is newly simulated. The keeper recognises the pine already introduced in the story. |
| 6 Jingdezhen | The player looks for the person who painted the cup: the showroom doesn't have her, the lunch cook knows she misses meals when firing, Wen and her photograph are at the kiln. The inn remains optional. |
| 7 Wuhan | Wen’s photo gives the Optics Valley volunteer a reason to mention the school fair; its bookseller's album identifies the doorway. The taxi by the food hall provides a reason to travel from Dream Plaza to Snake Hill. At the mall, the striped counter, not a supposed visible group of children, locates Tang Jie. The tower teacher, practice and scores remain owned by the finale system. |
| 8 Zhangjiajie | At the park gate Mei has her father's photo beside the map. The stream, green shuttle and lift serve that search; the separate Tianmen trip is not presented as a footpath from the ridge. Returning to an exit too soon recalls a person or clue, not “Talk to X.” |
| 9 Chongqing | Courier's order, Shibati stairs, family hotpot, clock, inn, and balconies provide different reasons to move. The hotel is a choice rather than an invented requirement. Beijing remains a future story destination; the final view doesn't transport the player there. |

## Evidence and limits

- `tests/road_handoff_story.gd`: checks the selection before and after every
  authored completion, skipped recovery turns, score-neutral reads and a saved
  unfinished encounter. Walks to the actual Dream Plaza speaker with the
  waypoint hidden, via native movement using keys or simulated thumbstick.
- `tests/narrative_scene_views.gd`: captures the real Hongqiao booking card
  in the platform scene and reaches the actual mountain exit by click/touch;
  with the header hidden, the player can follow its clue to Mei. This is a
  reproducible interaction test, **not** evidence that a first-time human
  player will notice the clue without help.
- `tests/road_residents.gd` and `tests/onward_campaign.gd` separately cover
  the graded sequence, missed-answer behaviour, forward gates, returning
  travellers and late-chapter saves. A full seeded curriculum simulation is
  not an independent fresh human playthrough. Selected scenes were inspected
  on two viewport sizes, not every dialogue branch or a physical phone.

## Walking HUD and the reason for the next stop

There is one shared objective card, `scenes/ui/objective_card.tscn`, for the
Journey, Wulingyuan/Tianmen, Liziba and Chongqing walking controllers. It uses
the previous upper-left Shibati card's dark backing, a quiet location heading
and a short warm-coloured goal. The bearing, where applicable, belongs inside
that card; don't draw the same objective in a second label. Reserve the right
edge for phone/leave controls. Clear the walking HUD while the player is
reading dialogue, using the phone, or watching a full-screen film.

Keep the situation and the short walking reminder distinct. In Suzhou the
traveller already has Tao's pin, but doesn't know which station exit to use.
That thought belongs before the player regains control, not on a permanent
banner. In Jiaochangkou an order has no name: offer to identify it, not to
read a nonexistent label. Let both travellers remain visible when approached.
At a checkpoint, let the gatekeeper's actual concern provide the context;
there is no need to tell the player to “pass a challenge”.

The pass checked the existing route and resident handoffs, including those that
already gave a reason, rather than putting an extra explanation on every stop.
It changes 33 existing pieces of English copy across the five progression-data
files: 12 main route fields, 6 checkpoint fields, 2 crossings, 12 resident
departures, and 1 resident objective. No Mandarin answer, required conversation,
branch, resident ID, credit, or existing score is changed by these copy edits.

`tests/objective_story_hud.gd` checks two isolated Continue saves: a Suzhou
station thought followed by its actual walking card, and a walk from the
Jiaochangkou station exit to the courier. It checks control bounds, long-copy
wrapping, hiding the card during phone/dialogue, and no credit on greeting.
Use `PUDONG_TEST=1` with an empty test profile; `HUD_PHONE=1` simulates touch
and `HUD_SHOTS` optionally captures actual frames. These are playable saved
entry points, not a continuous fresh campaign or a physical-device test.
