# Objective and interaction HUD

The upper-left walking card is a screen-space HUD. It never points at an
objective, draws a compass or marks a destination in the world. Native HUD
layers keep the card above every world prop and below full-screen fades and
cinematics. It is non-interactive; all movement and action hit areas remain in
the existing systems. An available nearby interaction still displays one
temporary action button, with the usual keyboard/controller key and touch role.

Use the card for intent, progress or a clue that matters: reclaim a suitcase,
meet someone at an identifiable landmark, learn a transport choice or bring a
supper order to the cook. If the only instruction is to step through an obvious
door or continue up the only staircase, omit the instruction rather than
rewriting it. The compact location heading remains. NPC motivations belong in
the scene, not only in this card.

Retain native station wayfinding, ticket/route symbols, real signage, spoken
turn guidance, orange story bubbles, optional white/blue speech, boss score
stars and nearby interactions. No directions to an assessment answer. Never
erase the underlying marker, collision thresholds, accessibility labels or
prerequisites when retiring a HUD instruction.

The scan covers arrival, Shanghai/Suzhou, the intercity moped and connected
city route tables, Hangzhou to Wuhan, the independent Zhangjiajie walker, and
Chongqing's street, rail and Chaotianmen controllers. The pass inventoried 273
authored objective/goal strings across ten data files. The destination geometry
and save IDs are unchanged. See `tests/interaction_cues.gd` for proximity and
anchor checks, `tests/objective_visibility.gd` for layer/occlusion checks, and
`tests/walk_through_doors.gd` for keyboard and simulated-touch traversal.

For the story reason behind an objective, see the [motivation audit](OBJECTIVE_MOTIVATION.md).

## Ordinary walk-through thresholds

A marked physical doorway or continuing path changes rooms only when the
traveller's **feet enter** the threshold after the normal collision check. It
uses a short opaque fade; no extra confirmation or departure quiz at that
door. Show the doorway in the world, not an icon floating over it. Add
`metadata/walk_through_size = Vector2(width, height)` to its native Marker2D;
the controller validates the current route and progression before using the
same arrival/spawn as the existing transition. A traveller who is already
inside on resume or arrival can walk out without bouncing back; approaching
again from outside rearms it.

Do not mark boarding, fares, bed, optional conversations or lifts like this;
those deliberately require interaction. Locked story routes still cannot skip
residents or required language. Pre-existing explicit controls remain on
unmarked routes. The ordinary internal Hongqiao–Suzhou coach gangways are
marked; get off at the platform deliberately with your suitcase.

`tests/walk_through_doors.gd` uses isolated checkpoints and actual arrow-key or
simulated touch movement for Room 1708, Hangzhou guesthouse each way, Yellow
Crane stairs, Golden Whip Stream and a Chongqing hotpot door. It checks the
source checkpoint while fading, no vocabulary credit, and a blocked route
before its mandatory encounter. Set `PUDONG_TEST=1`, use a clean
`XDG_DATA_HOME`, and set `DOOR_TOUCH=1` for the touch profile and optional
`DOOR_SHOTS` for native captures. The coach, trail, onward and arrival tests
cover their longer sequences separately.

## Interacting from the radius

Measure E, controller and touch reach from the traveller's feet in world
coordinates. An NPC or small object has a circular radius about its feet or
authored interaction anchor. For a long fixture, measure to the closest point
on its existing footprint, then apply the radius. Do not require a particular
facing or make an ordinary floor tap snap to a scripted dialogue waypoint.

Where luggage and an NPC overlap in Pudong, the nearer eligible target owns
both the displayed action and the press. When distances are equal the story
fixture wins, so jitter between two available options does not change its
priority. Closed routes and unstarted visits still use their existing gates;
a physical automatic door isn't another E target.

The in-game radius test walks to Belt 3 from above, to its side and below it,
switches between it and the nearby traveller in the overlap, and checks that
an out-of-range press cannot open the suitcase. Run with `PUDONG_TEST=1`, a
clean `XDG_DATA_HOME` and `tests/proximity_interactions.gd`; set
`PROXIMITY_TOUCH=1` for tap-to-walk and simulated button presses.

For ordinary residents, the click-to-walk stopping point directs movement, not
conversation eligibility. The player can stand in the radius around the
speaker's actual feet, even on the other side of the marked approach. Safe
counter positions still work. Only a tap on the NPC's sprite should redirect a
nearby floor tap to their approach. A distinct physical study station or
activity continues to use its own interaction position.

`tests/resident_physical_reach.gd` walks to the far side of the Hangzhou
guesthouse host and the Jiaochangkou courier, still inside the speakers' real
radius but outside the old waypoint radius. It exercises one E press or the
simulated touch action; use `RESIDENT_TOUCH=1` for touch and an isolated profile.

## Numbers in NPC bubbles

A numbered bubble shows how many **new words and grammar rules** that speaker
offers on this visit, not the number of lines, questions, XP, or written drills.
The standard dots remain for an ordinary chat, review, or written-only catch-up.
An offered spoken word is counted once, including previously unseen parts
actually taught by the same sequence. The label changes from e.g. 3 to 三 only
when the player has studied those **written** glyphs. Opening a room awards
nothing.

Keep introductions in authored word beats. If a dialogue line explicitly
teaches a reusable grammar point, give its existing `say` beat a fourth
element, `{"teaches_rule":"time-before-action"}`, reusing the canonical
skill key wherever possible. Do not tag ordinary dialogue or quizzes. The
same identifier records actual model presentation without grading the player.
