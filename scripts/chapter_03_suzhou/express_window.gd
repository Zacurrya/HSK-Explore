extends RefCounted
## One continuous source for all four panes in the native and fallback carriages.
const PANORAMA := preload("res://assets/art/backgrounds/hongqiao_suzhou_rail_dusk.png")
const PANE_SIZE := Vector2(128, 57)
const PANE_COUNT := 4
const TRAVEL_SECONDS := 24.0

static func region(seconds: float, pane: int) -> Rect2:
	var progress := clampf(seconds / TRAVEL_SECONDS, 0.0, 1.0)
	var distance := PANORAMA.get_width() - PANE_SIZE.x * PANE_COUNT
	# Ease into the arrival picture and hold there if the player takes longer.
	var shift := roundf(distance * (1.0 - pow(1.0 - progress, 1.3)))
	return Rect2(Vector2(shift + pane * PANE_SIZE.x, 0), PANE_SIZE)
