shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 clay : source_color = vec4(.24,.31,.34,1.);
varying vec3 tile_pos;
varying vec3 tile_normal;
void vertex() {tile_pos=VERTEX; tile_normal=NORMAL;}
void fragment(){
	// Rounded cap tiles run downhill; shallow staggered overlaps run across them.
	bool end_face = abs(tile_normal.x) > abs(tile_normal.z);
	float across = (end_face ? tile_pos.z : tile_pos.x) * 7.0;
	float slope = max(abs(tile_pos.x)*.80,abs(tile_pos.z)) + tile_pos.y*.53;
	float u = fract(across);
	float course = fract(slope*5.2+mod(floor(across),2.0)*.13);
	float shade = 1.0;
	if (u<.15) shade=.68;
	else if (u<.38) shade=1.23;
	if (course<.13) shade*=.82;
	float tile_tone=fract(sin(dot(vec2(floor(across),floor(slope*5.2)),vec2(31.9,76.7)))*2156.);
	ALBEDO=clay.rgb*(shade+(tile_tone-.5)*.09);
}
