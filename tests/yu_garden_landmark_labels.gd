extends SceneTree

const PLAQUES := {"Sign0":"三穗堂", "Sign2":"万花楼", "Sign5":"点春堂", "Sign6":"内园"}
const FACTS := {
	"garden_origin":["Sānsuì Táng", "三穗堂", "Sansui Hall"],
	"rockery":["Dà Jiǎshān", "大假山", "Grand Rockery"],
	"dragon_wall":["Chuānyún Lóngqiáng", "穿云龙墙", "Cloud-Piercing Dragon Wall"],
	"jade_rock":["Yù Línglóng", "玉玲珑", "Exquisite Jade Rock"],
	"wanhua":["Wànhuā Lóu", "万花楼", "Wanhua Chamber"],
	"dianchun":["Diǎnchūn Táng", "点春堂", "Dianchun Hall"],
	"inner_garden":["Nèiyuán", "内园", "Inner Garden"],
}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var room := (load("res://scenes/chapter_02_shanghai/parts/yu_garden_expansion.tscn") as PackedScene).instantiate()
	var recipe: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/recipes/yu_garden.json"))
	assert(room.has_node("Depth/DragonWallJadeGate/DragonWallEndOrnament"))
	for id in ["Sign1","Sign3","Sign4"]:
		assert(room.find_child(id,true,false)==null)
		assert(recipe.signs[int(id.substr(4))]==null)
	for id in PLAQUES:
		var plaque := room.get_node("Environment/"+id) as Label
		assert(plaque.text==PLAQUES[id] and plaque.mouse_filter==Control.MOUSE_FILTER_IGNORE)
		assert(plaque.get_theme_font("font").resource_path.ends_with("noto_sc.otf"))
		assert(recipe.signs[int(id.substr(4))][0]==plaque.text)
	var catalogue = preload("res://scripts/journey/dialogue_catalog.gd").new()
	for id in FACTS:
		var entry: Dictionary = catalogue.get_entry("shanghai.fact."+id)
		assert(entry.type=="white" and entry.beats.size()==1 and entry.beats[0][0]=="say")
		var lines := String(entry.beats[0][2]).split("\n")
		assert(Array(lines).slice(0,3)==FACTS[id] and lines.size()==5)
	room.free()
	print("Yu Garden: three decorative signs omitted, four Mandarin plaques, and seven short optional pinyin/Hanzi/gloss facts")
	quit()
