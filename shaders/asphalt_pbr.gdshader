shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 base_color : source_color = vec4(0.13, 0.135, 0.15, 1.0);
uniform vec4 line_center_color : source_color = vec4(0.94, 0.76, 0.14, 1.0);
uniform vec4 line_edge_color : source_color = vec4(0.92, 0.93, 0.95, 1.0);

uniform float base_roughness : hint_range(0.05, 1.0) = 0.78;
uniform float grain_scale : hint_range(0.05, 4.0) = 0.65;
uniform float normal_strength : hint_range(0.0, 1.5) = 0.35;
uniform float rubber_strength : hint_range(0.0, 1.0) = 0.85;
uniform float lane_offset : hint_range(1.0, 8.0) = 3.0;
uniform float edge_line_x : hint_range(3.0, 14.0) = 6.8;
// 0 = solid center, 1 = dashed center, 2 = runway wide dashed, 3 = double yellow
uniform int marking_mode = 0;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;
uniform float slab_grid : hint_range(0.0, 1.0) = 0.0;
uniform float dust_edge : hint_range(0.0, 1.0) = 0.0;
uniform vec4 dust_color : source_color = vec4(0.72, 0.56, 0.36, 1.0);

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Keep UVs bounded so FP16 mobile GPUs stay razor-sharp even at Z = 2300m
	vec2 w_mod = mod(v_world_pos.xz, 64.0);
	// Strictly 2 texture lookups, zero loops
	vec3 g_fine = texture(grain_tex, w_mod * grain_scale).rgb;
	float g_macro = texture(grain_tex, w_mod * 0.0625).b;

	vec3 col = base_color.rgb * mix(0.84, 1.14, g_fine.r);
	float rough = clamp(base_roughness + (g_fine.r - 0.5) * 0.16 + (g_macro - 0.5) * 0.10, 0.06, 0.98);
	float spec = 0.50;
	float met = 0.0;

	// Concrete expansion joints (Airfield runway & drag launch pad)
	if (slab_grid > 0.01) {
		vec2 cell = abs(fract(v_world_pos.xz / vec2(6.0, 7.5)) - 0.5);
		float seam_line = smoothstep(0.484, 0.498, max(cell.x, cell.y)) * slab_grid;
		col = mix(col, col * 0.48, seam_line * 0.75);
		rough = mix(rough, 0.95, seam_line);
	}

	// Sticky VHT launch zone & dual tire tracks in each lane
	if (rubber_strength > 0.01) {
		float d_lane = abs(abs(v_world_pos.x) - lane_offset);
		float wheel_grooves = exp(-((d_lane - 0.76) * (d_lane - 0.76)) * 5.2);
		float lane_core = exp(-(d_lane * d_lane) * 0.65) * 0.35;
		float start_prep = 1.0 - smoothstep(20.0, 220.0, max(0.0, v_world_pos.z));
		float rub = clamp((wheel_grooves * 0.85 + lane_core) * rubber_strength * (0.65 + 0.55 * g_macro + 0.45 * start_prep), 0.0, 0.95);
		col = mix(col, vec3(0.035, 0.035, 0.04), rub * 0.78);
		rough = mix(rough, 0.32 - start_prep * 0.10, rub * 0.68);
	}

	// Desert wind-blown sand along road shoulders
	if (dust_edge > 0.01) {
		float shoulder = smoothstep(edge_line_x - 2.2, edge_line_x + 0.9, abs(v_world_pos.x));
		float dust_m = clamp(shoulder * dust_edge * (0.55 + 0.65 * g_macro), 0.0, 0.88);
		col = mix(col, dust_color.rgb, dust_m);
		rough = mix(rough, 0.94, dust_m);
	}

	// Crisp painted lane & edge markings (weathered slightly by fine grain)
	float edge_d = abs(abs(v_world_pos.x) - edge_line_x);
	float edge_w = (marking_mode == 2) ? 0.17 : 0.11;
	float edge_mask = 1.0 - smoothstep(edge_w - 0.02, edge_w + 0.02, edge_d);

	float center_mask = 0.0;
	float ax = abs(v_world_pos.x);
	if (marking_mode == 0) {
		center_mask = 1.0 - smoothstep(0.09, 0.12, ax);
	} else if (marking_mode == 1) {
		float dash = step(0.62, fract(v_world_pos.z / 24.0));
		center_mask = (1.0 - smoothstep(0.09, 0.12, ax)) * dash;
	} else if (marking_mode == 2) {
		float dash_rw = step(0.54, fract(v_world_pos.z / 30.0));
		center_mask = (1.0 - smoothstep(0.20, 0.24, ax)) * dash_rw;
	} else {
		float dbl = abs(ax - 0.21);
		center_mask = 1.0 - smoothstep(0.065, 0.095, dbl);
	}

	float paint_wear = clamp(0.78 + 0.28 * g_fine.r, 0.55, 1.0);
	col = mix(col, line_edge_color.rgb, edge_mask * paint_wear);
	col = mix(col, line_center_color.rgb, center_mask * paint_wear);
	float line_any = max(edge_mask, center_mask);
	rough = mix(rough, 0.48, line_any * 0.7);

	// Wet night highway puddles & glossy reflections
	float nrm_scale = normal_strength;
	if (wetness > 0.01) {
		float puddle = smoothstep(0.34, 0.68, g_macro) * wetness;
		col *= mix(1.0, 0.50, wetness * 0.75 + puddle * 0.25);
		rough = mix(rough * 0.46, 0.075, puddle);
		spec = mix(0.68, 0.96, puddle);
		met = puddle * 0.15;
		nrm_scale *= (1.0 - puddle * 0.85);
	}

	vec2 dxy = (vec2(g_fine.r, g_fine.g) - vec2(0.5)) * nrm_scale;
	ALBEDO = col;
	ROUGHNESS = clamp(rough, 0.05, 0.98);
	METALLIC = met;
	SPECULAR = spec;
	NORMAL_MAP = normalize(vec3(dxy.x, dxy.y, 1.0)) * 0.5 + 0.5;
}
