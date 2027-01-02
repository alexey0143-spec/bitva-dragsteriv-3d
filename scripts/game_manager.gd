extends Node

const GameData = preload("res://scripts/game_data.gd")
const SAVE_PATH: String = "user://gamegonka_3d_v1.json"
const SETTINGS_PATH: String = "user://settings.json"

var money: int = 2500
var current_car_id: String = "vaz_2107"
var owned_cars: Array = ["vaz_2107"]
var selected_tournament_id: String = "free"
var selected_distance_m: float = 500.0
var selected_map_id: String = "drag_strip"
var active_tournament_id: String = ""
var tournament_round: int = 1
var tournament_fee_paid: bool = false
var car_configs: Dictionary = {}

# Налаштування вільної гри та графіки (зберігаються у user://settings.json)
var freeroam_car_id: String = "vaz_2107"
var freeroam_max_tune: bool = false
var graphics_quality: String = "medium"
var show_fps: bool = false
var freeroam_gearbox: String = "auto"
var selected_circuit_track: String = "circuit_ring"
var circuit_return_scene: String = "res://scenes/main_menu.tscn"
var circuit_best_times: Dictionary = {}
var sound_enabled: bool = true
var sound_volume: float = 0.80
var free_shop: bool = false
var simready_loaded_count: int = 0

var _fps_layer: CanvasLayer = null
var _fps_label: Label = null
var _save_dirty: bool = false
var _save_timer: float = 0.0

func _ready() -> void:
	Engine.max_fps = 0
	OS.low_processor_usage_mode = false
	_ensure_car_config("vaz_2107")
	load_game()
	load_settings()
	_setup_fps_overlay()
	apply_viewport_quality()

func _process(delta: float) -> void:
	if _fps_label != null and _fps_label.visible:
		_fps_label.text = "FPS: %d" % Engine.get_frames_per_second()
	if _save_dirty:
		_save_timer -= delta
		if _save_timer <= 0.0:
			flush_save_now()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _save_dirty:
			flush_save_now()

func _setup_fps_overlay() -> void:
	if _fps_layer != null:
		return
	_fps_layer = CanvasLayer.new()
	_fps_layer.layer = 100
	_fps_label = Label.new()
	_fps_label.anchor_left = 1.0
	_fps_label.anchor_right = 1.0
	_fps_label.anchor_top = 0.0
	_fps_label.anchor_bottom = 0.0
	_fps_label.offset_left = -78.0
	_fps_label.offset_right = -6.0
	_fps_label.offset_top = 2.0
	_fps_label.offset_bottom = 18.0
	_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fps_label.add_theme_font_size_override("font_size", 11)
	_fps_label.add_theme_color_override("font_color", Color(1.0, 0.48, 0.08, 0.95))
	_fps_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.90))
	_fps_label.add_theme_constant_override("outline_size", 3)
	_fps_label.visible = show_fps
	_fps_layer.add_child(_fps_label)
	add_child(_fps_layer)

func _ensure_car_config(car_id: String) -> void:
	if not (car_configs.has(car_id) and car_configs[car_id] is Dictionary):
		car_configs[car_id] = {
			"installed": {},
			"owned_parts": [],
			"tuning": {"final_drive": 3.70, "tire_psi": 28.0},
			"paint_idx": 0,
			"best_time": 0.0
		}
	var cfg: Dictionary = car_configs[car_id] as Dictionary
	if not (cfg.get("installed") is Dictionary):
		cfg["installed"] = {}
	if not (cfg.get("owned_parts") is Array):
		cfg["owned_parts"] = []
	if not (cfg.get("tuning") is Dictionary):
		cfg["tuning"] = {"final_drive": 3.70, "tire_psi": 28.0}
	if not (cfg.get("styling") is Dictionary):
		cfg["styling"] = {}
	var sty: Dictionary = cfg["styling"] as Dictionary
	var sty_defaults: Dictionary = {
		"paint_finish": "metallic",
		"window_tint": 0.75,
		"headlight_idx": 0,
		"caliper_idx": 0,
		"neon_idx": 0,
		"rim_style": 0,
		"ride_height": 0.0,
		"camber_deg": 0.0,
		"spoiler_style": 0,
		"hood_exit": false,
		"wheelie_bar_vis": false,
		"parachute_vis": false
	}
	for sk: Variant in sty_defaults.keys():
		var sk_s: String = str(sk)
		if not sty.has(sk_s):
			sty[sk_s] = sty_defaults[sk_s]

	var installed: Dictionary = cfg["installed"] as Dictionary
	var owned: Array = cfg["owned_parts"] as Array
	for cat: String in GameData.PART_CATEGORIES:
		var cat_parts: Array = GameData.PARTS[cat] as Array
		var stock_part: Dictionary = cat_parts[0] as Dictionary
		var stock_id: String = str(stock_part["id"])
		if not owned.has(stock_id):
			owned.append(stock_id)
		var cur_pid: String = str(installed.get(cat, ""))
		var valid_pid: bool = false
		for p_var: Variant in cat_parts:
			if p_var is Dictionary and str((p_var as Dictionary)["id"]) == cur_pid:
				valid_pid = true
				break
		if not valid_pid:
			installed[cat] = stock_id

func get_current_car_data() -> Dictionary:
	return GameData.get_car_by_id(current_car_id)

func get_current_config() -> Dictionary:
	_ensure_car_config(current_car_id)
	return car_configs[current_car_id] as Dictionary

func get_installed_part(category: String) -> Dictionary:
	var cfg: Dictionary = get_current_config()
	var installed: Dictionary = cfg["installed"] as Dictionary
	var cat_parts: Array = GameData.PARTS[category] as Array
	var stock_part: Dictionary = cat_parts[0] as Dictionary
	var part_id: String = str(installed.get(category, stock_part["id"]))
	return GameData.get_part_by_id(category, part_id)

func is_part_owned(part_id: String) -> bool:
	var cfg: Dictionary = get_current_config()
	var owned: Array = cfg["owned_parts"] as Array
	return owned.has(part_id)

func buy_or_equip_part(category: String, part_id: String) -> bool:
	var cfg: Dictionary = get_current_config()
	var owned: Array = cfg["owned_parts"] as Array
	var installed: Dictionary = cfg["installed"] as Dictionary
	var part: Dictionary = GameData.get_part_by_id(category, part_id)
	if owned.has(part_id):
		installed[category] = part_id
		save_game()
		return true
	var price: int = 0 if free_shop else int(part["price"])
	if money < price:
		return false
	money -= price
	owned.append(part_id)
	installed[category] = part_id
	save_game()
	return true

func buy_or_select_car(car_id: String) -> bool:
	if owned_cars.has(car_id):
		current_car_id = car_id
		_ensure_car_config(car_id)
		save_game()
		return true
	var c: Dictionary = GameData.get_car_by_id(car_id)
	var price: int = 0 if free_shop else int(c["price"])
	if money < price:
		return false
	money -= price
	owned_cars.append(car_id)
	current_car_id = car_id
	_ensure_car_config(car_id)
	save_game()
	return true

func dev_add_money(amount: int) -> void:
	money = maxi(0, money + amount)
	save_game()

func dev_unlock_all_cars() -> void:
	for c_var: Variant in GameData.CARS:
		var c: Dictionary = c_var as Dictionary
		var cid: String = str(c.get("id", ""))
		if cid != "" and not owned_cars.has(cid):
			owned_cars.append(cid)
			_ensure_car_config(cid)
	save_game()

func dev_unlock_all_mods_current() -> void:
	var cfg: Dictionary = get_current_config()
	var owned: Array = cfg["owned_parts"] as Array
	for cat_var: Variant in GameData.PARTS.keys():
		var cat: String = str(cat_var)
		var plist: Array = GameData.PARTS[cat] as Array
		for p_var: Variant in plist:
			var p: Dictionary = p_var as Dictionary
			var pid: String = str(p.get("id", ""))
			if pid != "" and not owned.has(pid):
				owned.append(pid)
	save_game()

func dev_max_tune_current() -> void:
	var cfg: Dictionary = get_current_config()
	var owned: Array = cfg["owned_parts"] as Array
	var installed: Dictionary = cfg["installed"] as Dictionary
	for cat_var: Variant in GameData.PARTS.keys():
		var cat: String = str(cat_var)
		var plist: Array = GameData.PARTS[cat] as Array
		var best_id: String = ""
		var best_price: int = -1
		for p_var: Variant in plist:
			var p: Dictionary = p_var as Dictionary
			var pid: String = str(p.get("id", ""))
			var pr: int = int(p.get("price", 0))
			if pid != "" and not owned.has(pid):
				owned.append(pid)
			if pr >= best_price and pid != "":
				best_price = pr
				best_id = pid
		if best_id != "":
			installed[cat] = best_id
	save_game()

func set_paint_index(idx: int) -> void:
	var cfg: Dictionary = get_current_config()
	cfg["paint_idx"] = clampi(idx, 0, GameData.PAINT_PRESETS.size() - 1)
	save_game()

func set_tuning(final_drive: float, tire_psi: float, boost_ctrl: float = -1.0, wing_angle: float = -1.0) -> void:
	var cfg: Dictionary = get_current_config()
	var tuning: Dictionary = cfg["tuning"] as Dictionary
	tuning["final_drive"] = clampf(final_drive, 2.5, 5.2)
	tuning["tire_psi"] = clampf(tire_psi, 10.0, 35.0)
	if boost_ctrl > 0.0:
		tuning["boost_ctrl"] = clampf(boost_ctrl, 0.60, 1.35)
	elif not tuning.has("boost_ctrl"):
		tuning["boost_ctrl"] = 1.0
	if wing_angle >= 0.0:
		tuning["wing_angle"] = clampf(wing_angle, 0.0, 1.0)
	elif not tuning.has("wing_angle"):
		tuning["wing_angle"] = 0.40
	save_game()

func reset_tuning_to_default() -> void:
	set_tuning(3.70, 28.0, 1.0, 0.40)

func get_current_styling() -> Dictionary:
	var cfg: Dictionary = get_current_config()
	return cfg["styling"] as Dictionary

func set_styling_value(key: String, val: Variant, do_save: bool = true) -> void:
	var sty: Dictionary = get_current_styling()
	sty[key] = val
	if do_save:
		save_game()

func reset_styling_to_default() -> void:
	var cfg: Dictionary = get_current_config()
	cfg["paint_idx"] = 0
	cfg["styling"] = {}
	_ensure_car_config(current_car_id)
	save_game()

func compile_specs() -> Dictionary:
	var car: Dictionary = get_current_car_data()
	var cfg: Dictionary = get_current_config()
	var tuning: Dictionary = cfg["tuning"] as Dictionary

	var eng: Dictionary = get_installed_part("engine")
	var blk: Dictionary = get_installed_part("block")
	var pis: Dictionary = get_installed_part("pistons")
	var cam: Dictionary = get_installed_part("cams")
	var val: Dictionary = get_installed_part("valves")
	var trb: Dictionary = get_installed_part("turbo")
	var cool: Dictionary = get_installed_part("cooling")
	var fuel: Dictionary = get_installed_part("fuel")
	var nos: Dictionary = get_installed_part("nos")
	var ecu: Dictionary = get_installed_part("ecu")
	var dt_part: Dictionary = get_installed_part("drivetrain")
	var gb: Dictionary = get_installed_part("gearbox")
	var dif: Dictionary = get_installed_part("diff")
	var tir: Dictionary = get_installed_part("tires")
	var ch: Dictionary = get_installed_part("chassis")

	var is_stock_eng: bool = bool(eng.get("is_stock", true))
	var core_hp: float = float(car["base_hp"]) if is_stock_eng else float(eng["base_hp"])
	var disp_l: float = float(car.get("base_disp", 2.0)) if is_stock_eng else float(eng["disp_l"])
	var core_redline: float = float(car.get("base_redline", 6500.0)) if is_stock_eng else float(eng["base_redline"])
	var eng_model: String = str(car["stock_eng"]) if is_stock_eng else str(eng["model"])
	var tune_ceiling: float = float(eng.get("tune_ceiling", 1.0))

	var redline: float = clampf(
		core_redline
		+ float(pis["redline_add"])
		+ float(cam.get("redline_add", 0.0))
		+ float(val["redline_add"])
		+ float(trb.get("redline_add", 0.0)),
		5500.0, 11500.0
	)
	var na_hp: float = (
		core_hp
		* tune_ceiling
		* float(blk["hp_mult"])
		* float(pis["hp_mult"])
		* float(cam.get("hp_mult", 1.0))
		* float(val["hp_mult"])
		* float(trb.get("na_hp_mult", 1.0))
		* float(fuel.get("hp_mult", 1.0))
		* float(ecu.get("hp_mult", 1.0))
	)

	var boost_ctrl: float = clampf(float(tuning.get("boost_ctrl", 1.0)), 0.60, 1.35)
	var boost_bar: float = float(trb["boost_bar"]) * boost_ctrl
	var boost_eff: float = float(trb.get("boost_eff", 0.45))
	var boost_type: String = str(trb.get("type", "na"))
	# Синергія продувки ГБЦ з наддувом: 4V/5V голови краще реалізують високий тиск
	var head_flow_bonus: float = 1.0 + (float(val["high_tq_mult"]) - 0.90) * 0.25
	var boost_hp_mult: float = 1.0 + boost_bar * boost_eff * clampf(head_flow_bonus, 0.92, 1.12)
	var drivetrain_eff: float = float(gb["eff"])
	# Пікова потужність на маховику / колесах для класифікації в турнірах
	var crank_hp: float = na_hp * boost_hp_mult
	var wheel_hp: float = crank_hp * drivetrain_eff

	# Піковий крутний момент NA (Нм) з фізики: HP = (Tq_Nm * RPM_peak) / 7127
	var peak_rpm_ratio: float = float(val.get("peak_rpm_ratio", 0.65))
	var peak_tq_rpm: float = clampf(1200.0 + (redline - 1200.0) * peak_rpm_ratio, 2800.0, redline * 0.92)
	var peak_na_torque_nm: float = maxf(95.0, (na_hp * 7127.0) / (peak_tq_rpm * 1.06) + disp_l * 14.0)

	var raw_weight: float = (
		float(car["base_weight"])
		+ float(eng["weight"])
		+ float(blk["weight"])
		+ float(pis["weight"])
		+ float(cam.get("weight", 0.0))
		+ float(val["weight"])
		+ float(trb["weight"])
		+ float(cool.get("weight", 0.0))
		+ float(fuel.get("weight", 0.0))
		+ float(nos["weight"])
		+ float(ecu.get("weight", 0.0))
		+ float(dt_part.get("weight", 0.0))
		+ float(gb["weight"])
		+ float(dif.get("weight", 0.0))
		+ float(tir["weight"])
		+ float(ch["weight"])
	)
	var total_weight: float = maxf(580.0, raw_weight)

	var dt_mode: String = str(dt_part.get("mode", "stock"))
	var eff_drivetrain: String = str(car.get("drivetrain", "RWD")) if dt_mode == "stock" else dt_mode

	var psi: float = float(tuning.get("tire_psi", 28.0))
	var psi_bonus: float = (28.0 - psi) * 0.016
	var tire_roll_mult: float = 1.0 + maxf(0.0, (28.0 - psi) * 0.018)
	var total_grip: float = maxf(
		0.75,
		float(car["base_grip"])
		+ float(dt_part.get("grip_add", 0.0))
		+ float(dif.get("grip_add", 0.0))
		+ float(tir["grip_add"])
		+ psi_bonus
	)

	var paint_idx: int = int(cfg.get("paint_idx", 0))
	var paint_col: Color = car["default_paint"] as Color
	if paint_idx > 0 and paint_idx < GameData.PAINT_PRESETS.size():
		var preset: Dictionary = GameData.PAINT_PRESETS[paint_idx] as Dictionary
		paint_col = preset["color"] as Color

	var blk_limit: float = float(blk["max_boost"])
	var pis_limit: float = float(pis["max_boost"])
	var extra_limit: float = float(cam.get("boost_limit_add", 0.0)) + float(fuel.get("boost_limit_add", 0.0))
	# Реальна межа міцності двигуна визначається слабкою ланкою (блок або поршні) + запас від ковки/валів і пального
	var min_limit: float = minf(blk_limit, pis_limit)
	var max_limit: float = maxf(blk_limit, pis_limit)
	var max_safe_boost: float = min_limit + (max_limit - min_limit) * 0.15 + extra_limit
	var overboost_bar: float = maxf(0.0, boost_bar - max_safe_boost)
	var turbo_overboost: bool = overboost_bar > 0.02

	var fuel_cool: float = float(fuel.get("cool_bonus", 0.0))
	var cool_mult: float = float(cool.get("cool_mult", 1.0)) + fuel_cool
	var heat_resist: float = clampf(float(cool.get("heat_resist", 1.0)) * (1.0 - fuel_cool * 0.35), 0.20, 1.0)

	var sty: Dictionary = cfg["styling"] as Dictionary
	var has_wbar_eff: bool = bool(ch["wheelie_bar"]) or bool(sty.get("wheelie_bar_vis", false))
	var has_para_eff: bool = bool(ch["parachute"]) or bool(sty.get("parachute_vis", false))
	var is_supercharger: bool = (boost_type == "centrifugal" or boost_type == "screw" or boost_type == "roots")

	var warnings: Array[String] = []
	if turbo_overboost:
		var weak_part: String = "поршні (%s: %.1f Bar)" % [str(pis["name"]), pis_limit]
		if blk_limit < pis_limit:
			weak_part = "блок (%s: %.1f Bar)" % [str(blk["name"]), blk_limit]
		warnings.append("! ПЕРЕДУВ %.1f Bar > ліміту %.1f Bar! Слабка ланка — %s." % [boost_bar, max_safe_boost, weak_part])
	if crank_hp > 360.0 and total_grip < 1.35:
		warnings.append("! Слабкий зачіп під %.0f к.с. — постав драг-сліки або знизь тиск PSI." % crank_hp)
	if crank_hp > 650.0 and not has_wbar_eff:
		warnings.append("! >650 к.с. без Вілі-бару — авто сильно підніматиме ніс на старті!")
	if crank_hp > 1100.0 and not has_para_eff:
		warnings.append("! Рекомендується парашут для безпечного гальмування після фінішу.")

	var gb_ratios_raw: Array = gb.get("ratios", [3.25, 2.08, 1.44, 1.06, 0.84]) as Array
	var gb_ratios: Array[float] = []
	for r_v: Variant in gb_ratios_raw:
		gb_ratios.append(float(r_v))

	var hl_idx: int = clampi(int(sty.get("headlight_idx", 0)), 0, GameData.HEADLIGHT_PRESETS.size() - 1)
	var cal_idx: int = clampi(int(sty.get("caliper_idx", 0)), 0, GameData.CALIPER_PRESETS.size() - 1)
	var neon_idx: int = clampi(int(sty.get("neon_idx", 0)), 0, GameData.NEON_PRESETS.size() - 1)
	var hl_col: Color = (GameData.HEADLIGHT_PRESETS[hl_idx] as Dictionary)["color"] as Color
	var cal_col: Color = (GameData.CALIPER_PRESETS[cal_idx] as Dictionary)["color"] as Color
	var neon_col: Color = (GameData.NEON_PRESETS[neon_idx] as Dictionary)["color"] as Color

	var sp_style_idx: int = clampi(int(sty.get("spoiler_style", 0)), 0, GameData.SPOILER_STYLES.size() - 1)
	var sp_dict: Dictionary = GameData.SPOILER_STYLES[sp_style_idx] as Dictionary
	var has_wing: bool = (sp_style_idx != 1)
	var wing_angle: float = clampf(float(tuning.get("wing_angle", 0.40)), 0.0, 1.0)
	var eff_cd: float = maxf(0.20, float(car["drag_cd"]) + float(sp_dict.get("cd_add", 0.0)) + (wing_angle * 0.045 if has_wing else 0.0))
	var downforce_coeff: float = float(sp_dict.get("downforce", 0.0)) * (0.65 + 0.70 * wing_angle) if has_wing else 0.0

	return {
		"car_id": str(car["id"]),
		"car_name": str(car["name"]),
		"car_model": str(car["model"]),
		"drivetrain": eff_drivetrain,
		"eng_scale": float(car["eng_scale"]),
		"tier": int(car["tier"]),
		"paint_color": paint_col,
		"paint_idx": paint_idx,
		"paint_finish": str(sty.get("paint_finish", "metallic")),
		"window_tint": clampf(float(sty.get("window_tint", 0.75)), 0.0, 0.90),
		"headlight_idx": hl_idx,
		"headlight_color": hl_col,
		"caliper_idx": cal_idx,
		"caliper_color": cal_col,
		"neon_idx": neon_idx,
		"neon_color": neon_col,
		"rim_style": clampi(int(sty.get("rim_style", 0)), 0, GameData.RIM_STYLES.size() - 1),
		"ride_height": clampf(float(sty.get("ride_height", 0.0)), -0.055, 0.045),
		"camber_deg": clampf(float(sty.get("camber_deg", 0.0)), -10.0, 2.0),
		"spoiler_style": sp_style_idx,
		"has_wing": has_wing,
		"wing_angle": wing_angle,
		"downforce_coeff": downforce_coeff,
		"hood_charger": is_supercharger,
		"hood_exit": bool(sty.get("hood_exit", false)),
		"hp": crank_hp,
		"wheel_hp": wheel_hp,
		"base_hp_no_boost": na_hp,
		"disp_l": disp_l,
		"peak_na_torque_nm": peak_na_torque_nm,
		"peak_rpm_ratio": peak_rpm_ratio,
		"low_tq_mult": float(val.get("low_tq_mult", 1.0)),
		"high_tq_mult": float(val.get("high_tq_mult", 1.0)),
		"weight": total_weight,
		"grip": total_grip,
		"tire_roll_mult": tire_roll_mult,
		"drag_cd": eff_cd,
		"frontal_area": float(car.get("frontal_area", 2.05)),
		"wheelbase": float(car.get("wheelbase", 2.65)),
		"cg_height": float(car.get("cg_height", 0.52)),
		"wheel_radius": float(car.get("wheel_radius", 0.33)),
		"redline": redline,
		"max_safe_boost": max_safe_boost,
		"overboost_bar": overboost_bar,
		"cool_mult": cool_mult,
		"heat_resist": heat_resist,
		"boost_ctrl": boost_ctrl,
		"two_step": bool(ecu.get("two_step", false)),
		"transbrake": bool(ecu.get("transbrake", false)),
		"no_lift_shift": bool(gb.get("no_lift_shift", false)),
		"engine_model": eng_model,
		"eng_id": str(eng.get("id", "eng_stock")),
		"chassis_id": str(ch.get("id", "ch_stock")),
		"pistons_model": str(pis["model"]),
		"valves_model": str(val["model"]),
		"block_model": str(blk["model"]),
		"turbo_model": str(trb["model"]),
		"turbo_mount": str(trb.get("mount", "Mount_Turbo")),
		"boost_type": boost_type,
		"boost_max": boost_bar,
		"boost_eff": boost_eff,
		"spool_rate": float(trb["spool_rate"]),
		"spool_rpm_min": float(trb.get("spool_rpm_min", 2800.0)),
		"turbo_overboost": turbo_overboost,
		"nos_model": str(nos["model"]),
		"nos_hp": float(nos["nos_hp"]),
		"nos_time": float(nos["nos_time"]),
		"gearbox_model": str(gb["model"]),
		"gears": int(gb["gears"]),
		"gear_ratios_raw": gb_ratios,
		"drivetrain_eff": drivetrain_eff,
		"shift_delay": float(gb["shift_delay"]),
		"use_drag_wheels": bool(tir["use_drag_wheels"]),
		"tire_id": str(tir["id"]),
		"has_roll_cage": (str(ch["id"]) == "ch_wbar" or str(ch["id"]) == "ch_promod"),
		"has_fmic": (boost_type == "turbo" or boost_type == "twin_turbo"),
		"wheelie_bar": has_wbar_eff,
		"parachute": has_para_eff,
		"wheelie_bar_vis": bool(sty.get("wheelie_bar_vis", false)),
		"parachute_vis": bool(sty.get("parachute_vis", false)),
		"final_drive": float(tuning.get("final_drive", 3.70)),
		"tire_psi": psi,
		"warnings": warnings,
		"best_time": get_best_time_for_distance(selected_distance_m)
	}

func set_selected_distance(dist_m: float) -> void:
	selected_distance_m = dist_m
	save_game()

func set_selected_map(map_id: String) -> void:
	var md: Dictionary = GameData.get_map_by_id(map_id)
	selected_map_id = str(md["id"])
	save_game()

func get_best_time_for_distance(dist_m: float) -> float:
	var cfg: Dictionary = get_current_config()
	var key: String = "best_%d" % int(round(dist_m))
	if cfg.get("best_times") is Dictionary:
		var bt: Dictionary = cfg["best_times"] as Dictionary
		return float(bt.get(key, 0.0))
	if is_equal_approx(dist_m, 400.0) or is_equal_approx(dist_m, 500.0):
		return float(cfg.get("best_time", 0.0))
	return 0.0

func record_best_time(t: float) -> void:
	var cfg: Dictionary = get_current_config()
	if not (cfg.get("best_times") is Dictionary):
		cfg["best_times"] = {}
	var bt: Dictionary = cfg["best_times"] as Dictionary
	var key: String = "best_%d" % int(round(selected_distance_m))
	var prev: float = float(bt.get(key, 0.0))
	if prev == 0.0 or t < prev:
		bt[key] = t
		cfg["best_time"] = t
		save_game()

func get_quick_race_reward(distance_m: int) -> int:
	var car: Dictionary = get_current_car_data()
	var tier: int = clampi(int(car.get("tier", 1)), 1, 5)
	var base: float = 250.0
	if tier == 2:
		base = 550.0
	elif tier == 3:
		base = 1100.0
	elif tier == 4:
		base = 2000.0
	elif tier >= 5:
		base = 3500.0
	var mult: float = 1.0
	if distance_m <= 150:
		mult = 0.8
	elif distance_m <= 750:
		mult = 1.0
	elif distance_m <= 1500:
		mult = 1.25
	else:
		mult = 1.5
	return int(round((base * mult) / 10.0)) * 10

func get_selected_tournament() -> Dictionary:
	for t: Variant in GameData.TOURNAMENTS:
		if t is Dictionary:
			var td: Dictionary = t as Dictionary
			if str(td["id"]) == selected_tournament_id:
				return td
	selected_tournament_id = "free"
	return GameData.TOURNAMENTS[0] as Dictionary

func start_selected_tournament() -> bool:
	var td: Dictionary = get_selected_tournament()
	var tid: String = str(td["id"])
	var fee: int = int(td.get("entry_fee", 0))
	if tid == "free" or fee <= 0:
		active_tournament_id = "free"
		tournament_round = 1
		tournament_fee_paid = false
		save_game()
		return true
	# Якщо цей турнір вже оплачений і триває — не списуємо внесок повторно
	if tournament_fee_paid and active_tournament_id == tid and tournament_round >= 1:
		return true
	if money < fee:
		return false
	money -= fee
	active_tournament_id = tid
	tournament_round = 1
	tournament_fee_paid = true
	save_game()
	return true

func advance_tournament_round() -> void:
	tournament_round += 1
	save_game()

func complete_tournament_victory() -> int:
	var td: Dictionary = get_selected_tournament()
	var prize: int = int(td.get("prize", 0))
	if prize > 0:
		money += prize
	active_tournament_id = ""
	tournament_round = 1
	tournament_fee_paid = false
	save_game()
	return prize

func forfeit_or_lose_tournament() -> void:
	# Внесок згорає, виплата за поразку або достроковий вихід суворо $0
	active_tournament_id = ""
	tournament_round = 1
	tournament_fee_paid = false
	save_game()

func add_money(amount: int) -> void:
	money = maxi(0, money + amount)
	save_game()

func reset_all() -> void:
	money = 2500
	current_car_id = "vaz_2107"
	owned_cars = ["vaz_2107"]
	selected_tournament_id = "free"
	selected_distance_m = 500.0
	selected_map_id = "drag_strip"
	active_tournament_id = ""
	tournament_round = 1
	tournament_fee_paid = false
	car_configs.clear()
	circuit_best_times.clear()
	_ensure_car_config("vaz_2107")
	flush_save_now()

func save_game() -> void:
	_save_dirty = true
	_save_timer = 0.40

func flush_save_now() -> void:
	_save_dirty = false
	_save_timer = 0.0
	var data: Dictionary = {
		"money": money,
		"current_car_id": current_car_id,
		"owned_cars": owned_cars,
		"selected_tournament_id": selected_tournament_id,
		"selected_distance_m": selected_distance_m,
		"selected_map_id": selected_map_id,
		"active_tournament_id": active_tournament_id,
		"tournament_round": tournament_round,
		"tournament_fee_paid": tournament_fee_paid,
		"car_configs": car_configs,
		"circuit_best_times": circuit_best_times
	}
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		var pdict: Dictionary = parsed as Dictionary
		money = maxi(0, int(pdict.get("money", 2500)))
		var valid_car_ids: Dictionary = {}
		for c_var: Variant in GameData.CARS:
			if c_var is Dictionary:
				var cid_v: String = str((c_var as Dictionary).get("id", ""))
				if not cid_v.is_empty():
					valid_car_ids[cid_v] = true
		var clean_owned: Array = []
		if pdict.get("owned_cars") is Array:
			for oc_var: Variant in (pdict["owned_cars"] as Array):
				var oc_s: String = str(oc_var)
				if valid_car_ids.has(oc_s) and not clean_owned.has(oc_s):
					clean_owned.append(oc_s)
		if clean_owned.is_empty():
			clean_owned.append("vaz_2107")
		owned_cars = clean_owned
		current_car_id = str(pdict.get("current_car_id", "vaz_2107"))
		if not valid_car_ids.has(current_car_id) or not owned_cars.has(current_car_id):
			current_car_id = str(owned_cars[0])
		selected_tournament_id = str(pdict.get("selected_tournament_id", "free"))
		selected_distance_m = float(pdict.get("selected_distance_m", 500.0))
		var saved_map: Dictionary = GameData.get_map_by_id(str(pdict.get("selected_map_id", "drag_strip")))
		selected_map_id = str(saved_map["id"])
		# Скидаємо незавершений турнір при перезапуску гри або відновлюємо коректно
		active_tournament_id = str(pdict.get("active_tournament_id", ""))
		tournament_round = clampi(int(pdict.get("tournament_round", 1)), 1, 99)
		tournament_fee_paid = bool(pdict.get("tournament_fee_paid", false))
		if pdict.get("car_configs") is Dictionary:
			car_configs = pdict["car_configs"] as Dictionary
		if pdict.get("circuit_best_times") is Dictionary:
			circuit_best_times = pdict["circuit_best_times"] as Dictionary
		for cid_key: Variant in car_configs.keys():
			_ensure_car_config(str(cid_key))
		_ensure_car_config(current_car_id)
		get_selected_tournament()

func set_freeroam_car(car_id: String, max_tune: bool) -> void:
	var cd: Dictionary = GameData.get_car_by_id(car_id)
	freeroam_car_id = str(cd["id"])
	freeroam_max_tune = max_tune
	save_settings()

func set_graphics_quality(quality: String) -> void:
	if quality != "low" and quality != "medium" and quality != "high":
		quality = "medium"
	graphics_quality = quality
	apply_viewport_quality()
	save_settings()

func apply_viewport_quality() -> void:
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	if graphics_quality == "low":
		vp.scaling_3d_scale = 0.75
		vp.msaa_3d = Viewport.MSAA_DISABLED
	elif graphics_quality == "high":
		vp.scaling_3d_scale = 1.0
		vp.msaa_3d = Viewport.MSAA_2X
	else:
		vp.scaling_3d_scale = 0.85
		vp.msaa_3d = Viewport.MSAA_DISABLED

func get_particle_amount(base_amount: int) -> int:
	if graphics_quality == "low":
		return clampi(int(float(base_amount) * 0.5), 2, base_amount)
	return base_amount

func configure_cinematic_environment(env: Environment, sun: DirectionalLight3D, probe: ReflectionProbe = null, exposure: float = 1.05) -> void:
	apply_viewport_quality()
	if env != null:
		env.tonemap_mode = Environment.TONE_MAPPER_ACES
		env.tonemap_exposure = exposure
		env.tonemap_white = 6.0
		env.adjustment_enabled = true
		env.adjustment_contrast = 1.08
		env.adjustment_saturation = 1.12
		env.adjustment_brightness = 1.0
		if graphics_quality == "low":
			env.glow_enabled = false
		elif graphics_quality == "high":
			env.glow_enabled = true
			env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
			env.glow_hdr_threshold = 1.05
			env.glow_intensity = 0.45
			env.glow_bloom = 0.15
		else:
			env.glow_enabled = true
			env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
			env.glow_hdr_threshold = 1.08
			env.glow_intensity = 0.34
			env.glow_bloom = 0.11

	if sun != null:
		if graphics_quality == "low":
			sun.shadow_enabled = false
		elif graphics_quality == "high":
			sun.shadow_enabled = true
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			sun.directional_shadow_max_distance = 95.0
			sun.shadow_blur = 1.15
			sun.shadow_bias = 0.04
			sun.shadow_normal_bias = 1.4
		else:
			sun.shadow_enabled = true
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			sun.directional_shadow_max_distance = 55.0
			sun.shadow_blur = 1.45
			sun.shadow_bias = 0.05
			sun.shadow_normal_bias = 1.6

	if probe != null:
		probe.update_mode = ReflectionProbe.UPDATE_ONCE
		probe.box_projection = true
		probe.enable_shadows = false
		if graphics_quality == "low":
			probe.mesh_lod_threshold = 8.0
			probe.max_distance = 16.0
			probe.intensity = 0.62
		elif graphics_quality == "high":
			probe.mesh_lod_threshold = 1.0
			probe.max_distance = 36.0
			probe.intensity = 0.92
		else:
			probe.mesh_lod_threshold = 2.5
			probe.max_distance = 24.0
			probe.intensity = 0.78

func set_show_fps(enabled: bool) -> void:
	show_fps = enabled
	if _fps_label != null:
		_fps_label.visible = show_fps
	save_settings()

func set_freeroam_gearbox(mode: String) -> void:
	freeroam_gearbox = "manual" if mode == "manual" else "auto"
	save_settings()

func set_sound_settings(enabled: bool, vol: float) -> void:
	sound_enabled = enabled
	sound_volume = clampf(vol, 0.0, 1.0)
	SoundManager.apply_settings(sound_enabled, sound_volume)
	save_settings()

func save_settings() -> void:
	var sdata: Dictionary = {
		"freeroam_car_id": freeroam_car_id,
		"freeroam_max_tune": freeroam_max_tune,
		"graphics_quality": graphics_quality,
		"show_fps": show_fps,
		"freeroam_gearbox": freeroam_gearbox,
		"sound_enabled": sound_enabled,
		"sound_volume": sound_volume
	}
	var f: FileAccess = FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(sdata))

func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		SoundManager.apply_settings(sound_enabled, sound_volume)
		return
	var f: FileAccess = FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		var sd: Dictionary = parsed as Dictionary
		var cd: Dictionary = GameData.get_car_by_id(str(sd.get("freeroam_car_id", "vaz_2107")))
		freeroam_car_id = str(cd["id"])
		freeroam_max_tune = bool(sd.get("freeroam_max_tune", false))
		var gq: String = str(sd.get("graphics_quality", "medium"))
		graphics_quality = gq if (gq == "low" or gq == "medium" or gq == "high") else "medium"
		show_fps = bool(sd.get("show_fps", false))
		var gb: String = str(sd.get("freeroam_gearbox", "auto"))
		freeroam_gearbox = "manual" if gb == "manual" else "auto"
		sound_enabled = bool(sd.get("sound_enabled", true))
		sound_volume = clampf(float(sd.get("sound_volume", 0.80)), 0.0, 1.0)
		if _fps_label != null:
			_fps_label.visible = show_fps
		SoundManager.apply_settings(sound_enabled, sound_volume)

func get_circuit_reward(place: int, reward_mult: float = 1.0) -> int:
	if place < 1 or place > 3:
		return 0
	var cd: Dictionary = get_current_car_data()
	var tier: int = clampi(int(cd.get("tier", 1)), 1, 5)
	var base_table: Array = [400.0, 850.0, 1600.0, 2800.0, 4500.0]
	var base: float = float(base_table[tier - 1])
	var place_mult: float = 1.0 if place == 1 else (0.60 if place == 2 else 0.35)
	return int(roundf((base * place_mult * maxf(0.5, reward_mult)) / 10.0)) * 10

func get_circuit_best_time(track_id: String) -> float:
	return float(circuit_best_times.get(track_id, 0.0))

func record_circuit_best_time(track_id: String, t: float) -> bool:
	if t <= 0.1:
		return false
	var prev: float = float(circuit_best_times.get(track_id, 0.0))
	if prev <= 0.0 or t < prev:
		circuit_best_times[track_id] = t
		save_game()
		return true
	return false

