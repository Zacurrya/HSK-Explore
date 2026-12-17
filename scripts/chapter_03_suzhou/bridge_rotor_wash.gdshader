shader_type canvas_item;
render_mode unshaded;

// Frame bounds address the black/gold cel in the shared portrait sheet.
// Inverse sampling makes the cloth trail in the wind without shifting the face.
uniform float wind : hint_range(0.0, 1.0) = 0.0;
uniform float phase = 0.0;
uniform vec2 sheet_uv_to_frame = vec2(2.0, 1.0);
uniform vec2 frame_start = vec2(0.5, 0.0);

// Transparent overscan leaves space for the longest fabric tips to swing.
void vertex() {
	VERTEX *= vec2(1.40, 1.21);
}

void fragment() {
	vec2 p = (UV - frame_start) * sheet_uv_to_frame;
	p = (p - 0.5) * vec2(1.40, 1.21) + 0.5;
	float hair = (1.0 - smoothstep(0.26, 0.40, p.y)) * smoothstep(0.06, 0.31, abs(p.x - 0.5));
	float cloth = smoothstep(0.43, 0.68, p.y) * smoothstep(0.09, 0.37, abs(p.x - 0.5));
	vec2 push = vec2(
		hair * (0.088 + 0.052 * sin(phase * 12.7 + p.y * 41.0)) +
		cloth * (0.113 + 0.066 * sin(phase * 9.4 + p.y * 21.0 - p.x * 8.0)),
		-hair * (0.035 + 0.033 * sin(phase * 12.0 + p.x * 32.0)) +
		cloth * (0.047 * sin(phase * 8.3 - p.x * 15.0 + p.y * 8.0) - 0.026)
	) * wind;
	vec2 src = p - push;
	if (any(lessThan(src, vec2(0.0))) || any(greaterThanEqual(src, vec2(1.0)))) {
		COLOR = vec4(0.0);
	} else {
		COLOR = texture(TEXTURE, frame_start + src / sheet_uv_to_frame);
	}
}
