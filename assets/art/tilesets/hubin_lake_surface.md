# Jixian Pavilion water

The playable water uses an original illustrated ripple carpet: 512×256 pixels,
16 columns by 8 rows of 32×32 cells, no margin or gap. Adjacent swatches form
a continuous band; column 15 wraps to 0 and row 7 wraps to 0. The image
contains only open water, without characters, landmarks or shorelines.
Filter nearest, no mipmaps. For a new bank, lay contiguous cells from this
sheet rather than scattering individual squares.

The separate two-world-pixel shore-light texture tints only the native
OpenLake cell footprint: cool silvery distance, deeper blue-green pools and
an olive-jade wash where land feels close. It contains no hard scenery and
has no collision. Existing live pavilion reflection, stone jetty, willow
bank, navigation, boat, and authored shore edges remain independent.
To refit the lighting after reshaping this level, run
`python tools/apply_hubin_water.py` explicitly in the editor pipeline.
