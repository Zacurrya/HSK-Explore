extends SceneTree
## Authoring only: godot --headless --script tools/build_interaction_cues.gd
## One character = one native world pixel. No runtime drawing or scaling.
const INKS := {
	"#": Color("#18243d"), "o": Color("#45566e"), "w": Color("#fffbed"),
	"g": Color("#ffdc75"), "b": Color("#ed9b48"), "a": Color("#96fde5"),
	"t": Color("#44bda9"), "s": Color("#246479")
}
const GLINT := [
	"........#.........",
	".......#w#....#...",
	".......#w#...#w#..",
	"......#wwg#.#wgw#.",
	"......#wwg#..#b#..",
	".....#wwwgg#..#...",
	"...##wwwwggg##....",
	".##wwwwwwggggg##..",
	"#wwwwwgggggggggb#.",
	".##ggggggggbbb##..",
	"...##gggggbb##....",
	".....#ggggb#......",
	"......#ggb#.......",
	"......#ggb#.......",
	".......#g#........",
	".......#b#........",
	"........#.........",
	"..................",
]
const PATH := [
	".....##########.....",
	"...##wwwwwwwwww##...",
	"..#wwaaaaaaaaaaww#..",
	"..#wa##########wa#..",
	"..#wa#ssssssst#wa#..",
	"..#wa#sssssttt#wa#..",
	"..#wa#sssttttt#wa#..",
	"..#wa#sssttttt#wa#..",
	"..#wa#ssstt##t#wa#..",
	"..#wa#sssttwwt#wa#..",
	"..#wa#sssttttt#wa#..",
	"..#wa#sssttttt#wa#..",
	"..#at#sssttttt#at#..",
	"..#at#sssttttt#at#..",
	".#####aaaaaaaa#####.",
	".#wwwwwwwwwwwwwwww#.",
	"####################",
	"#ttaaaaaaaaaaaaaatt#",
	"####################",
	"....................",
]

func _initialize() -> void:
	for key in ["glint","path"]:
		var rows: Array = GLINT if key=="glint" else PATH
		var size := rows.size()
		var art := Image.create_empty(size,size,false,Image.FORMAT_RGBA8)
		for y in size:
			assert(rows[y].length()==size, "Wrong length: %s" % rows[y])
			for x in size:
				var ink: String = rows[y][x]
				if ink!=".":
					art.set_pixel(x,y,INKS[ink])
		var error := art.save_png("res://assets/art/ui/interaction_"+key+".png")
		if error!=OK:
			quit(error)
			return
	quit()
