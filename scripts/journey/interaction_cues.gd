extends RefCounted
## Classifies older story interactions for their nearby action label.
const OBJECTS := ["S05","S07","S10-hotel-phone","S12-night-minibar","S12-night-bread","S12-night-water",
	"J-bed","J-potters_room","J-bund","J-tower_view","J-suzhou_pond","J-suzhou_waiting_room"]

static func is_object(stop: Dictionary, art) -> bool:
	if stop.source=="S02-water":return not stop.get("filled",false)
	if art.room in art.reader.ROOMS and art.reader.state in ["machine","ticket"]:return true
	return stop.source in OBJECTS
