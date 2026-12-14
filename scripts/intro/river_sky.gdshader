shader_type canvas_item;
render_mode unshaded;

void fragment() {
	// Fade into the panorama just above the tallest antenna.
	COLOR.a *= 1.0 - smoothstep(0.44, 0.70, UV.y);
}
