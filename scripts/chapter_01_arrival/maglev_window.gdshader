shader_type canvas_item;
render_mode unshaded;

// Each side sees the same direction of travel from opposite seats. The
// foreground guideway moves faster than the apartment lights behind it.
uniform float phase = 0.0;
uniform float motion = 1.0;

void fragment() {
	float y = clamp(UV.y, 0.0, 0.5 - TEXTURE_PIXEL_SIZE.y);
	vec4 distant = texture(TEXTURE, vec2(fract(UV.x + phase + motion * TIME * 0.075), y));
	vec4 near_rail = texture(TEXTURE, vec2(fract(UV.x + phase + motion * TIME * 0.34), y + 0.5));
	COLOR = mix(distant, near_rail, near_rail.a);
}
