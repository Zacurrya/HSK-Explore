shader_type canvas_item;
render_mode unshaded;

uniform float time_s = 0.0;

// Only the middle channel moves. Coordinates in this 672×378 painting
// follow the banks, so the near promenade and far roofs remain stationary.
void fragment() {
	vec2 p = floor(UV * vec2(672.0,378.0));
	float river = smoothstep(5.0,20.0,p.y-(221.0-0.105*p.x))
		* smoothstep(5.0,22.0,510.0-0.39*p.x-p.y);
	// Advect the small freighter and its wake north along the curve.
	vec2 local = p-vec2(320.0,281.0)-vec2(2.6,-0.8)*time_s;
	float hull = (1.0-smoothstep(31.0,58.0,abs(local.x))) *
		(1.0-smoothstep(7.0,21.0,abs(local.y+local.x*0.30)));
	vec2 drift = round(vec2(2.6,-0.8)*time_s);
	vec2 delta = round(drift*hull);
	vec4 tone = texture(TEXTURE, UV-delta/vec2(672.0,378.0));
	// Short horizontal bands catch and release warm glints, without
	// disturbing the silhouettes or adding a noisy full-screen filter.
	float sparkle = sin(time_s*3.3+p.y*8.1+floor(p.x*0.18)*0.7);
	float light = river * smoothstep(0.52,0.9,tone.r) * (1.0-hull);
	COLOR = vec4(tone.rgb+vec3(0.13,0.11,0.06)*sparkle*light,tone.a);
}
