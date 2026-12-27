extends Node

const GameData = preload("res://scripts/game_data.gd")
const SAVE_PATH: String = "user://gamegonka_3d_v1.json"

var money: int = 2500
var current_car_id: String = "vaz_2107"
var owned_cars: Array = ["vaz_2107"]
var selected_tournament_id: String = "free"
var car_configs: Dictionary = {}

func _ready() -> void:
	_ensure_car_config("vaz_2107")
	load_game()

func _ensure_car_config(car_id: String) -> void:
	if car_configs.has(car_id) and car_configs[car_id] is Dictionary:
		return
	var default_installed: Dictionary = {}
	var default_owned: Array = []
	for cat: String in GameData.PART_CATEGORIES:
		var cat_parts: Array = GameData.PARTS[cat] as Array
		var stock_part: Dictionary = cat_parts[0] as Dictionary
		var stock_id: String = str(stock_part["id"])
		default_installed[cat] = stock_id
		default_owned.append(stock_id)
	car_configs[car_id] = {
		"installed": default_installed,
		"owned_parts": default_owned,
		"tuning": {"final_drive": 3.70, "tire_psi": 28.0},
		"paint_idx": 0,
		"best_time": 0.0
	}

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
	var price: int = int(part["price"])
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
	var price: int = int(c["price"])
	if money < price:
		return false
	money -= price
	owned_cars.append(car_id)
	current_car_id = car_id
	_ensure_car_config(car_id)
	save_game()
	return true

func set_paint_index(idx: int) -> void:
	var cfg: Dictionary = get_current_config()
	cfg["paint_idx"] = clampi(idx, 0, GameData.PAINT_PRESETS.size() - 1)
	save_game()

func set_tuning(final_drive: float, tire_psi: float) -> void:
	var cfg: Dictionary = get_current_config()
	var tuning: Dictionary = cfg["tuning"] as Dictionary
	tuning["final_drive"] = clampf(final_drive, 2.5, 5.2)
	tuning["tire_psi"] = clampf(tire_psi, 10.0, 35.0)
	save_game()

func reset_tuning_to_default() -> void:
	set_tuning(3.70, 28.0)

func compile_specs() -> Dictionary:
	var car: Dictionary = get_current_car_data()
	var cfg: Dictionary = get_current_config()
	var tuning: Dictionary = cfg["tuning"] as Dictionary

	var eng: Dictionary = get_installed_part("engine")
	var trb: Dictionary = get_installed_part("turbo")
	var nos: Dictionary = get_installed_part("nos")
	var gb: Dictionary = get_installed_part("gearbox")
	var tir: Dictionary = get_installed_part("tires")
	var ch: Dictionary = get_installed_part("chassis")

	var base_hp: float = (float(car["base_hp"]) + float(eng["hp_add"])) * float(eng["hp_mult"])
	var total_hp: float = base_hp * float(trb["hp_mult"]) * float(gb["eff"])
	var raw_weight: float = (
		float(car["base_weight"])
		+ float(eng["weight"])
		+ float(trb["weight"])
		+ float(nos["weight"])
		+ float(gb["weight"])
		+ float(tir["weight"])
		+ float(ch["weight"])
	)
	var total_weight: float = maxf(620.0, raw_weight)

	var psi: float = float(tuning.get("tire_psi", 28.0))
	var psi_bonus: float = (28.0 - psi) * 0.015
	var total_grip: float = maxf(0.7, float(car["base_grip"]) + float(tir["grip_add"]) + psi_bonus)

	var paint_idx: int = int(cfg.get("paint_idx", 0))
	var paint_col: Color = car["default_paint"] as Color
	if paint_idx > 0 and paint_idx < GameData.PAINT_PRESETS.size():
		var preset: Dictionary = GameData.PAINT_PRESETS[paint_idx] as Dictionary
		paint_col = preset["color"] as Color

	var eng_model: String = str(eng["model"])
	if eng_model.is_empty():
		eng_model = str(car["stock_eng"])

	var warnings: Array[String] = []
	var turbo_overboost: bool = float(trb["boost_bar"]) > float(eng["max_boost"])
	if turbo_overboost:
		warnings.append("! Турбіна %.1f Bar занадто сильна для двигуна (ліміт %.1f Bar)!" % [float(trb["boost_bar"]), float(eng["max_boost"])])
	if total_hp > 420.0 and total_grip < 1.38:
		warnings.append("! Слабкий зачіп під %.0f к.с. — постав драг-сліки або знизь PSI." % total_hp)
	if total_hp > 650.0 and not bool(ch["wheelie_bar"]):
		warnings.append("! >650 к.с. без Віллі-бару — авто буде сильно задирати ніс!")
	if total_hp > 1100.0 and not bool(ch["parachute"]):
		warnings.append("! Рекомендується парашут для швидкого гальмування на фініші.")

	return {
		"car_id": str(car["id"]),
		"car_name": str(car["name"]),
		"car_model": str(car["model"]),
		"eng_scale": float(car["eng_scale"]),
		"tier": int(car["tier"]),
		"paint_color": paint_col,
		"paint_idx": paint_idx,
		"hp": total_hp,
		"base_hp_no_boost": base_hp,
		"weight": total_weight,
		"grip": total_grip,
		"drag_cd": float(car["drag_cd"]),
		"redline": float(eng["redline"]),
		"engine_model": eng_model,
		"turbo_model": str(trb["model"]),
		"turbo_mount": str(trb.get("mount", "Mount_Turbo")),
		"boost_max": float(trb["boost_bar"]),
		"spool_rate": float(trb["spool_rate"]),
		"turbo_overboost": turbo_overboost,
		"nos_model": str(nos["model"]),
		"nos_hp": float(nos["nos_hp"]),
		"nos_time": float(nos["nos_time"]),
		"gearbox_model": str(gb["model"]),
		"gears": int(gb["gears"]),
		"shift_delay": float(gb["shift_delay"]),
		"use_drag_wheels": bool(tir["use_drag_wheels"]),
		"wheelie_bar": bool(ch["wheelie_bar"]),
		"parachute": bool(ch["parachute"]),
		"final_drive": float(tuning.get("final_drive", 3.70)),
		"tire_psi": psi,
		"warnings": warnings,
		"best_time": float(cfg.get("best_time", 0.0))
	}

func get_selected_tournament() -> Dictionary:
	for t: Variant in GameData.TOURNAMENTS:
		if t is Dictionary:
			var td: Dictionary = t as Dictionary
			if str(td["id"]) == selected_tournament_id:
				return td
	return GameData.TOURNAMENTS[0] as Dictionary

func add_money(amount: int) -> void:
	money += amount
	save_game()

func record_best_time(t: float) -> void:
	var cfg: Dictionary = get_current_config()
	var prev: float = float(cfg.get("best_time", 0.0))
	if prev == 0.0 or t < prev:
		cfg["best_time"] = t
		save_game()

func reset_all() -> void:
	money = 2500
	current_car_id = "vaz_2107"
	owned_cars = ["vaz_2107"]
	selected_tournament_id = "free"
	car_configs.clear()
	_ensure_car_config("vaz_2107")
	save_game()

func save_game() -> void:
	var data: Dictionary = {
		"money": money,
		"current_car_id": current_car_id,
		"owned_cars": owned_cars,
		"selected_tournament_id": selected_tournament_id,
		"car_configs": car_configs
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
		money = int(pdict.get("money", 2500))
		current_car_id = str(pdict.get("current_car_id", "vaz_2107"))
		if pdict.get("owned_cars") is Array:
			owned_cars = pdict["owned_cars"] as Array
		selected_tournament_id = str(pdict.get("selected_tournament_id", "free"))
		if pdict.get("car_configs") is Dictionary:
			car_configs = pdict["car_configs"] as Dictionary
		_ensure_car_config(current_car_id)
