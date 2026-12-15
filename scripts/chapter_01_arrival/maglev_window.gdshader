shader_type canvas_item;
render_mode unshaded;

// Four authored windows sample the same 640px panorama.
// Wrapping in the shader preserves the window rectangles and seat layering.
uniform float phase = 0.0;
void fragment() {
	vec2 uv = vec2(fract(UV.x * (126.0 / 640.0) + phase + TIME * (135.0 / 640.0)), UV.y);
	COLOR = texture(TEXTURE, uv);
}
