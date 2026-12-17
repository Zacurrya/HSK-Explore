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
