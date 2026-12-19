// Project the first four authored CityPlaza granite tiles onto the existing ground.
shader_type spatial;
render_mode unshaded;
uniform sampler2D paving_atlas : source_color, filter_nearest, repeat_disable;
uniform vec4 stone_average : source_color = vec4(0.77, 0.72, 0.65, 1.0);
varying vec2 surface_px;

void vertex() {
	surface_px = VERTEX.xz * 25.0;
}

void fragment() {
	vec2 atlas_px = mod(floor(surface_px), vec2(128.0, 32.0)) + 0.5;
	vec3 granite = texture(paving_atlas, atlas_px / vec2(textureSize(paving_atlas, 0))).rgb;
	// The distant joints go subpixel during the tilt; average them instead of shimmering.
	vec2 footprint = fwidth(surface_px);
	float distant = smoothstep(2.5, 18.0, max(footprint.x, footprint.y));
	ALBEDO = mix(granite, stone_average.rgb, distant);
}
