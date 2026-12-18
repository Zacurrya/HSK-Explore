# Jingdezhen rain road

The road keeps the existing slate tarmac, mossy verge, drain, dark
concrete bay and separate foothills/kiln panorama. The shelter is a
straight-on concrete elevation, with a central doorway and a thin,
level corrugated eave. Only the nearby pull-off dressing was replaced:
a gray utility van sits on its own footprint, with a low bench,
two bollards and a wheel stop. The interior and mountains are unchanged.
This is a fictional stop, inspired by [Jingdezhen's regional kiln
landscape](https://whc.unesco.org/en/list/1765/), not a reconstruction of
one building.

The elevation and separate pull-off sheet were authored with built-in
image generation, keyed to transparency and placed at native scale as
individual Sprite2D regions. The background has no baked-in rain.
Heavy rain visibly starts when the rider reaches this stretch; after
about 0.82 seconds of rain the player thinks they need somewhere dry,
then resumes driving. This short story beat is once per campaign save,
not a lesson or a requirement of Scene Preview.

The open-air effect is a stereo wash with separate hard-surface taps,
synthesized specifically for this game. The roof effect was made from
the project's existing Pudong window recording
(`assets/audio/sfx/window_rain.wav`, added in `918be2e`), with a
short seam splice and a rolloff for the covered acoustic. These are
different Ogg streams, not two volume settings on the same stream;
the 0.24-second doorway fade swaps them in either direction. The
existing rain music remains a separate soundtrack. The ambient SFX
stops after the weather conversation, while the tarmac stays wet.
`tools/recipes/jingdezhen_rain_audio.py --out <scratch directory>`
re-creates both loops and refuses to overwrite existing files. No
third-party recordings were added.

Pull into the shelter bay, **Park moped**, and walk through the door.
The moped beside the steps is the same shared vehicle atlas as the one
under the player's customized avatar. You can leave before speaking
without saving any lesson credit. After the unchanged lesson sequence,
walk outside, move beside your parked moped, and **Mount moped** to ride
to Jingdezhen. Walking to the road exit cannot bypass the bike. The
already-authored shelter/departure save IDs are unchanged; separate
parking flags record whether you mounted again. An old departure save
without a flag defaults to being on foot with the bike waiting.

Use **Scene Preview → Jingdezhen → Rain road and shelter** to explore
without affecting story bytes. Verification physically enters from the
joined Huangshan road where `RAIN_ROUTE_JOIN=1` is set. Run
`PUDONG_TEST=1 RAIN_ROUTE_JOIN=1 godot --headless --script res://tests/jingdezhen_rain_room.gd`
using a fresh `XDG_DATA_HOME`. Set `PHONE_VIEW=1` for simulated touch
movement; a graphical render with `RAIN_SHOTS=<empty folder>` captures
the real world during riding, standing with the parked bike and departure.

`tools/recipes/jingdezhen_shelter_district.py` is the explicit authoring
recipe for native layout and wet-read material palette. It stages into
a required scratch output and only overwrites staging files if given
`--replace`. The two original raster sprites are keyed game assets and
the script never runs at game startup or modifies either art source.
