# Panmen at dusk and the Wumen Bridge reveal

The daylight boat lesson ends at a lower stone quay. The new **Panmen · Dusk
landing** stop turns uphill: walk east past the lamps, take the first stairs
north, and follow the high towpath. A second flight descends to a short,
optional lookout. The way forward is the lit passage under the tiled roof.
There is no new language gate here.

**Wumen Bridge · Sunset** starts on the other side of that covered passage.
The west approach, granite stairway, crest and opposite bank are one continuous
walk. Lin Tao is waiting at the crown, not on the smaller Pingjiang bridge
where the player first meets him. The bridge stays live under recall cards;
only the reveal and helicopter escape cut to the original painted film.

## Real places and artistic compression

- [Panmen Scenic Area Management Office, Wumen Bridge](https://en.panmen.com.cn/news/8.html):
  a single stone arch, 66.3 m long and 4.8 m wide. The narrow stepped deck,
  steep crest and single high opening are the important silhouette features.
- [Suzhou local gazetteer, Historic Bridges](https://dfzb.suzhou.gov.cn/dfzb/gzdt/201307/d5c39bda22af4efd9868c2605991025f.shtml):
  the highest ancient single stone arch still in Suzhou stands outside
  Panmen on the southern moat.
- [Suzhou Municipal Government, Panmen Gate](https://english.suzhou.gov.cn/szsenglish/szcmyz/202512/6a849c0db7df40848cdd91234e5ed0b4.shtml)
  and [Suzhou, the water and land gate of Panmen](https://www.suzhou.gov.cn/szwgjyhsj/yhsjjbgk/202110/3ad7341d62c24548bd075701ca6bbeda.shtml):
  Wumen Bridge, the combined land/water city gate and the seven-storey
  Ruiguang Pagoda form the real Panmen group.

The crossing is presented side-on. The gate is a landmark, not the way
through. The quay, lookout and lantern arcade are fictional, the journey down
from Pingjiang is shortened, and sightlines to the tower are composed for
the camera. This is not a street map or an exact view of a real sunset.

## Editor, lighting and saves

Open the following native scenes in the Local editor, or use the two Suzhou
Scene Preview entries above. The `day_` prefix is an existing area convention,
not the lighting mode.

- `scenes/chapter_03_suzhou/day_suzhou_panmen.tscn`: lower landing, moored
  boat, stepped path, optional water lookout and lantern passage.
- `scenes/chapter_03_suzhou/day_suzhou_wumen.tscn`: gatehouse, boat channel,
  live bridge, conversation and story trigger. Preserve the original GLB's
  six mesh nodes; the camera stays orthographic. The screen-space shader only
  grades this bridge. Its coping light uses the same rise as the colliders,
  so adjust the material and the stair edges together if changing the camera.

The 32×32 tile atlas has no padding or margins. Sky, roof groups, pagoda,
house fronts, willows, individual lamps and water glints are separate
editable props. Only the narrow, transparent highlights ripple. Most surfaces
use authored sunset colours; the player, prompts and HUD are not tinted.
`python3 -B tools/generate_wumen_bridge.py --write` intentionally replaces
**both** checked-in scenes and their shared atlases with the offline recipes
in `tools/wumen_art.py` and `tools/panmen_sunset.py`. Work from the scenes
in the editor normally. There is no terrain generation at runtime.

A completed boat lesson now enters `panmen_quay`. An interrupted old boat
flag without a later checkpoint takes the same route. A save already at
`wumen_bridge` resumes directly outside the arcade on the bridge side. The
lit passage is the only additional scene boundary. The avatar and existing
quiz, boat and escape flags are preserved.

## Verification

Run `tests/wumen_bridge.gd`, `tests/suzhou.gd`, `tests/scene_preview.gd`
and `tests/suzhou_bridge_cinematic.gd` with `PUDONG_TEST=1` and a **fresh**
user data directory for each. The bridge test supports `PHONE_VIEW=1` for
emulated touch and an optional `SNAP` output prefix on a live display. Inspect
the lower landing, upper path, stairs, passage, both bridge flanks, crest,
recall panel, portrait and departure. The film test can isolate the rotor
lead with `TAO_AUDIO=1`. Emulated touch is not physical phone verification.
