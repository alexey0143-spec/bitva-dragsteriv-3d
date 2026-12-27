shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec4 tint_color : source_color = vec4(0.15, 0.95, 0.65, 1.0);
uniform float pulse_speed : hint_range(0.5, 10.0) = 4.5;
uniform float emission_strength : hint_range(0.0, 4.0) = 1.45;

void fragment() {
	float pulse = 0.55 + 0.45 * sin(TIME * pulse_speed);
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - ndotv, 1.8);
	ALBEDO = mix(vec3(0.75, 0.82, 0.86), tint_color.rgb, 0.45);
	METALLIC = 0.75;
	ROUGHNESS = 0.25;
	EMISSION = tint_color.rgb * (0.25 + rim * 0.85) * pulse * emission_strength;
}
