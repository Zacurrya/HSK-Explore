extends Node2D
## Each Path2D is an editor-authored, one-way ambient lane. Children are
## anchored at the wheels; the curves continue beyond the visible map.
## This traffic yields visually, never acts as a navigation blocker or trigger.
@export var crossings := PackedFloat32Array()
@export var crossing_depth := Vector2(385, 483)
@export_range(16.0, 180.0, 1.0) var headway := 64.0
var priority_position := Vector2(INF, INF)

func _process(delta: float) -> void:
	advance(delta, priority_position)

func advance(delta: float, traveller_position: Vector2) -> void:
	for lane in get_children():
		if lane is not Path2D:
			continue
		var length: float = lane.curve.get_baked_length()
		if length <= 0.0:
			continue
		var riders := lane.get_children().filter(func(node): return node is PathFollow2D)
		var positions := PackedFloat32Array()
		for rider in riders:
			positions.append(rider.progress)
		for i in riders.size():
			var rider: PathFollow2D = riders[i]
			var pace: float = rider.get_meta("pace", 86.0)
			var heading := signf(lane.curve.get_point_position(1).x - lane.curve.get_point_position(0).x)
			var multiplier := crossing_pace((lane.position + rider.position).x, heading, traveller_position)
			var desired := pace * multiplier
			var speed := move_toward(float(rider.get_meta("speed", pace)), desired, 144.0 * delta)
			var step := speed * delta
			for j in riders.size():
				if j != i:
					var gap := fposmod(positions[j] - positions[i], length)
					step = minf(step, maxf(gap - headway, 0.0))
			rider.set_meta("speed", speed)
			rider.progress = fposmod(positions[i] + step, length)

func crossing_pace(x: float, direction: float, traveller: Vector2) -> float:
	if traveller.y < crossing_depth.x or traveller.y > crossing_depth.y:
		return 1.0
	for crossing in crossings:
		if absf(traveller.x - crossing) > 70.0:
			continue
		var ahead := (crossing - x) * direction
		if ahead > -27.0 and ahead < 114.0:
			return lerpf(0.18, 1.0, smoothstep(30.0, 114.0, ahead))
	return 1.0
