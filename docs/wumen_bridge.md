# Wumen Bridge at Panmen

The playable addition follows the Pingjiang boat lesson and compresses the
water journey to a landing outside Panmen. The mooring, west approach, granite
stairway, crest and opposite bank are one continuously walkable location, not
separate loads. Wumen Bridge is not the smaller Pingjiang bridge where Tao first
meets the player. The live bridge remains behind the recall cards; the game
then cuts to the existing painted reveal and helicopter escape.

## Place and artistic compression

- [Panmen Scenic Area Management Office, Wumen Bridge](https://en.panmen.com.cn/news/8.html):
  a single stone arch, 66.3 m long and 4.8 m wide. The very high arch and narrow
  stair deck establish the in-game silhouette. Approach length is compressed
  relative to the traveller for play; the two banks are not exact street maps.
- [Suzhou Municipal Government, Panmen Gate](https://english.suzhou.gov.cn/szsenglish/szcmyz/202512/6a849c0db7df40848cdd91234e5ed0b4.shtml):
  Wumen Bridge, the combined land/water city gate and the Ruiguang Pagoda form
  the real Panmen group. The gate tower, grey masonry, water and trees are
  visual references. Only the two banks and the bridge are playable in this map.
- [Suzhou local gazetteer, Historic Bridges](https://dfzb.suzhou.gov.cn/dfzb/gzdt/201307/d5c39bda22af4efd9868c2605991025f.shtml):
  locates the highest ancient single stone arch still in Suzhou outside Panmen
  on the southern moat.

## Editor and verification

Open `scenes/chapter_03_suzhou/day_suzhou_wumen.tscn` in the Local editor
or select **Wumen Bridge** in Scene Preview. The scene has a native 32 px
TileMapLayer, individual editable props, the user-supplied Wumen GLB
instance, original Lin Tao sprites, a story prompt on the crest and named
collision shapes. The moat palette is neutral granite against dark jade water,
not the palette of the reused Pingjiang cinematic. The same traveller and
save keys carry through; closing during the Wumen visit resumes at the
mooring. Closing after the reveal resumes at the original Pingjiang hub.
`tools/generate_wumen_bridge.py --write` is for explicit regeneration only;
the checked-in scene is authoritative and no runtime code draws its terrain.

The atlas contains four water variants (row 0), four granite/shore surfaces
(row 1), four land surfaces (row 2), and four waterline/edge pieces (row 3),
all 32×32 with no padding. The wall, gate, warehouses, painted trees, boats,
and dock are separate atlas regions. The 3D arch itself is not baked into pixels;
gameplay uses its low-resolution Godot viewport above the native map.

Use a clean user data directory with `PUDONG_TEST=1` for
`tests/wumen_bridge.gd` and `tests/suzhou.gd`. The former supports
`PHONE_VIEW=1` for emulated touch input and an optional `SNAP` prefix in
a live Godot view. Keyboard/touch movement, both bridge slopes, restored
stops, in-place recall and the painted escape are exercised separately from
the general Suzhou tests. No physical phone is required by this test.
