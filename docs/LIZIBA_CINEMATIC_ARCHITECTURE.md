# Liziba’s rail-house and hillside film set

The cinematic still uses the same live four-car passenger train, the same three camera beats and the original Watch Train action. This is a change to the 3D model and its background, not the plaza, station access, rail route, or curriculum. The real portal on each end remains open. A continuous front spandrel closes the accidental slit below the rail hall windows, so the train’s gear can no longer show through the occupied front wall. Window and support blocks deliberately overlap; the parapet is above the entire top window row. The adjacent east service annex ends under the guideway in the native set, so the film no longer swaps this part of the building at runtime.

## Photo references

- [Designer Ye Tianyi’s interview with elevations and photographs](https://app.ichongqing.info/mixmedia/a/202201/06/WS632db755e4b09d5114462fd4.html), especially the wide image showing the cliffside: terracotta below the dark rail band, mint/cream residential floors, balcony rows and neighboring slab apartments above a wooded slope. Use the photos to read the layered silhouette, not to reproduce exact dimensions.
- [Zeng Rui’s March 2021 street-angle photograph, p. 6](https://pure.manchester.ac.uk/ws/portalfiles/portal/243464277/Zhang_Roast_Morris_2022_Wanghong_urbanism.pdf#page=7): pale hazy daytime sky, substantial beam and street structure, vertical planted cut, crisp window rhythm above and below the open side portal.
- [Chongqing Municipal Government’s visitor and photo platform description](https://english.cq.gov.cn/specials/explore/PhotoPerfectSpots/202608/t20260810_15912642.html): viewpoint to the south on the riverside, Line 2 straddle rail and actual relationship of the station and housing.

The photos are references only and are not embedded. Principal façades, glass recesses, terraces, roof silhouettes and 3D foliage masses are native editable meshes. The pixel foliage image is an original image-generated material made with a restrained evergreen/gray-jade/olive palette and sampled at 128 px; world-space projection avoids repeated bright seams across adjacent slopes. Distant repetitions are static MultiMeshes grouped per building; the hero windows are individual meshes that can be edited in Godot. The cameras share a horizontal, screen-space daylight haze, with no layered sky geometry or diagonal bands behind the train.

## Editing and playback checks

The checked-in native scenes are the source of truth. The original editor recipe stages outputs from the previous set, without writing to the live scenes unless you explicitly review and install them. See `tools/build_liziba_riverside_set.py --help` for the input and output arguments. This is a miniature inspired by photographs, not a survey model; track length, building placement and roof variety are game compositions.

`tests/chongqing_liziba_architecture.gd` checks real material overlaps, both flush connected faces, the annexe and guideway clearance, normal and skipped Watch Train, and unchanged save bytes. Set `SHOTS` for real rendered captures and `PHONE_VIEW=1` to exercise a simulated screen tap under the phone-sized layout. Physical mobile hardware was not tested.
