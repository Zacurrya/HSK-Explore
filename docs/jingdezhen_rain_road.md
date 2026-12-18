# Jingdezhen rain road

The published foothills panorama, chimney, works, trees and shelter façade are retained.
The 32 px pavement, shoulders, concrete pull-off and animated storm are new.
The building sits behind the widened pull-off with a raised stone apron,
doorway contact shade, collision and a clear break in the road edge stripe.
The truck and parked mopeds are out of the travel lanes. A rail protects
the backdrop edge, leaving the pull-off and doorway reachable. This is a fictional roadside stop.

There is a heavy visible shower after the Huangshan descent: nearer drops
render above the rider, separate fine streaks cross the background and
drops hit the tarmac. The covered door masks falling rain. The existing
indoor scene has no rain particles; after the conversation, the road
remains wet with a lighter shower and quieter audio. Existing stage IDs,
weather lesson, sketch route and campaign saves are unchanged.

The road can also be opened via **Scene Preview → Jingdezhen → Rain road and shelter**
without writing to the story save. Full verification starts upstream with
`PUDONG_TEST=1 RAIN_ROUTE_JOIN=1 godot --headless --script res://tests/jingdezhen_rain_room.gd`
and a fresh `XDG_DATA_HOME`; a graphical render can export actual frames with
`RAIN_SHOTS=<empty folder>`, and `PHONE_VIEW=1` exercises simulated touch.
The test checks that the foreground field actually advances on the road;
it does not assume rain exists just because a scene has a weather node.

The editor-side recipe is `tools/recipes/jingdezhen_rain_road.py`. Pass
`--source <original published road scene>` and `--out <scratch folder>`
to regenerate from the original, not from the amended scene. It never runs
in gameplay, and staging output is the default; it requires explicit
`--replace` for an occupied staging location.
