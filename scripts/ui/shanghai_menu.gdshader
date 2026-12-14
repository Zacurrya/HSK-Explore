shader_type canvas_item;
render_mode unshaded;

uniform sampler2D clouds : source_color, repeat_enable, filter_nearest;

float noise_at(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(.1031, .1030, .0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	// Leave sky above the spires and room beside the river for the menu.
	vec2 city_uv = (UV - vec2(.145,.145)) / .855;
	vec3 city = texture(TEXTURE, clamp(city_uv,0.0,1.0)).rgb;
	vec3 night = vec3(.019,.025,.166) + UV.y * vec3(.022,.026,.11);
	vec2 px = floor(UV * vec2(2560.,1440.));
	float star = noise_at(floor(px / 2.0));
	if (star > .9989) {
		night += vec3(.54,.63,.84) * (.55+.23*sin(TIME*1.4+star*40000.));
	}
	float blend = smoothstep(.0,.055,city_uv.y)*smoothstep(.0,.105,city_uv.x);
	vec3 scene = mix(night,city,blend);
	// The skyline is opaque. Only the deep indigo sky admits drifting clouds.
	if (UV.y < .5) {
		float sky = (1.0-smoothstep(.083,.165,max(scene.r,scene.g))) * (1.0-smoothstep(.39,.5,UV.y));
		vec2 drift = vec2(TIME/180.,0.);
		vec4 high = texture(clouds,UV*vec2(1.,1.6)-drift);
		vec4 low = texture(clouds,UV*vec2(1.,1.6)+vec2(.35,-.23)-2.0*drift);
		scene = mix(scene,high.rgb,high.a*sky);
		scene = mix(scene,low.rgb,low.a*sky*.66*smoothstep(.15,.22,UV.y));
	}
	if (UV.y > .75) {
		// Broken highlights follow the existing bright reflections.
		float wave = noise_at(vec2(floor(px.x / 6.),px.y));
		scene += scene * .13 * sin(wave*100. + 2.*TIME) * smoothstep(.75,.84,UV.y);
	}
	COLOR = vec4(scene,1.);
}
