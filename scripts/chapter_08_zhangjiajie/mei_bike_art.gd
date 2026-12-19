extends RefCounted
## The ordinary moped's ochre shell identifies Mei's bike across all three views.
const Rider := preload("res://scripts/characters/player_moped.gd")
const Mei := preload("res://scripts/chapter_08_zhangjiajie/mei_appearance.gd")
const SHELL := {
	0x96e5c8ff:Color("#f0be78"),0x56c4a5ff:Color("#ca894e"),
	0x2f998aff:Color("#92613f"),0x1e6969ff:Color("#573e34")
}
static var ridden: ImageTexture
static var parked: ImageTexture

static func configure(wheel: Sprite2D, on_bike: bool) -> void:
	if on_bike and ridden==null:
		ridden=ImageTexture.create_from_image(Rider.compose(Mei.sheet(),SHELL))
	elif not on_bike and parked==null:
		parked=ImageTexture.create_from_image(Rider.vehicle_sheet(SHELL))
	wheel.texture=ridden if on_bike else parked
	wheel.centered=false
	wheel.offset=-Rider.CONTACT
	wheel.hframes=4
	wheel.vframes=6 if on_bike else 4
	wheel.frame_coords=Vector2i(3,Rider.PARKED if on_bike else 0)
