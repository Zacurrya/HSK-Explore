shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;

// Work at the 360-line game scale so the outline stays legible on larger displays.
uniform sampler2D paint : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 ink : source_color = vec4(0.12, 0.105, 0.17, 1.0);
uniform float line_width : hint_range(0.5, 2.0) = 1.15;
uniform float depth_threshold : hint_range(0.05, 1.0) = 0.3;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float view_depth(vec2 uv, mat4 inverse_projection) {
	float raw_depth = texture(depth, uv).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		vec3 clip = vec3(uv, raw_depth) * 2.0 - 1.0;
	#else
		vec3 clip = vec3(uv * 2.0 - 1.0, raw_depth);
	#endif
	vec4 point = inverse_projection * vec4(clip, 1.0);
	return -point.z / point.w;
}

void fragment() {
	vec2 step_uv = vec2(1.0 / VIEWPORT_SIZE.x, 1.0 / VIEWPORT_SIZE.y)
		* max(1.0, VIEWPORT_SIZE.y / 360.0) * line_width;
	float center = view_depth(SCREEN_UV, INV_PROJECTION_MATRIX);
	float behind = max(
		max(view_depth(SCREEN_UV + vec2(step_uv.x, 0.0), INV_PROJECTION_MATRIX),
			view_depth(SCREEN_UV - vec2(step_uv.x, 0.0), INV_PROJECTION_MATRIX)),
		max(view_depth(SCREEN_UV + vec2(0.0, step_uv.y), INV_PROJECTION_MATRIX),
			view_depth(SCREEN_UV - vec2(0.0, step_uv.y), INV_PROJECTION_MATRIX))
	);
	float contour = smoothstep(depth_threshold, depth_threshold * 1.4, behind - center);
	ALBEDO = mix(texture(paint, SCREEN_UV).rgb, ink.rgb, contour * 0.9);
}
