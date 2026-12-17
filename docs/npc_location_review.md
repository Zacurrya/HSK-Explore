# NPC presence and revisit review

The world chooses a native location by its stable story key and transition
aliases. A scene's dynamic characters should bind to that particular scene
instance, not to the last room name used by the HUD. A scene can intentionally
have no NPCs: reserved departures, bike links, road travel, lift transitions,
hotel rooms, quiet viewpoints and cinematics do not need a conversation placed
on top of them.

The old catch-all airport check was the largest visibility failure: it drew
Pudong bays over the repair yard and native Chapter 4–7 rooms because their
names do not begin with `day_`. The native map and cast now remain visible.
The Suzhou mechanic has a real authored story bubble. The Hongqiao transfer
staff, visitors at gates 1A–2A and 3A–4A, the central ticket clerk and the
visitor at gates 5A–6A are anchored to their existing actors or service desk,
not fixed screen coordinates. Their original interaction points are unchanged.

Playable facts and Wuhan lessons keep speech prompts. Visible character
placement for an unimplemented curriculum draft doesn't imply an interaction;
until its lesson is wired, that actor's draft speech bubble is only visible
in the editor. The actual story objective remains available. When a terminal
crowd is restored on a new instance of the same room, bind its saved walker
nodes afresh. The dedicated corridor guest also rebinds if a hotel transition
freed its actor.

Run `PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/npc_location_presence.gd`.
The test checks the unique scenes behind the combined chapter routes, the
continuous Pudong and normal/west train aliases, actor-relative approach
points, live versus draft prompts, and a rebuilt Hongqiao crowd after leaving
for dining. The Suzhou information desk is staffed, and native walkers now
use clear areas of Suzhou's platform, the ceramics market and Optics Valley.
The review also covers Continue into the mechanic scene and an older Wuhan
checkpoint alias. Godot screenshots were compared from matching points in the moped
yard, Hangzhou guesthouse, Dream Plaza, Yu Garden and Hongqiao; saved dark
building shots and stationary scenic routes were not repopulated.
