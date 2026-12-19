shader_type canvas_item;
render_mode unshaded;
// A narrow, broken strand of hill cloud, evaluated on the game's pixel grid.
// Alpha dies away on every edge; the mountain panorama itself is never tinted.
float hash21(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1137));
	p += dot(p, p.yx + 19.19);
	return fract((p.x + p.y) * p.x);
}
float noise2(vec2 p){
	vec2 a=floor(p),f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash21(a),hash21(a+vec2(1.,0.)),f.x),mix(hash21(a+vec2(0.,1.)),hash21(a+vec2(1.)),f.x),f.y);
}
void fragment(){
	vec2 p = floor(UV*vec2(152.0,28.0))/vec2(152.,28.);
	float x = p.x;
	float fine = noise2(p*vec2(18.,5.)+vec2(-TIME*.04,1.3));
	float bank = noise2(vec2(x*6.,1.3-TIME*.016));
	float axis = .59-.27*x+.11*sin(8.5*x+.4)+.18*(bank-.5);
	float width = (.095+.18*bank)*sin(3.14159*clamp(x,0.,1.));
	float depth = 1.-smoothstep(.0,max(.025,width),abs(p.y-axis+.07*(fine-.5)));
	float breaks = mix(.52,1.0,noise2(vec2(x*8.+1.8,.64)));
	float alpha = floor(max(0.,depth*breaks)*12.)/12.;
	vec3 shade = mix(vec3(.64,.73,.79),vec3(.96,.97,.95),smoothstep(.24,.94,depth+.44*(fine-.5)));
	COLOR = vec4(shade,alpha*.77*COLOR.a);
}
