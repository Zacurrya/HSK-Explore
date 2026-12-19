# Why this objective, now?

The HUD is a reminder for something that happened, not the narrator. For an
objective change, name the specific beat where the player learns the need.
If a speaker’s first line is the explanation, it only counts **after** the
player can plausibly decide to approach that speaker.

## Changed on this pass

| Location | What earns the objective |
| --- | --- |
| Pudong, arrivals | The traveller has a passport but doesn’t know which floor to use. The walking reminder is to find passport control, not to meet an unexplained NPC. After the existing welcome lesson the guide says it's on the second floor and explains the marshal's role. |
| Pudong, reclaim | The baggage tag gives the flight number but not the belt. This thought now happens on arrival, not after talking to the agent. The agent tells the player where the flight-to-belt board is. Both first-arrival thoughts use the existing dialogue card; acknowledgement survives a revisit. Neither teaches or grades a word. |
| The Bund | Tao remembers taking the ferry with Grandpa and suggests asking a passenger where to board. At the waterfront the visitor is also going to Pudong and points out the pier. The existing time lesson still fits; the task is no longer “meet the visitor.” |
| Hongqiao departures | The station clerk asks the player to help a traveller whose ticket is upside down. Ana returns the favour by pointing out a couple making the same kind of mistake. Their ticket-reading tasks, assessed gate numbers and departure remain the same. Both requests replace existing lines. |
| Huangshan, lodge to trailhead | As the group packs, a cloud moves across the ridge; Fang Xi warns that the trailhead forecast matters even when it’s clear at the lodge. It uses the existing end-of-encounter handoff, before the next room’s weather objective. |

## Rest of the route: inspected, not comprehensively playtested

The source audit covered the early airport route, crossings, Shanghai/Suzhou
stops, intercity moped and city arrival data, the resident/departure tables,
the Zhangjiajie trail data, and both Chongqing route controllers. Physical
prompts, destination markers, or lesson names alone are not narrative cues.
A data inventory is not a claim that every possible entrance, save or optional
branch delivers its handoff.

- **Suzhou:** keep the existing Pingjiang pin → uncertain station exit → South Square information conversation. It gives both a destination and a reason to ask for help. Don’t add an extra card.
- **Hangzhou and Huangshan:** the tea master's painted cup is a clue to Wen’s pine; the summit keeper explains why to take the sketch onward. Preserve the player's reason to look and sketch. The West Lake flute has its own scene pass.
- **Jingdezhen and Wuhan:** the cup/sketch links to Wen; the tower contact and first Immortal belong to the separate Wuhan story change. A HUD label naming the woman is not a substitute for receiving and recognising her clue.
- **Zhangjiajie:** Mei’s photograph, the split peaks and the call to his father give a reason for the climbing route. Keep his automatic approach as the first meeting, not an order to find him.
- **Chongqing:** later handoffs explain the hotpot order; the *first* Jiaochangkou courier is weaker. Their no-name order only becomes clear in the lesson. For a later pass, let the courier call out about an unlabelled order before asking the player to identify it. Check normal arrival, return from the metro and a mid-room Continue; do not force an introduction onto an already-completed delivery.
- **Other outstanding openings:** the first garden pond and the observation-deck crew still read like meeting assignments. A glimpse of fish from the garden threshold, or an actual boarding invitation to see the Bund from the deck, would earn the approach. Verify each in the playable space, including optional ferry backtracking, before changing dialogue. Do not add a paragraph to every doorway.

For a new change, play the transition with the HUD hidden: can you tell why
you'd do the next thing? Then check a return/Continue and a skipped film.
Where a routine threshold or an already clear goal needs no extra words,
leave it alone.

## Checks

`tests/objective_motivation.gd` uses a fresh disposable save. It enters the
real airport concourse, dismisses the first thought with keyboard or simulated
touch, approaches the guide, opens the existing lesson, verifies the baggage
cue is not repeated, and runs the Bund’s authored last message into the next
walking objective. These are targeted fixtures, not a full new game. Set
`PUDONG_TEST=1`, `MOTIVE_TOUCH=1` for the second profile, and `MOTIVE_SHOTS`
to an existing directory for actual rendered captures. Existing
`tests/road_handoff_story.gd` checks dynamic lead selection over all 116
resident entries in 38 rooms, including already-completed neighbours.
