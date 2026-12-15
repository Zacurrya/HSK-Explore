extends Node2D
## A baked layout is native editor geometry. Replay it inside the existing canvas
## draw order, so scrolling, moving actors and foreground occlusion are preserved.
## Missing layouts fall back to the original procedural painter.
const LAYOUT_DIR := "res://scenes/shared/layouts/"
const AIRPORT_TILES := preload("res://assets/tilesets/airport_native.tres")
var _layout_cache: Dictionary = {}
var _reported_runtime_fallbacks: Dictionary = {}
var _bake_root: Node2D
var _tile_batch: TileMapLayer

func layout_chunk(key: String, painter: Callable) -> void:
	if _bake_root != null:
		painter.call()
		return
	if OS.is_debug_build() and not _reported_runtime_fallbacks.has(key):
		_reported_runtime_fallbacks[key] = true
		push_warning("Legacy runtime layout fallback: %s; verify native scene coverage before removing." % key)
	if not _layout_cache.has(key):
		var path := LAYOUT_DIR + key + ".tscn"
		var packed: PackedScene = load(path) as PackedScene if ResourceLoader.exists(path) else null
		_layout_cache[key] = packed.instantiate() if packed != null else null
	var layout = _layout_cache[key]
	if layout == null:
		painter.call()
	else:
		_replay(layout, Vector2.ZERO, Color.WHITE)

func bake_chunk(key: String, painter: Callable, directory: String = LAYOUT_DIR) -> Error:
	var path := directory.path_join(key + ".tscn")
	if FileAccess.file_exists(path):
		print("Preserving existing layout: ", path)
		return OK
	_bake_root = Node2D.new()
	_bake_root.name = key.to_pascal_case()
	_bake_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tile_batch = null
	painter.call()
	var packed := PackedScene.new()
	var result := packed.pack(_bake_root)
	if result == OK:
		result = ResourceSaver.save(packed, path)
	_bake_root.free()
	_bake_root = null
	_tile_batch = null
	if result == OK:
		print("Baked ", path)
	return result

func _exit_tree() -> void:
	for layout in _layout_cache.values():
		if is_instance_valid(layout):
			layout.free()
	_layout_cache.clear()

func _record(item: Node, label: String) -> void:
	_tile_batch = null
	item.name = ("%s_%03d" % [label, _bake_root.get_child_count()]).validate_node_name()
	_bake_root.add_child(item)
	item.owner = _bake_root

func capture_airport_tile(id: int, at: Vector2) -> bool:
	if _bake_root == null or id < 0 or id > 4 or at != at.snapped(Vector2(32,32)):
		return false
	if _tile_batch == null:
		var layer := TileMapLayer.new()
		layer.tile_set = AIRPORT_TILES
		_record(layer, "Floor")
		_tile_batch = layer
	_tile_batch.set_cell(Vector2i(at/32.0), 0, Vector2i(id*4,0))
	return true

func paint_texture_rect_region(texture: Texture2D, rect: Rect2, source: Rect2, tint: Color = Color.WHITE, transpose: bool = false, clip_uv: bool = true) -> void:
	if _bake_root == null:
		draw_texture_rect_region(texture,rect,source,tint,transpose,clip_uv)
		return
	if texture == null:
		return
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = source
	var item := TextureRect.new()
	item.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	item.texture = atlas
	item.position = rect.position
	item.size = rect.size.abs()
	item.flip_h = rect.size.x < 0
	item.flip_v = rect.size.y < 0
	item.modulate = tint
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.set_meta("transpose",transpose)
	item.set_meta("clip_uv",clip_uv)
	_record(item,texture.resource_path.get_file().get_basename() if not texture.resource_path.is_empty() else "AtlasSprite")

func paint_texture_rect(texture: Texture2D, rect: Rect2, tiled: bool, tint: Color = Color.WHITE, transpose: bool = false) -> void:
	if _bake_root == null:
		draw_texture_rect(texture,rect,tiled,tint,transpose)
		return
	if texture == null:
		return
	var item := TextureRect.new()
	item.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	item.texture = texture
	item.position = rect.position
	item.size = rect.size.abs()
	item.flip_h = rect.size.x < 0
	item.flip_v = rect.size.y < 0
	item.modulate = tint
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.set_meta("tiled",tiled)
	item.set_meta("transpose",transpose)
	if tiled:
		item.stretch_mode = TextureRect.STRETCH_TILE
	_record(item,texture.resource_path.get_file().get_basename() if not texture.resource_path.is_empty() else "Texture")

func paint_texture(texture: Texture2D, at: Vector2, tint: Color = Color.WHITE) -> void:
	if _bake_root == null:
		if texture != null:
			draw_texture(texture,at,tint)
		return
	if texture != null:
		paint_texture_rect(texture,Rect2(at,texture.get_size()),false,tint)

func paint_rect(rect: Rect2, tint: Color, filled: bool = true, width: float = -1.0, antialiased: bool = false) -> void:
	if _bake_root == null:
		draw_rect(rect,tint,filled,width,antialiased)
		return
	if not filled:
		var edge := Line2D.new()
		edge.position = rect.position
		edge.points = PackedVector2Array([Vector2.ZERO,Vector2(rect.size.x,0),rect.size,Vector2(0,rect.size.y),Vector2.ZERO])
		edge.width = maxf(1.0,width)
		edge.default_color = tint
		edge.antialiased = antialiased
		_record(edge,"Outline")
		return
	var item := ColorRect.new()
	item.position = rect.position
	item.size = rect.size
	item.color = tint
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_record(item,"Colour")

func paint_string(font: Font, at: Vector2, message: String, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1, font_size: int = 16, tint: Color = Color.WHITE) -> void:
	if _bake_root == null:
		draw_string(font,at,message,alignment,width,font_size,tint)
		return
	var item := Label.new()
	item.text = message
	if not font.resource_path.is_empty():
		item.add_theme_font_override("font",font)
	item.add_theme_font_size_override("font_size",font_size)
	item.add_theme_color_override("font_color",tint)
	item.horizontal_alignment = alignment
	item.position = at-Vector2(0,font.get_ascent(font_size))
	item.clip_text = width >= 0
	item.size = Vector2(width if width >= 0 else font.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x, font.get_height(font_size))
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.set_meta("unbounded_width",width < 0)
	_record(item,"Sign")

func paint_line(from: Vector2, to: Vector2, tint: Color, width: float = -1, antialiased: bool = false) -> void:
	if _bake_root == null:
		draw_line(from,to,tint,width,antialiased)
		return
	var item := Line2D.new()
	item.points = PackedVector2Array([from,to])
	item.default_color = tint
	item.width = maxf(1.0,width)
	item.antialiased = antialiased
	_record(item,"Line")

func _replay(node: Node, offset: Vector2, inherited_tint: Color) -> void:
	if node is CanvasItem and not node.visible:
		return
	var at := offset
	var tint := inherited_tint
	if node is CanvasItem:
		tint *= node.modulate
	if node is Node2D:
		at += (node as Node2D).position
	elif node is Control:
		at += (node as Control).position
	var own_tint := tint
	if node is CanvasItem:
		own_tint *= node.self_modulate
	if node is TextureRect:
		var item := node as TextureRect
		var texture := item.texture
		if texture != null:
			var dimensions := item.size * Vector2(-1 if item.flip_h else 1,-1 if item.flip_v else 1)
			var dest := Rect2(at,dimensions)
			if texture is AtlasTexture:
				var atlas := texture as AtlasTexture
				draw_texture_rect_region(atlas.atlas,dest,atlas.region,own_tint,bool(item.get_meta("transpose",false)),bool(item.get_meta("clip_uv",true)))
			else:
				draw_texture_rect(texture,dest,bool(item.get_meta("tiled",false)),own_tint,bool(item.get_meta("transpose",false)))
	elif node is ColorRect:
		var item := node as ColorRect
		draw_rect(Rect2(at,item.size),item.color*own_tint)
	elif node is Label:
		var item := node as Label
		var font := item.get_theme_font("font")
		var size_px := item.get_theme_font_size("font_size")
		draw_string(font,at+Vector2(0,font.get_ascent(size_px)),item.text,item.horizontal_alignment,-1.0 if item.get_meta("unbounded_width",false) else item.size.x,size_px,item.get_theme_color("font_color")*own_tint)
	elif node is Line2D:
		var item := node as Line2D
		var points := PackedVector2Array()
		for point in item.points:
			points.append(at+point)
		if points.size() >= 2:
			draw_polyline(points,item.default_color*own_tint,item.width,item.antialiased)
	elif node is TileMapLayer:
		var layer := node as TileMapLayer
		if layer.tile_set != null:
			for cell in layer.get_used_cells():
				var source_id := layer.get_cell_source_id(cell)
				if source_id < 0 or not layer.tile_set.has_source(source_id):
					continue
				var source := layer.tile_set.get_source(source_id) as TileSetAtlasSource
				if source == null:
					continue
				var coords := layer.get_cell_atlas_coords(cell)
				var region := source.get_tile_texture_region(coords)
				var alternative := layer.get_cell_alternative_tile(cell)
				var dimensions := Vector2(region.size)*Vector2(-1 if alternative & 0x1000 else 1,-1 if alternative & 0x2000 else 1)
				var dest := Rect2(at+layer.map_to_local(cell)-Vector2(region.size)*0.5,dimensions)
				draw_texture_rect_region(source.texture,dest,region,own_tint,bool(alternative & 0x4000))
	for child in node.get_children():
		_replay(child,at,tint)
