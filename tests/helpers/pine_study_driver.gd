extends RefCounted
## Fast deterministic solver for existing broader path tests; separate rendered
## regression sends real key and pointer events and validates wrong attempts.
static func complete(game) -> bool:
	var page=game.ui.get_node_or_null("PineStudy")
	if not page:return false
	match page.kind:
		"cup":page._pointer_start(page.FORK)
		"sketch":
			page._pointer_start(Vector2(416,209))
			page._pointer_drag(Vector2(430,176))
		"shelf":page._pointer_start(Vector2(320,173))
		"photo":page._pointer_start(Vector2(383,170));page._finish()
	if not page.progress:return false
	page._finish()
	return true
