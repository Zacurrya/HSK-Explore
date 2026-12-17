shader_type canvas_item;
render_mode unshaded, blend_mix;

// Keep the dark single-pixel silhouette off the spheres' existing mullions.
void fragment() {
	vec2 d = TEXTURE_PIXEL_SIZE;
	vec2 centre = (floor(UV / d) + vec2(0.5)) * d;
	vec4 fill = texture(TEXTURE, centre);
	float edge = max(max(texture(TEXTURE, centre + vec2(d.x,0.0)).a,
		texture(TEXTURE, centre - vec2(d.x,0.0)).a),
		max(texture(TEXTURE, centre + vec2(0.0,d.y)).a,
		texture(TEXTURE, centre - vec2(0.0,d.y)).a));
	if (fill.a <= 0.015) {
		COLOR = vec4(0.16,0.12,0.20,smoothstep(0.35,0.90,edge)*0.82);
	} else {
		COLOR = fill;
	}
}
