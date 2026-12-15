shader_type canvas_item;
render_mode unshaded;
uniform float viewport_width = 640.0;

void fragment() {
	// Match the original 80-strip gradient relative to the centered 640px menu.
	float menu_x = floor((viewport_width - 640.0) * 0.5);
	float x = floor(UV.x * 80.0) * viewport_width / 80.0;
	float opacity = clamp(1.08 - (x - menu_x) / 334.0, 0.0, 0.96);
	COLOR = vec4(vec3(20.0, 34.0, 61.0) / 255.0, opacity);
}
