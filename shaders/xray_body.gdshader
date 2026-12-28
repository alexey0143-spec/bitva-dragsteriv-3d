shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec4 base_color : source_color = vec4(0.10, 0.55, 0.85, 0.10);
uniform vec4 rim_color : source_color = vec4(0.25, 0.90, 1.0, 0.82);
uniform float fresnel_power : hint_range(0.5, 6.0) = 2.2;

void fragment() {
	vec3 nrm = FRONT_FACING ? normalize(NORMAL) : -normalize(NORMAL);
	float ndotv = clamp(dot(nrm, normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, fresnel_power);
	vec3 col = mix(base_color.rgb, rim_color.rgb, fresnel);
	float alpha = clamp(base_color.a + fresnel * rim_color.a, 0.05, 0.88);
	ALBEDO = col;
	ALPHA = FRONT_FACING ? alpha : alpha * 0.55;
}
