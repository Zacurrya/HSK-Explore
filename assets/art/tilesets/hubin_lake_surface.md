# Jixian Pavilion water

The playable water uses an original illustrated ripple carpet: 512×256 pixels,
16 columns by 8 rows of 32×32 cells, no margin or gap. Adjacent swatches form
a continuous band; column 15 wraps to 0 and row 7 wraps to 0. The image
contains only open water, without characters, landmarks or shorelines.
Filter nearest, no mipmaps. For a new bank, lay contiguous cells from this
sheet rather than scattering individual squares.

In `scenes/chapter_04_hangzhou/parts/west_lake_terrain.tscn`, the native
`OpenLake` sprite repeats the ripple image continuously. The separate
`WaterDepth` gradient adds the soft distance and bank tint, independently of
the live pavilion reflection, stone jetty and shore. The depth sprite does not
define collision. Edit the water and shoreline in the saved Godot scene; if
reshaping the bank, check its native walking and collision parts as well.
