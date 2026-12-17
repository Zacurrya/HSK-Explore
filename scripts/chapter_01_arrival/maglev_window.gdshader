shader_type canvas_item;
render_mode unshaded;

// Perspective-correct the narrow side panes without warping the city strip.
// A small stationary glass tint is separate from both moving exterior layers.
uniform float phase = 0.0;
uniform float motion = 1.0;

void fragment() {
	vec2 pane = (UV - REGION_RECT.xy) / REGION_RECT.zw;
	float along = pane.x * 0.31 + (pane.y - 0.5) * (0.03 * motion);
	float y = clamp(pane.y * 0.42 + 0.067, 0.0, 0.5 - TEXTURE_PIXEL_SIZE.y);
	vec4 distant = texture(TEXTURE, vec2(fract(along + phase + motion * TIME * 0.065), y));
	vec4 near_rail = texture(TEXTURE, vec2(fract(along + phase + motion * TIME * 0.21), y + 0.5));
	vec3 exterior = mix(distant.rgb, near_rail.rgb, near_rail.a);
	COLOR = vec4(mix(exterior, vec3(0.13, 0.24, 0.32), 0.16), 1.0);
}
