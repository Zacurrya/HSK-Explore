extends SubViewport
## The existing exterior journey shot starts after the train clears the platform.
const SCALE := 24.0
@onready var _ride: Node3D = $Ride

func sync_shot(ride: float) -> void:
	render_target_update_mode = UPDATE_ALWAYS if ride>=0.0 else UPDATE_DISABLED
	if ride>=0.0:
		_ride.position.x = roundf(-635*(1-smoothstep(1.25,2.05,ride)) + 635*smoothstep(4.6,5.9,ride))/SCALE
