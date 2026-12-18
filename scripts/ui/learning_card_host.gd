extends CanvasLayer
## Chapter-independent adapter for the existing Journey card library. No card
## layouts live here. A standalone chapter uses the same controls and artwork
## without starting a second Journey or letting its ledger grade the same turn.
const Cards := preload("res://scripts/ui/session_cards.gd")
const LessonCards := preload("res://scripts/ui/lesson_cards.gd")
const Ruby := preload("res://scripts/ui/pinyin_line.gd")
const PAPER := Cards.PAPER
const MINT := Cards.MINT
const GOLD := Cards.GOLD
const TILE_HANZI := Cards.TILE_HANZI
const TILE_PINYIN := Cards.TILE_PINYIN
const TILE_HEIGHT := Cards.TILE_HEIGHT
var book
var ui:Control
var body:Control: # Public card root for accessibility / interaction drivers.
	get:return ui
var feedback:PanelContainer
var review_active:=false
var answer: String
var history:=preload("res://scripts/ui/card_history.gd").new()
var cards:=Cards.new(self)
var review

func _mount() -> void:
	review=load("res://scripts/ui/vocabulary_review.gd").new(self)
	layer=50
	var blocker:=Control.new()
	add_child(blocker)
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui=Control.new()
	# The layer is not a CanvasItem, so it cannot inherit Journey’s pixel filter.
	ui.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(ui)
	ui.size=Vector2(640,360)
	get_viewport().size_changed.connect(_center)
	_center()

func _center() -> void:
	if not is_inside_tree() or not get_viewport():return
	offset=((get_viewport().get_visible_rect().size-Vector2(640,360))*0.5).floor()

func _clear() -> void:
	history.remember(ui)
	ui.position=Vector2.ZERO
	if is_instance_valid(feedback):
		feedback.queue_free()
		feedback=null
	for node in ui.get_children():
		ui.remove_child(node)
		node.queue_free()

func _panel(rect:Rect2,readable:=true) -> void:cards._panel(rect,readable)
func _frame(title:String,message:String) -> void:cards._frame(title,message)
func _label(value:String,rect:Rect2,px:=14,tint:=PAPER) -> void:cards._label(value,rect,px,tint)
func _button(value:String,rect:Rect2,action:Callable,focus:=false)->Button:return cards._button(value,rect,action,focus)
func _word_button(word:String,rect:Rect2,action:Callable,focus:=false,caption:="",reading:="")->Button:
	var py:String=reading if not reading.is_empty() else book.words.get(word,[""])[0]
	return cards._word_button(word,rect,action,focus,caption,py)
func _ruby(word:String,rect:Rect2,hanzi:=19,pinyin:=12,reading:="")->void:cards._ruby(word,rect,hanzi,pinyin,reading)
func _listen(word:String,rect:Rect2,autoplay:=false,clip:AudioStream=null)->void:cards._listen(word,rect,autoplay,clip)
func _annotated_dialogue(sentence:String,words:Array,rect:Rect2,h:=19,p:=12)->void:cards._annotated_dialogue(sentence,words,rect,h,p)

func _reading_for(words:Array) -> String:
	var parts:=PackedStringArray()
	for word in words:
		parts.append_array(PackedStringArray(Ruby.SYLLABLES.get(word,[book.words.get(word,[""])[0]])))
	return " ".join(parts)

## The last correct answer still gets the standard non-blocking success cue
## while control returns to the player (the interaction itself is freed).
func _leave_receipt() -> void:
	if not is_queued_for_deletion() or not is_instance_valid(feedback):return
	var transient:=CanvasLayer.new()
	transient.layer=layer
	transient.offset=offset
	get_parent().add_child(transient)
	feedback.reparent(transient,false)
	feedback.tree_exited.connect(transient.queue_free,CONNECT_ONE_SHOT)
	feedback=null

func _unhandled_key_input(event:InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_E:
		var focused:=get_viewport().gui_get_focus_owner() as Button
		if focused and is_ancestor_of(focused) and focused.is_visible_in_tree() and not focused.disabled:
			get_viewport().set_input_as_handled()
			focused.pressed.emit()
