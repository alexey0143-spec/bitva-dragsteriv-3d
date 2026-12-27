extends RefCounted

const CARS: Array = [
	{
		"id": "vaz_2107", "name": "ВАЗ-2107", "tier": 1, "price": 0,
		"model": "res://models/cars/car_01_vaz_2107.glb",
		"eng_scale": 0.80, "stock_eng": "res://models/parts/eng_i4_forged.glb",
		"base_hp": 75.0, "base_weight": 1030.0, "base_grip": 0.92, "drag_cd": 0.45,
		"default_paint": Color(0.74, 0.11, 0.10)
	},
	{
		"id": "bmw_e30", "name": "BMW E30", "tier": 1, "price": 3200,
		"model": "res://models/cars/car_02_bmw_e30.glb",
		"eng_scale": 0.82, "stock_eng": "res://models/parts/eng_i4_forged.glb",
		"base_hp": 135.0, "base_weight": 1120.0, "base_grip": 1.02, "drag_cd": 0.39,
		"default_paint": Color(0.16, 0.19, 0.25)
	},
	{
		"id": "honda_civic", "name": "Honda Civic EK", "tier": 2, "price": 7500,
		"model": "res://models/cars/car_03_honda_civic_ek.glb",
		"eng_scale": 0.78, "stock_eng": "res://models/parts/eng_i4_forged.glb",
		"base_hp": 168.0, "base_weight": 1050.0, "base_grip": 1.06, "drag_cd": 0.35,
		"default_paint": Color(0.94, 0.76, 0.06)
	},
	{
		"id": "bmw_e36", "name": "BMW E36 M3", "tier": 2, "price": 12000,
		"model": "res://models/cars/car_04_bmw_e36_m3.glb",
		"eng_scale": 0.86, "stock_eng": "res://models/parts/eng_i6_2jz.glb",
		"base_hp": 240.0, "base_weight": 1360.0, "base_grip": 1.14, "drag_cd": 0.33,
		"default_paint": Color(0.06, 0.32, 0.78)
	},
	{
		"id": "dodge_charger", "name": "Dodge Charger '69", "tier": 3, "price": 24000,
		"model": "res://models/cars/car_05_dodge_charger_69.glb",
		"eng_scale": 0.94, "stock_eng": "res://models/parts/eng_v8_hemi.glb",
		"base_hp": 375.0, "base_weight": 1620.0, "base_grip": 1.16, "drag_cd": 0.41,
		"default_paint": Color(0.90, 0.26, 0.04)
	},
	{
		"id": "chevy_camaro", "name": "Camaro SS '69", "tier": 3, "price": 28000,
		"model": "res://models/cars/car_06_chevy_camaro_69.glb",
		"eng_scale": 0.92, "stock_eng": "res://models/parts/eng_v8_hemi.glb",
		"base_hp": 395.0, "base_weight": 1520.0, "base_grip": 1.20, "drag_cd": 0.39,
		"default_paint": Color(0.07, 0.36, 0.18)
	},
	{
		"id": "toyota_supra", "name": "Toyota Supra MK4", "tier": 4, "price": 55000,
		"model": "res://models/cars/car_07_toyota_supra_mk4.glb",
		"eng_scale": 0.88, "stock_eng": "res://models/parts/eng_i6_2jz.glb",
		"base_hp": 330.0, "base_weight": 1490.0, "base_grip": 1.28, "drag_cd": 0.31,
		"default_paint": Color(0.94, 0.95, 0.96)
	},
	{
		"id": "nissan_gtr", "name": "Nissan GT-R R35", "tier": 4, "price": 78000,
		"model": "res://models/cars/car_08_nissan_gtr_r35.glb",
		"eng_scale": 0.90, "stock_eng": "res://models/parts/eng_v8_hemi.glb",
		"base_hp": 565.0, "base_weight": 1720.0, "base_grip": 1.50, "drag_cd": 0.27,
		"default_paint": Color(0.56, 0.59, 0.64)
	},
	{
		"id": "camaro_promod", "name": "Camaro Pro Mod", "tier": 5, "price": 180000,
		"model": "res://models/cars/car_09_camaro_promod.glb",
		"eng_scale": 0.98, "stock_eng": "res://models/parts/eng_v8_top_fuel.glb",
		"base_hp": 1450.0, "base_weight": 1180.0, "base_grip": 1.78, "drag_cd": 0.29,
		"default_paint": Color(0.42, 0.06, 0.62)
	},
	{
		"id": "top_fuel", "name": "Top Fuel Dragster", "tier": 5, "price": 450000,
		"model": "res://models/cars/car_10_top_fuel_dragster.glb",
		"eng_scale": 1.05, "stock_eng": "res://models/parts/eng_v8_top_fuel.glb",
		"base_hp": 3200.0, "base_weight": 980.0, "base_grip": 2.25, "drag_cd": 0.34,
		"default_paint": Color(0.95, 0.72, 0.06)
	}
]

const PART_CATEGORIES: Array[String] = ["engine", "turbo", "nos", "gearbox", "tires", "chassis"]

const PARTS: Dictionary = {
	"engine": [
		{"id": "eng_stock", "name": "Сток двигун", "price": 0, "model": "", "hp_add": 0.0, "hp_mult": 1.0, "weight": 0.0, "max_boost": 0.8, "redline": 7000.0},
		{"id": "eng_i4_forged", "name": "I4 Кований (Stage 1)", "price": 1800, "model": "res://models/parts/eng_i4_forged.glb", "hp_add": 85.0, "hp_mult": 1.12, "weight": -15.0, "max_boost": 1.4, "redline": 8200.0},
		{"id": "eng_i6_2jz", "name": "I6 Twin-Cam (2JZ)", "price": 6500, "model": "res://models/parts/eng_i6_2jz.glb", "hp_add": 210.0, "hp_mult": 1.22, "weight": 35.0, "max_boost": 2.2, "redline": 8500.0},
		{"id": "eng_v8_hemi", "name": "V8 Big Block 7.0L", "price": 19000, "model": "res://models/parts/eng_v8_hemi.glb", "hp_add": 480.0, "hp_mult": 1.32, "weight": 85.0, "max_boost": 2.8, "redline": 7800.0},
		{"id": "eng_top_fuel", "name": "V8 Nitro Pro-Billet", "price": 85000, "model": "res://models/parts/eng_v8_top_fuel.glb", "hp_add": 1400.0, "hp_mult": 1.55, "weight": 110.0, "max_boost": 4.0, "redline": 9200.0}
	],
	"turbo": [
		{"id": "trb_none", "name": "Атмосферний (без турбо)", "price": 0, "model": "", "mount": "Mount_Turbo", "boost_bar": 0.0, "hp_mult": 1.0, "spool_rate": 0.0, "weight": 0.0},
		{"id": "trb_single", "name": "Single Turbo Kit (1.2 Bar)", "price": 2200, "model": "res://models/parts/turbo_single_kit.glb", "mount": "Mount_Turbo", "boost_bar": 1.2, "hp_mult": 1.38, "spool_rate": 2.2, "weight": 22.0},
		{"id": "trb_twin", "name": "Бі-Турбо Pro (2.2 Bar)", "price": 14500, "model": "res://models/parts/turbo_twin_kit.glb", "mount": "Mount_Turbo", "boost_bar": 2.2, "hp_mult": 1.88, "spool_rate": 2.0, "weight": 44.0},
		{"id": "trb_blower", "name": "Компресор Blower (3.2 Bar)", "price": 42000, "model": "res://models/parts/supercharger_blower.glb", "mount": "Mount_Blower", "boost_bar": 3.2, "hp_mult": 2.35, "spool_rate": 3.6, "weight": 65.0}
	],
	"nos": [
		{"id": "nos_none", "name": "Немає NOS", "price": 0, "model": "", "nos_hp": 0.0, "nos_time": 0.0, "weight": 0.0},
		{"id": "nos_100", "name": "NOS Dual Kit (+120 к.с.)", "price": 1800, "model": "res://models/parts/nos_nitrous_kit.glb", "nos_hp": 120.0, "nos_time": 3.0, "weight": 14.0},
		{"id": "nos_350", "name": "NOS Pro Direct (+380 к.с.)", "price": 14000, "model": "res://models/parts/nos_nitrous_kit.glb", "nos_hp": 380.0, "nos_time": 4.2, "weight": 20.0}
	],
	"gearbox": [
		{"id": "gb_stock", "name": "5-ст. Сток КПП", "price": 0, "model": "res://models/parts/gearbox_6spd_seq.glb", "gears": 5, "shift_delay": 0.22, "eff": 1.0, "weight": 0.0},
		{"id": "gb_seq", "name": "6-ст. Секвенталка", "price": 8500, "model": "res://models/parts/gearbox_6spd_seq.glb", "gears": 6, "shift_delay": 0.05, "eff": 1.14, "weight": -20.0},
		{"id": "gb_glide", "name": "3-ст. Драг Powerglide", "price": 24000, "model": "res://models/parts/gearbox_powerglide.glb", "gears": 3, "shift_delay": 0.02, "eff": 1.24, "weight": -28.0}
	],
	"tires": [
		{"id": "tir_street", "name": "Дорожня гума (Сток)", "price": 0, "use_drag_wheels": false, "grip_add": 0.0, "weight": 0.0},
		{"id": "tir_slick", "name": "Драг-сліки + Скінні", "price": 3600, "use_drag_wheels": true, "grip_add": 0.58, "weight": -12.0},
		{"id": "tir_pro", "name": "Про-сліки 33x16 Beadlock", "price": 14000, "use_drag_wheels": true, "grip_add": 1.05, "weight": -18.0}
	],
	"chassis": [
		{"id": "ch_stock", "name": "Сток кузов", "price": 0, "weight": 0.0, "wheelie_bar": false, "parachute": false},
		{"id": "ch_light", "name": "Полегшення (-120 кг)", "price": 2200, "weight": -120.0, "wheelie_bar": false, "parachute": false},
		{"id": "ch_wbar", "name": "Трубчастий Віллі-бар (-180 кг)", "price": 6800, "weight": -180.0, "wheelie_bar": true, "parachute": false},
		{"id": "ch_promod", "name": "Віллі-бар + Парашут (-260 кг)", "price": 22000, "weight": -260.0, "wheelie_bar": true, "parachute": true}
	]
}

const PAINT_PRESETS: Array = [
	{"name": "Завод", "color": Color(-1, -1, -1)},
	{"name": "Червоний", "color": Color(0.82, 0.08, 0.08)},
	{"name": "Синій", "color": Color(0.06, 0.34, 0.85)},
	{"name": "Жовтий", "color": Color(0.95, 0.78, 0.06)},
	{"name": "Помаранч.", "color": Color(0.92, 0.30, 0.04)},
	{"name": "Зелений", "color": Color(0.06, 0.52, 0.22)},
	{"name": "Фіолет.", "color": Color(0.48, 0.08, 0.72)},
	{"name": "Білий", "color": Color(0.95, 0.96, 0.98)},
	{"name": "Чорний", "color": Color(0.06, 0.06, 0.07)}
]

const TOURNAMENTS: Array = [
	{"id": "free", "name": "Вільний заїзд (Тренування)", "max_hp": 99999, "bot_hp_mult": 0.93, "win_prize": 700, "lose_prize": 250},
	{"id": "street_250", "name": "Турнір: Вулиця (до 250 к.с.)", "max_hp": 250, "bot_hp_mult": 0.97, "win_prize": 1900, "lose_prize": 480},
	{"id": "sport_600", "name": "Турнір: Спорт (до 600 к.с.)", "max_hp": 600, "bot_hp_mult": 1.00, "win_prize": 5800, "lose_prize": 1300},
	{"id": "super_1200", "name": "Турнір: Супер (до 1200 к.с.)", "max_hp": 1200, "bot_hp_mult": 1.02, "win_prize": 17000, "lose_prize": 3800},
	{"id": "unlimited", "name": "Про-Ліга: Без обмежень", "max_hp": 99999, "bot_hp_mult": 1.04, "win_prize": 48000, "lose_prize": 8500}
]

static func get_car_by_id(car_id: String) -> Dictionary:
	for c: Variant in CARS:
		if c is Dictionary:
			var cd: Dictionary = c as Dictionary
			if str(cd["id"]) == car_id:
				return cd
	return CARS[0] as Dictionary

static func get_part_by_id(category: String, part_id: String) -> Dictionary:
	var list: Array = PARTS.get(category, []) as Array
	for p: Variant in list:
		if p is Dictionary:
			var pd: Dictionary = p as Dictionary
			if str(pd["id"]) == part_id:
				return pd
	return list[0] as Dictionary
