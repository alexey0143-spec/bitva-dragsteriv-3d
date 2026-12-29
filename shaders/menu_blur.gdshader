shader_type canvas_item;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;
uniform float blur_radius : hint_range(0.0, 6.0) = 2.4;
uniform float dark_tint : hint_range(0.0, 0.85) = 0.28;
uniform float vignette_strength : hint_range(0.0, 0.85) = 0.44;

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * blur_radius;
	vec4 col = texture(SCREEN_TEXTURE, SCREEN_UV) * 0.24;
	col += texture(SCREEN_TEXTURE, SCREEN_UV + vec2(px.x, 0.0)) * 0.12;
	col += texture(SCREEN_TEXTURE, SCREEN_UV - vec2(px.x, 0.0)) * 0.12;
	col += texture(SCREEN_TEXTURE, SCREEN_UV + vec2(0.0, px.y)) * 0.12;
	col += texture(SCREEN_TEXTURE, SCREEN_UV - vec2(0.0, px.y)) * 0.12;
	col += texture(SCREEN_TEXTURE, SCREEN_UV + vec2(px.x, px.y) * 1.4) * 0.07;
	col += texture(SCREEN_TEXTURE, SCREEN_UV + vec2(-px.x, px.y) * 1.4) * 0.07;
	col += texture(SCREEN_TEXTURE, SCREEN_UV + vec2(px.x, -px.y) * 1.4) * 0.07;
	col += texture(SCREEN_TEXTURE, SCREEN_UV + vec2(-px.x, -px.y) * 1.4) * 0.07;

	vec2 d = UV - vec2(0.5);
	float vig = clamp(dot(d, d) * 2.2 * vignette_strength, 0.0, 0.85);
	float shade = clamp(1.0 - dark_tint - vig, 0.12, 1.0);
	COLOR = vec4(col.rgb * shade, 1.0);
}
