// Motion lines by Haizlbliek, centred on a point on screen and faded by an
// opacity.
shader_type canvas_item;

uniform float speed_scale = 16.0;
uniform float clip_position = 0.2;
uniform float opacity = 0.0;
uniform vec2 centre = vec2(0.5);

float random(vec2 uv) {
	return fract(sin(dot(uv, vec2(12.9898, 78.233))) * 43758.5453123);
}

void fragment() {
	vec2 pos = UV - centre;
	float theta = round(64.0 * atan(pos.y, pos.x));
	float dist = length(pos);
	float start = random(vec2(theta));
	float band = round(dist * 4.0 - TIME * speed_scale + 8.0 * start);
	bool lit = dist > clip_position + start * 0.3
			&& random(vec2(theta, band)) < 0.02;
	COLOR.a = lit ? COLOR.a * opacity : 0.0;
}
