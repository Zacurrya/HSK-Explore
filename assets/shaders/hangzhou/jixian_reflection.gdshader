shader_type canvas_item;
render_mode unshaded;
void fragment(){
	// Sample the same live pavilion below the plinth, not another camera or a baked image.
	vec2 pix=UV*vec2(256.,148.);
	float row=floor(pix.y);
	float amplitude=1.+floor(pix.y/38.);
	float drift=floor(sin(floor((row+TIME*1.8)/3.)*1.39)*amplitude);
	vec2 sample_uv=vec2((pix.x+drift)/256.,(288.-1.16*row)/352.);
	vec4 reflection=texture(TEXTURE,sample_uv);
	float wash=fract(sin(floor(row*.7)*61.4)*7442.);
	float pier=step(48.,abs(pix.x-128.));
	COLOR=vec4(mix(vec3(.34,.47,.47),reflection.rgb,.46),reflection.a*pier*(.43-.22*UV.y)*step(.21,wash));
}
