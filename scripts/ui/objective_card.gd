extends Panel
## Shared walking HUD. It displays an existing objective; never writes progression.
## Keep the card roughly the length of the short sentence, not the screen.
@onready var place: Label = $Name
@onready var goal: Label = $Goal
@onready var bearing: Control = $GoalHeading
var text: String:
	get: return goal.text
	set(value): goal.text = value

func _ready() -> void:
	get_viewport().size_changed.connect(_layout)
	goal.minimum_size_changed.connect(_layout)
	place.minimum_size_changed.connect(_layout)
	bearing.visibility_changed.connect(_layout)
	_layout()

func _safe_rect() -> Rect2:
	var viewport := get_viewport()
	var rect := viewport.get_visible_rect()
	if OS.has_feature("mobile"):
		var screen := DisplayServer.get_display_safe_area()
		if screen.has_area():
			# Insets are physical pixels; our container uses the game's canvas units.
			var safe := viewport.get_screen_transform().affine_inverse() * Rect2(screen)
			rect = rect.intersection(safe)
	return rect

func _layout() -> void:
	if not is_node_ready() or not is_inside_tree() or not get_viewport(): return
	var safe := _safe_rect()
	var parent_canvas := get_parent() as CanvasItem
	if parent_canvas:
		var parent_pos := parent_canvas.get_global_transform_with_canvas().origin
		safe = safe.intersection(Rect2(parent_pos,Vector2(640,360)))
		safe.position -= parent_pos
	var font := goal.get_theme_font("font")
	var n := goal.get_theme_font_size("font_size")
	var inset := 30.0 if bearing.visible else 9.0
	# Leave room for the scene list/phone in the top right in landscape.
	var available := maxf(110, minf(386, safe.size.x - 240))
	var line := font.get_string_size(goal.text,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x
	var title := place.get_theme_font("font").get_string_size(place.text,HORIZONTAL_ALIGNMENT_LEFT,-1,place.get_theme_font_size("font_size")).x
	var width := ceilf(clampf(maxf(line+inset+10,title+19), minf(180,available),available))
	position = (safe.position + Vector2(8,8)).round()
	goal.offset_left = inset
	size.x = width
	# Label rewraps at native pixel size; all lines stay inside the backing.
	size.y = ceilf(22+goal.get_minimum_size().y+6)
