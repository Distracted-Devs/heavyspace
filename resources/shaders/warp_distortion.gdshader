// Gaussian warp distortion by HalconVengador, ported to a canvas_item shader
// and centred on a point on screen.
shader_type canvas_item;

uniform sampler2D screen_texture : source_color, hint_screen_texture, repeat_disable, filter_nearest;
uniform float gaussian_sigma : hint_range(0.1, 1.0) = 0.3;
uniform float power : hint_range(-2.0, 2.0) = 0.0;
uniform vec2 centre = vec2(0.5);

void fragment() {
	vec2 uv = SCREEN_UV;
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 away = uv - centre;
	vec2 corrected = vec2(away.x * aspect, away.y);
	float dist_sq = dot(corrected, corrected);
	float gauss = exp(-dist_sq / (2.0 * gaussian_sigma * gaussian_sigma));
	vec2 offset = away * gauss * power;
	COLOR = vec4(texture(screen_texture, uv - offset).rgb, 1.0);
}
