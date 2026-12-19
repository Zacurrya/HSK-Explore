extends Node2D
## The artwork, not a timer or the traveller's total distance, defines the climb.
## Every tile across each flight carries the number of treads visible in that row.
const FEET_LAYOUT := 2
@onready var path: TileMapLayer = $Environment/Footpath
var risers := PackedInt32Array()
var below := PackedInt32Array()
var total := 0

func _ready() -> void:
	risers.resize(path.get_used_rect().end.y)
	below.resize(risers.size())
	for cell in path.get_used_cells():
		var tile := path.get_cell_tile_data(cell)
		var count := int(tile.get_custom_data("risers"))
		risers[cell.y] = maxi(risers[cell.y],count)
	for row in range(risers.size()-1,-1,-1):
		below[row] = total
		total += risers[row]

func climbed(feet: Vector2) -> int:
	var point := path.to_local(to_global(feet))
	var row := path.local_to_map(point).y
	if row < 0:return total
	if row >= risers.size():return 0
	var height := path.tile_set.tile_size.y
	var through := 1.0 - fposmod(point.y,height)/height
	return below[row] + floori(through*risers[row])

func saved_feet(feet: Vector2, layout: int) -> Vector2:
	# The original path put its untransformed cells directly in room space.
	# Resolve that same tile and fraction along the row on the longer flight.
	return to_local(path.to_global(feet)) if layout<FEET_LAYOUT else feet
