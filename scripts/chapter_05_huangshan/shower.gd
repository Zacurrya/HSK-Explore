extends Node2D
## Slanting drops outside the pavilion. Keep the people under the roof dry.
var elapsed := 0.0
var clearing := false
var strength := 1.0
var world: Vector2
var canopy: Rect2

func _ready() -> void:
	var location := get_parent()
	world = Vector2(location.get_meta("world_width"),location.get_meta("world_height"))
	canopy = location.get_node("Pavilion/Canopy").get_rect()
	canopy.position += location.get_node("Pavilion").position
	$Sound.finished.connect($Sound.play)

func clear_sky() -> void:
	clearing = true

func _process(delta: float) -> void:
	elapsed += delta
	if clearing:
		strength = move_toward(strength,0.0,delta*0.6)
		$Sound.volume_db = lerpf(-70.0,-19.0,strength)
		if strength==0.0:
			$Sound.stop()
			set_process(false)
	queue_redraw()

func _draw() -> void:
	for i in int(world.x*0.38*strength):
		var y := fposmod(i*177.73 + elapsed*(362 + i%63),world.y)
		var x := fposmod(i*317.29-y*0.22,world.x)
		var point := Vector2(x,y)
		if not canopy.has_point(point):
			draw_line(point,point+Vector2(-2,9),Color(0.82,0.95,1.0,0.33))
