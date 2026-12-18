# Objective and interaction HUD

The eight-direction tab belongs beside the **existing objective text**. It shows
the bearing to one active walkable target, not a turn-by-turn route through
walls. Entering reach hides the tab. Controls, reach, tap destinations, save
flags and gates remain in the gameplay systems; the tab cannot intercept input.
An available object or route gets one temporary action button: e.g. **Inspect
chair**, **Use** or **Return**. On touch it is a button; on keyboard/controller it
also shows the interaction key. There is no fixed legend or new footer.

- Do not hang starbursts, door pictograms or beacons above world positions.
  Put real station signs on their fixtures. Do not paint objective arrows into
  the tiles. Use the active objective's authored approach, not its decoration's
  or overhead label's position. Never infer semantics from translated text.
- Keep orange story bubbles, blue/white encounters, boss score stars and
  physical art/light details. Do not point out the correct train door in the
  carriage-number test. Vocabulary fixtures and return gates keep their editor
  anchors and eligibility rules even though the anchors have no world art.
- Mountain exits / objectives use an **interaction** boolean metadata flag on
  their Marker2D, distinct from non-interactive lift/summit geometry. Walking
  near a valid target reveals the existing descriptive action; the small tab
  follows only the journal goal. Never advertise the locked ridge day trip.
- Chongqing streets already have path-aware orbit navigation. Do not add a
  second compass. Liziba's station footer shows a bearing on single-onward-route stops.
  Where there are several equal choices, its hint and real signs name them;
  nearby verbs select the actual door or fixture.
- When adding an object or a route, preserve accessibility names and ensure
  only the action actually performed is described. Keep assessment answers
  out of the HUD until they have been earned.

Test using separate clean user data folders. Run tests/interaction_cues.gd,
the chapter traversal tests and tests/zhangjiajie_trail.gd. For screenshot
comparisons, run tests/hud_cue_views.gd on a real display with PUDONG_TEST=1
and SHOTS set to an existing absolute output directory.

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
