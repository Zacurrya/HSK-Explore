extends Control
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## Object study, field drawing and a visual match. These are not language cards
## and must not write words, encounters, checkpoints or grammar attempts.
const SHELF := preload("res://assets/art/props/jingdezhen/wen_shelf.png")
const SOURCE := "road_residents/pine_study"
const SECTION := "jingdezhen_story"
const MARKS := "mountain_pencil_v1"
const MODE_CUP := "cup"
const MODE_SKETCH := "sketch"
const MODE_SHELF := "shelf"
const MODE_PHOTO := "photo"
var photo_back := false
const PAPER := Rect2(318,76,292,164)
const CUP := Rect2(143,46,354,219)
const FORK := Vector2(276,164)
const CUP_PART := Rect2(210,196,220,148)
const INK := Color("#344b58")
var kind := ""
var next:Callable
var game
var copy:Dictionary
var hint:Label
var confirm:Button
var cursor := Vector2(216,154)
var pencil_down := false
var touch_id := -1
var lift := false
var progress := false
var done := false
var shelf_index := 0
var strokes:Array = []
var travel := 0.0
var total_points := 0
var current_stroke := -1
var lens_zoom:TextureRect
var crop:AtlasTexture

static func open(host, mode:String, then:Callable) -> void:
	host._clear()
	var page:Control = load("res://scenes/shared/story/pine_study.tscn").instantiate()
	host.ui.add_child(page)
	page.setup(host,mode,then)

func setup(host,mode:String,then:Callable) -> void:
	game=host;kind=mode;next=then
	copy=DialogueData.document(SOURCE)[mode]
	hint=$Hint
	confirm=$Confirm
	$Title.text=copy.title
	hint.text=copy.hint
	confirm.text=copy.finish
	confirm.disabled=true
	confirm.visible=false
	confirm.pressed.connect(_finish)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	match mode:
		MODE_CUP:
			$Cup.show()
			_set_image($Cup, SHELF, CUP_PART)
			lens_zoom=$Lens/Zoom
			crop=AtlasTexture.new()
			crop.atlas=SHELF
			lens_zoom.texture=crop
			$Lens.show()
			_update_lens()
		MODE_SKETCH:
			$Sketch.show()
			var pine:=game.art.locations.current.get_node("Environment/Terrain/Fittings/Bent_Pine208") as Sprite2D
			_set_image($Sketch/Pine,pine.texture,pine.region_rect)
			var ridge:=game.art.locations.current.get_node("Environment/Terrain/EasternHorizon") as Sprite2D
			_set_image($Sketch/Sky/Clouds,ridge.texture,Rect2(756,0,280,160))
			cursor=PAPER.position+PAPER.size*Vector2(.37,.74)
		MODE_SHELF:
			$Shelf.show()
			_set_image($Shelf,SHELF,Rect2(0,147,640,239))
			$Slip.visible=not game.book.file.get_value(SECTION,MARKS,[]).is_empty()
			strokes=game.book.file.get_value(SECTION,MARKS,[])
		MODE_PHOTO:
			$Photo.show()
			$Photo/Back.text=copy.back
	grab_focus()
	queue_overlay()

func _set_image(node:TextureRect,texture:Texture2D,part:Rect2) -> void:
	var a:=AtlasTexture.new()
	a.atlas=texture;a.region=part;a.filter_clip=true
	node.texture=a

func _update_lens() -> void:
	var uv:Vector2=(cursor-CUP.position)/CUP.size
	var at:Vector2=CUP_PART.position+uv*CUP_PART.size
	crop.region=Rect2((at-Vector2(22,18)).round(),Vector2(44,36))
	queue_overlay()

func _process(delta:float) -> void:
	if done or kind in [MODE_SHELF,MODE_PHOTO] or progress and kind==MODE_CUP or not has_focus():return
	var dir:=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if dir==Vector2.ZERO:
		if touch_id==-1:current_stroke=-1
		return
	var area:=CUP if kind==MODE_CUP else PAPER.grow(-7)
	var previous:=cursor
	cursor=(cursor+dir*140*delta).clamp(area.position,area.end)
	if kind==MODE_CUP:_update_lens()
	elif not lift:
		if current_stroke==-1:_stroke(previous)
		_stroke(cursor)
	queue_overlay()

func _input(event:InputEvent) -> void:
	if not is_visible_in_tree() or done:return
	var vp:=get_viewport()
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_SPACE and kind==MODE_SKETCH and has_focus():
			lift=not lift;current_stroke=-1;queue_overlay()
		elif event.keycode in [KEY_LEFT,KEY_RIGHT] and kind in [MODE_SHELF,MODE_PHOTO] and not progress:
			shelf_index=clampi(shelf_index+(1 if event.keycode==KEY_RIGHT else -1),0,(1 if kind==MODE_PHOTO else 2));queue_overlay()
		elif event.keycode in [KEY_ENTER,KEY_KP_ENTER] and has_focus():
			if progress:_finish()
			elif kind==MODE_CUP:_inspect()
			elif kind in [MODE_SHELF,MODE_PHOTO]:_choose()
		else:return
		vp.set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		if event.pressed and touch_id==-1:
			var p:=_local(event.position)
			if not _pointer_start(p):return
			touch_id=event.index
		elif not event.pressed and touch_id==event.index:
			touch_id=-1;pencil_down=false;current_stroke=-1
		else:return
	elif event is InputEventScreenDrag and event.index==touch_id and pencil_down:
		_pointer_drag(_local(event.position))
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and touch_id==-1:
		if event.pressed and not _pointer_start(_local(event.position)):return
		elif not event.pressed:
			if not pencil_down:return
			pencil_down=false;current_stroke=-1
	elif event is InputEventMouseMotion and pencil_down and touch_id==-1:_pointer_drag(_local(event.position))
	else:return
	vp.set_input_as_handled()

func _local(point:Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse()*point

func _pointer_start(p:Vector2) -> bool:
	if not Rect2(0,40,640,220).has_point(p):return false
	if kind==MODE_CUP and CUP.has_point(p) and not progress:
		cursor=p;_update_lens();_inspect();return true
	if kind==MODE_PHOTO and Rect2(145,63,347,179).has_point(p) and not progress:
		shelf_index=0 if p.x<318 else 1
		_choose();return true
	if kind==MODE_SHELF and p.y>=100 and not progress:
		shelf_index=clampi(floori(p.x/(640.0/3.0)),0,2)
		_choose();return true
	if kind==MODE_SKETCH and PAPER.grow(-5).has_point(p):
		grab_focus();cursor=p;pencil_down=true;current_stroke=-1;_stroke(p);queue_overlay();return true
	return false

func _pointer_drag(p:Vector2) -> void:
	var inset:=PAPER.grow(-5)
	cursor=p.clamp(inset.position,inset.end)
	_stroke(cursor);queue_overlay()

func _stroke(p:Vector2) -> void:
	# A series of tiny taps must never use up all the strokes before a player draws.
	if current_stroke<0 and not strokes.is_empty() and strokes[-1].size()==1:
		strokes.pop_back();total_points-=1
	if total_points>=512:return
	var norm:Vector2=((p-PAPER.position)/PAPER.size).snapped(Vector2(.002,.002))
	if current_stroke<0:
		if strokes.size()>=48:return
		strokes.append(PackedVector2Array([norm]));current_stroke=strokes.size()-1;total_points+=1;return
	var line:PackedVector2Array=strokes[current_stroke]
	var step:float=((norm-line[-1])*PAPER.size).length()
	if step<2:return
	travel+=step
	line.append(norm);strokes[current_stroke]=line;total_points+=1
	if not progress and travel>=24:_ready_to_finish()

func _inspect() -> void:
	if cursor.distance_to(FORK)<=40.0:
		_ready_to_finish()
		hint.text=copy.found
	else:hint.text=copy.near

func _choose() -> void:
	if shelf_index==1:
		_ready_to_finish()
		hint.text=copy.found
	elif kind==MODE_PHOTO:hint.text=copy.teacher
	else:hint.text=copy.reed if shelf_index==0 else copy.wave
	queue_overlay()

func _ready_to_finish() -> void:
	progress=true;confirm.disabled=false;confirm.show()
	# Drawing remains editable. Enter or the labelled touch button finishes.

func _finish() -> void:
	if done or not progress:return
	if kind==MODE_PHOTO and not photo_back:
		photo_back=true;$Photo/Print.hide();$Photo/Back.show()
		confirm.text=copy.leave
		grab_focus();queue_overlay();return
	done=true
	if kind==MODE_SKETCH:
		game.book.file.set_value(SECTION,MARKS,strokes.duplicate(true))
		game.book.save()
	var callback:=next
	game._clear()
	callback.call()

func draw_overlay(canvas:Control) -> void:
	if kind==MODE_CUP:
		canvas.draw_arc(cursor,16,0,TAU,40,Color("#f1d597"),2)
		canvas.draw_line(cursor+Vector2(11,12),cursor+Vector2(20,22),Color("#e9c37a"),4)
	elif kind==MODE_SKETCH:
		for line in strokes:_draw_stroke(canvas,line,PAPER)
		canvas.draw_line(cursor-Vector2(0,6),cursor+Vector2(0,6),INK,1)
		canvas.draw_line(cursor-Vector2(6,0),cursor+Vector2(6,0),INK,1)
	elif kind==MODE_PHOTO and not photo_back:
		var cx:=243 if shelf_index==0 else 383
		canvas.draw_line(Vector2(cx-20,232),Vector2(cx+20,232),Color("#e7bd77"),3)
	elif kind==MODE_SHELF:
		if $Slip.visible:
			for line in strokes:_draw_stroke(canvas,line,Rect2(30,224,80,32))
		var cx:float=(shelf_index+.5)*(640.0/3.0)
		canvas.draw_line(Vector2(cx-36,232),Vector2(cx+36,232),Color("#e7bd77"),3)

func _draw_stroke(canvas:Control,line:PackedVector2Array,area:Rect2) -> void:
	if line.size()<2:return
	var pixels:=PackedVector2Array()
	for point in line:pixels.append((area.position+point*area.size).round())
	canvas.draw_polyline(pixels,INK,2 if kind==MODE_SKETCH else 1)

func queue_overlay() -> void:
	if is_inside_tree():$Ink.queue_redraw()
