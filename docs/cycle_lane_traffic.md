# Cycle-lane traffic

The Bund protected pair carries two recognisable delivery outfits with cargo
boxes and two private e-moped styles. The separate Huangpu cycleway uses the
same original assets. The engine updates position and speed; the paths, riders,
start distances and sprites are native, saved Godot nodes.

Edit `Environment/CycleLaneTraffic` in the location to reach the packed layer.
Both one-way curves extend 64 px beyond the map at each end so wraps are
offscreen. Rider wheel contact is the PathFollow2D anchor. Crosswalk x positions
are local to the location. On the Bund, approaching riders slow and preserve
headway when the traveller is using either zebra crossing. They are intentionally
nonblocking and do not affect route geometry, the player's own bike/moped, or
ferry milestones.

Regenerate the four pixel-art variants deliberately with
`python tools/build_cycle_traffic.py --write` (requires Pillow and the player
art source). Test an isolated save:

```sh
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/cycle_lane_traffic.gd
PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/bund_city.gd
```
