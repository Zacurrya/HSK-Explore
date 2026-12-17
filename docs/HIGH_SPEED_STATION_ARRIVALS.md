# First entries at the high-speed stations

The Shanghai route has two short live 3D establishing shots. Both reuse the tracked Fuxing CR400AF cab, coach and boarding-car scenes from the rolling-stock set. The exterior car bodies, rails, platform and station framing share one orthographic Godot viewport, with no image of a train laid over a rail background.

| Route entry | Shot |
| --- | --- |
| Hongqiao B1 rail connection → main departures level | A Fuxing set rolls into the broad, cool steel-and-glass train hall. The platform canopy and repeated piers are informed by [Hongqiao’s rail project profile](https://fidic.org/node/5907) and the [Shanghai municipality’s hub overview](https://english.shanghai.gov.cn/en-Latest-WhatsNew/20260318/936e4d37a1fa45bca0531381191b0d74.html). |
| Shanghai–Suzhou express → Suzhou Railway Station | A second approach uses a closer, warmer camera and the central station’s pale walls, dark roof grid and diamond-shaped glazing. The [station architect’s project notes](https://cadg.com.cn/en/works/552/) locate it north of the Old City and explain those forms. |

The shots condense the real station geography to match the gameplay locations and do not assert an exact train assignment or platform sightline. Their train and cameras follow editable markers in the saved `cinematics/` scenes. Run `python3 tools/build_hsr_station_arrivals.py` only to reauthor the original sets. No train or shot owns fare state, any room geometry, or saved player position.

Play each clip only on the relevant first forward transition. Skip button, Escape, Enter, E, or the equivalent controller accept/cancel finish through the same fade; after the shot the existing stage is entered at its existing spawn. Loading a saved station or returning from the plaza does not run it again. The recorded seen flag is saved by the normal station-entry checkpoint. The onboard window sequence remains unchanged.

Verification: `PUDONG_TEST=1 XDG_DATA_HOME="$(mktemp -d)" godot --headless --script tests/hsr_station_arrivals.gd` exercises the actual Journey transitions, animated train, skip, natural finish, boarding-stage isolation, restored spawns and revisits. Actual Godot visual review compares the resulting station entrance frames against the pre-change walk-in and inspects each moving film at two time points.
