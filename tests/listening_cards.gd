extends SceneTree
## Contract for the shared audio question, knowledge gate and first-attempt ledger.
const Listening := preload("res://scripts/ui/listening_card.gd")
const Speech := preload("res://scripts/ui/character_speech.gd")

class Book:
	var records:Dictionary={}
	var file:=ConfigFile.new()
	var practised:Array=[]
	func sentence_practised(tokens:Array)->bool:return tokens in practised
	func save()->void:pass

class Host extends Node:
	var book:=Book.new()
	var ui:=Control.new()
	const MINT:=Color.WHITE
	const GOLD:=Color.WHITE
	func _ready()->void:add_child(ui)
	func _clear()->void:
		for node in ui.get_children():
			ui.remove_child(node)
			node.queue_free()
	func _panel(_rect:Rect2,_readable:=true)->void:pass
	func _label(value:String,_rect:Rect2,_size:=14,_tint:=Color.WHITE)->void:
		var label:=Label.new()
		label.text=value
		ui.add_child(label)
	func _ruby(value:String,_rect:Rect2,_h:=20,_p:=12,_py:="")->void:
		_label(value,Rect2())
	func _button(value:String,_rect:Rect2,callback:Callable,_focus:=false)->Button:
		var button:=Button.new()
		button.text=value
		button.pressed.connect(callback)
		ui.add_child(button)
		return button

var failures:=0
func check(condition:bool,message:String)->void:
	if not condition:
		push_error(message)
		failures+=1

func _initialize()->void:
	call_deferred("_run")

func _run()->void:
	var host:=Host.new()
	root.add_child(host)
	AudioServer.set_bus_mute(0,false)
	var data:=Listening.catalog()
	var ids:Dictionary={}
	for item in data.questions:
		check(not ids.has(item.id),"Duplicate listening id: "+item.id)
		ids[item.id]=true
		check(item.options.size()==3 and item.options.count(item.answer)==1,"Invalid choices: "+item.id)
		check(Speech.clip(item.get("clip","".join(item.tokens)))!=null,"Missing whole recording: "+item.id)
		check(not item.pinyin.is_empty() and not item.meaning.is_empty(),"Missing feedback: "+item.id)
	for room in data.road_rooms:
		for id in data.road_rooms[room]:
			check(ids.has(id),"Unknown room listening id: "+id)
	var item:=Listening.find_question("time")
	check(not Listening.eligible(host.book,item),"Unseen vocabulary was unlocked")
	for token in item.tokens:host.book.records[token]={}
	check(not Listening.eligible(host.book,item),"Unpractised construction was unlocked")
	host.book.practised.append(item.tokens)
	check(Listening.eligible(host.book,item),"Known practised construction was blocked")
	var finished:=[false]
	Listening.present(host,item,func():finished[0]=true)
	var voice:=host.ui.get_node_or_null("ListeningVoice") as AudioStreamPlayer
	check(voice!=null and voice.stream!=null,"Missing replayable clip")
	for child in host.ui.find_children("*","Control",true,false):
		if child is Label:check(child.text!="".join(item.tokens),"Transcript leaked before answering")
		if child is Button and child.text=="Replay audio":child.pressed.emit()
	press(host,item.options[1])
	check(host.book.file.has_section_key(Listening.FIRST,item.id),"First attempt missing")
	check(not host.book.file.get_value(Listening.FIRST,item.id,true),"Wrong answer counted correct")
	press(host,"Continue")
	check(finished[0],"Story never resumed")
	Listening.present(host,item,func():pass)
	press(host,item.answer)
	check(not host.book.file.get_value(Listening.FIRST,item.id,true),"Replay changed first attempt")
	AudioServer.set_bus_mute(0,true)
	finished[0]=false
	Listening.story(host,"hello",func():finished[0]=true)
	check(finished[0] and not host.book.file.has_section_key(Listening.FIRST,"hello"),"Muted story blocked or graded")
	AudioServer.set_bus_mute(0,false)
	host._clear()
	host.queue_free()
	for i in 4:await process_frame
	print("Listening contract: ",failures," failures")
	quit(0 if failures==0 else 1)

func press(host:Host,caption:String)->void:
	for child in host.ui.find_children("*","Control",true,false):
		if child is Button and child.text==caption:
			child.pressed.emit()
			return
	check(false,"Missing button: "+caption)
