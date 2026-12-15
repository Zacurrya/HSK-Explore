shader_type canvas_item;
render_mode unshaded;
uniform float viewport_width = 640.0;
uniform vec4 shade_color : source_color = vec4(0.078431, 0.133333, 0.239216, 1.0);

void fragment() {
	// Match the original 80-strip gradient relative to the centered 640px menu.
	float menu_x = floor((viewport_width - 640.0) * 0.5);
	float x = floor(UV.x * 80.0) * viewport_width / 80.0;
	float opacity = clamp(1.08 - (x - menu_x) / 334.0, 0.0, 0.96);
	COLOR = vec4(shade_color.rgb, opacity);
}
