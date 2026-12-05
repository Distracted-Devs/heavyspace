shader_type canvas_item;

uniform sampler2D screen_texture : source_color, hint_screen_texture, repeat_disable, filter_linear;
uniform float amount = 0.0;
uniform vec2 centre = vec2(0.5);

void fragment() {
	vec2 split = (SCREEN_UV - centre) * amount;
	float red = texture(screen_texture, SCREEN_UV - split).r;
	float green = texture(screen_texture, SCREEN_UV).g;
	float blue = texture(screen_texture, SCREEN_UV + split).b;
	COLOR = vec4(red, green, blue, 1.0);
}
