extends RefCounted

const ATLAS := preload("res://assets/art/props/suzhou_old_town.png")
const Traveller := preload("res://scripts/characters/traveller.gd")
var served := false
var garden_host: Texture2D

func paint(a) -> void:
	a.layout_chunk(a.room,fixtures.bind(a,a.room))
	if a.room=="day_suzhou_garden":
		if garden_host==null:
			garden_host = Traveller.sheet(3,[1,0,3,0,0,1,1],preload("res://assets/art/characters/traditional/garden_hanfu.png"))
		a._piece(Rect2(342,145,38,57),Rect2(0,0,64,96),garden_host)

func fixtures(a, room_id: String) -> void:
	a.paint_rect(Rect2(0,0,640,360),Color("#2f2c45"))
	var tile = a.DayArt
	for x in range(0,640,160):
		tile.place(a,ATLAS,4,0,5,5,x,24)
	for x in range(0,640,128):
		for y in range(184,360,64):
			a.day.district.tile(a,a.day.district.streets,0,0,x,y)
	match room_id:
		"day_suzhou_garden":
			tile.place(a,ATLAS,14,0,5,5,240,29)
			for x in [3,509]:
				a.day.district.tile(a,a.day.district.streets,20,0,x,27)
			for x in [63,482]:
				tile.place(a,ATLAS,10,5,2,2,x,161)
			a._sign(240,51,"拙政园  ·  GARDEN ENTRANCE")
		"day_suzhou_pond":
			for x in range(128,512,128):
				tile.place(a,ATLAS,0,2,4,3,x,121)
			tile.place(a,ATLAS,14,0,5,5,240,-28)
			for x in [8,536]:
				tile.place(a,ATLAS,10,5,2,2,x,161)
			for x in range(128,512,128):
				a._piece(Rect2(x,210,128,16),Rect2(0,160,128,16),ATLAS)
			a._sign(274,160,"LOTUS POND")

func layout_jobs(a) -> Dictionary:
	return {
		"day_suzhou_garden": fixtures.bind(a,"day_suzhou_garden"),
		"day_suzhou_pond": fixtures.bind(a,"day_suzhou_pond")
	}
