extends RefCounted
## One optional reminder from a released exit, never a route gate or a new NPC.
const SECTION := "phone"
const NOTICE := "practice_reminder"
const BADGE := preload("res://scenes/ui/phone_practice_badge.tscn")
var game
var show_banner := false

func _init(host) -> void:
	game=host

func pending() -> String:
	var word:String=game.book.file.get_value(SECTION,NOTICE,"")
	var entry:Dictionary=game.book.records.get(word,{})
	if game.book.words.has(word) and entry.get("lapsed",false) and game.book.attempts>=entry.get("review_after",0):
		return word
	return ""

func offer() -> void:
	if game.art.room.is_empty() or not pending().is_empty():return
	var book=game.book
	var due:Array=book.records.keys().filter(func(word):
		var entry:Dictionary=book.records[word]
		var seen_here:bool=entry.get("last_exit_room","")==game.art.room
		var too_soon_here:bool=book.attempts<entry.get("last_exit_attempt",-5)+2
		return book.words.has(word) and entry.get("lapsed",false) and book.attempts>=maxi(entry.get("review_after",0),entry.get("phone_remind_after",0)) and not (seen_here and too_soon_here))
	if due.is_empty():return
	due.sort_custom(func(a,b):return book.records[a].get("review_after",0)<book.records[b].get("review_after",0))
	var word:String=due[0]
	var entry:Dictionary=book.records[word]
	entry.last_exit_room=game.art.room
	entry.last_exit_attempt=book.attempts
	book.file.set_value(SECTION,NOTICE,word)
	book.save()
	show_banner=true

func decorate(button:Button) -> void:
	if pending().is_empty():
		show_banner=false
		return
	var badge:=BADGE.instantiate() as Control
	button.add_child(badge)
	var toast:Panel=badge.get_node("Toast")
	toast.visible=show_banner
	if show_banner:
		var tween:=toast.create_tween()
		tween.tween_interval(3.4)
		tween.tween_property(toast,"modulate:a",0.0,.28)
		tween.tween_callback(toast.hide)
	show_banner=false
	button.accessibility_name="Phone: one vocabulary practice reminder"
	button.tooltip_text="Open phone (P) · Practice reminder"

func dismiss() -> void:
	_remove(true)

func review(cancelled:Callable,finished:Callable) -> void:
	var word:=pending()
	if word.is_empty():cancelled.call();return
	game.review_active=true
	game.vocabulary_review._phone_lapse(word,func():
		game.review_active=false
		_remove(false)
		finished.call(),func():
		game.review_active=false
		cancelled.call())

func _remove(defer_again:bool) -> void:
	var word:=pending()
	if not word.is_empty() and defer_again:
		game.book.records[word].phone_remind_after=game.book.attempts+2
	game.book.file.erase_section_key(SECTION,NOTICE)
	game.book.save()
	show_banner=false
