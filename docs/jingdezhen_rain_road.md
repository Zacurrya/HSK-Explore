# Jingdezhen rain road

A fresh exterior art pass: wet slate tarmac, mossy verge and retaining
walls, drain, darker concrete bay, truck, foliage, a small stone shelter
with amber door lamp and a separate foothills/kiln panorama. It uses one
slate–moss–amber palette, nearest filtering, native 32 px TileMapLayers,
portable sprite assets and physical collision. The interior is unchanged.
This is a fictional stop, using [Jingdezhen's regional kiln
landscape](https://whc.unesco.org/en/list/1765/) as inspiration, not a
reconstruction of a particular roadside building.

The production prop sheet and separate backdrop were made with built-in
image generation (matching muted 16-bit Jiangxi foothills, simple
gray-brick/corrugated shelter, light tarp truck, camphor foliage, steel
rail and mossy retaining wall), cropped to tightly keyed prop regions,
and reduced onto the game's pixel grid. The backdrop deliberately has
no baked rain. Heavy rain is visible over the tarmac only while it is
actually raining. It stops after the weather conversation, while the
road surfaces and puddles remain wet.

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
