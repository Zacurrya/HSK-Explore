extends Control
## A geographic sketch, not an invented bus schedule or a claim that one bus runs from this stall.
func start(outbound: bool) -> void:
	$Title.text = "OUT TO DONGSHAN" if outbound else "BACK TO PINGJIANG"
	$Caption.text = "Cross town to Wuzhong and change for the bus to Dongshan. A short walk leads to the grove." if outbound else "Take the bus back to Wuzhong, then return to the old city and walk down to the stall."
	var path: Line2D = $Map/Route
	var stops := path.points
	if not outbound:stops.reverse()
	var dot := $Map/Bus
	dot.position=stops[0]
	var tween:=create_tween()
	for i in range(1,stops.size()):tween.tween_property(dot,"position",stops[i],.32)
