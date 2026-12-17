shader_type canvas_item;
render_mode unshaded;

// One texel at the same resolution as the actor artwork, independent of the
// window's display scale. Only transparent neighbours receive silhouette ink.
uniform vec4 ink : source_color = vec4(0.15, 0.105, 0.17, 1.0);

void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	vec2 dx = vec2(TEXTURE_PIXEL_SIZE.x, 0.0);
	vec2 dy = vec2(0.0, TEXTURE_PIXEL_SIZE.y);
	float sides = max(texture(TEXTURE, UV - dx).a, texture(TEXTURE, UV + dx).a);
	float caps = max(texture(TEXTURE, UV - dy).a, texture(TEXTURE, UV + dy).a);
	if (texel.a < 0.5 && max(sides, caps) > 0.5) {
		COLOR = ink;
	} else {
		COLOR = texel;
	}
}
