shader_type canvas_item;
render_mode unshaded, blend_mix;

// Silhouette ink only, in the 3D viewport's native source pixels.
// The atlas/material colors and the whole interior of the model stay untouched.
uniform vec4 warm_ink : source_color = vec4(0.255, 0.157, 0.109, 0.94);

void fragment() {
	vec2 d = TEXTURE_PIXEL_SIZE;
	vec2 center = (floor(UV / d) + vec2(0.5)) * d;
	vec4 surface = texture(TEXTURE, center);
	float horizontal = max(texture(TEXTURE, center + vec2(d.x, 0.0)).a,
		texture(TEXTURE, center - vec2(d.x, 0.0)).a);
	float vertical = max(texture(TEXTURE, center + vec2(0.0, d.y)).a,
		texture(TEXTURE, center - vec2(0.0, d.y)).a);
	float neighbours = max(horizontal, vertical);
	float ink_coverage = smoothstep(0.25, 0.86, neighbours) * warm_ink.a;
	if (surface.a < 0.08) {
		COLOR = vec4(warm_ink.rgb, ink_coverage);
	} else {
		COLOR = surface;
	}
}
