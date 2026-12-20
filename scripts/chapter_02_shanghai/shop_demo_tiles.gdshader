shader_type spatial;
render_mode unshaded;

uniform vec4 tile : source_color = vec4(0.73, 0.79, 0.74, 1.0);
uniform vec4 alternate : source_color = vec4(0.69, 0.76, 0.72, 1.0);
uniform vec4 grout : source_color = vec4(0.54, 0.65, 0.61, 1.0);
uniform float tile_size = 1.6;
varying vec2 local_floor;

void vertex() {
	local_floor = VERTEX.xz;
}

void fragment() {
	vec2 grid = local_floor / tile_size;
	vec2 within = fract(grid);
	vec2 edge = min(within, 1.0 - within);
	float checker = mod(floor(grid.x) + floor(grid.y), 2.0);
	ALBEDO = mix(grout.rgb, mix(tile.rgb, alternate.rgb, checker),
		step(0.016, min(edge.x, edge.y)));
}
