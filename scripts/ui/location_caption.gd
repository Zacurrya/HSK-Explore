extends Label

func _init(location: String) -> void:
	text = location.to_upper()
	horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_theme_font_size_override("font_size",12)
	add_theme_color_override("font_color",Color("#fff2d6"))
	add_theme_color_override("font_outline_color",Color("#172235"))
	add_theme_constant_override("outline_size",3)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
