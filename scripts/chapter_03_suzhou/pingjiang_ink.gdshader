shader_type canvas_item;
render_mode unshaded, blend_mix;

// Pick up the plum eave and cool stone joint from the painted north bank.
// A single native texel outside the silhouette, never a trace of every brick.
uniform vec4 eave : source_color = vec4(0.137, 0.122, 0.200, 0.94);
uniform vec4 joint : source_color = vec4(0.247, 0.318, 0.329, 0.95);

void fragment() {
	vec2 d = TEXTURE_PIXEL_SIZE;
	vec2 center = (floor(UV / d) + 0.5) * d;
	vec4 paint = texture(TEXTURE, center);
	if (paint.a < 0.5) {
		vec4 l = texture(TEXTURE, center - vec2(d.x, 0.0));
		vec4 r = texture(TEXTURE, center + vec2(d.x, 0.0));
		vec4 u = texture(TEXTURE, center - vec2(0.0, d.y));
		vec4 b = texture(TEXTURE, center + vec2(0.0, d.y));
		vec4 edge = max(max(l,r),max(u,b));
		// Cool ink next to pale coping; dark ink round the slates and timber.
		paint = mix(eave, joint, step(0.49, edge.g));
		paint.a *= edge.a;
	} else if (paint.b > paint.g && paint.g > paint.r && paint.b - paint.r < 0.075) {
		// Push the neutral blue slates toward the indigo of the adjacent 2D roof.
		paint.rgb += vec3(-0.024,-0.035,0.023);
	}
	COLOR = paint;
}
