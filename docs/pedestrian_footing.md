# NPC footing and passing lanes

Pedestrians now interact with the player's ground position. Their torso and speech bubble never create a barrier. Keyboard, virtual stick and click/tap movement use the same final feet contact, after the room's ordinary walls, gates and floor rules. Starting inside a body (for example on a legacy save) permits moving outward immediately.

For an authored resident, place a Sprite2D named `Sprite` under the resident in an `NPCs` group. Its visible bottom centre is the feet anchor, including any deliberate sprite offset. `metadata/pedestrian_solid = false` is for deliberately non-blocking background/escort actors; hidden actors and prompt-only markers are never barriers. Keep a talking spot beside the body or in front of its counter, within the existing interaction radius. Stay off authored one-tile gates and door thresholds. The legacy corridor housekeeper and other legacy-painted cast use the same physical contact without changing their dialogue.

Route walkers retain their native waypoints and lane bounds. If another person is ahead, a walker uses a clear side lane, stays in it while passing, then returns to the original route centre. Opposing walkers normally pass on their own right; an unavailable side falls back to the other, not through a planter or wall. Click paths can briefly replan around a compressed crowd. The original corridor, Bund crossings, ferry boarding, and station route tests remain useful guardrails for authored layouts.

Run with a disposable save directory:
```sh
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/npc_footing.gd
```

On a rendered display, set `FOOTING_CAPTURE` to an output folder for real screenshots. `FOOTING_PHONE=1` tests the wide phone viewport. Compare the standing janitor, Bund passing/rejoin and freshly loaded native actors, as well as checked positions and input; images alone cannot verify the collision.
