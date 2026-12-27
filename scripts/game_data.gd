extends RefCounted

const CARS: Array = [
	{
		"id": "vaz_2107", "name": "ВАЗ-2107", "tier": 1, "price": 0,
		"model": "res://models/cars/car_01_vaz_2107.glb",
		"eng_scale": 0.80, "stock_eng": "res://models/parts/eng_i4_forged.glb",
		"base_hp": 75.0, "base_weight": 1030.0, "base_grip": 0.92, "drag_cd": 0.45,
		"base_redline": 6500.0,
		"default_paint": Color(0.74, 0.11, 0.10)
	},
	{
		"id": "bmw_e30", "name": "BMW E30", "tier": 1, "price": 3200,
		"model": "res://models/cars/car_02_bmw_e30.glb",
		"eng_scale": 0.82, "stock_eng": "res://models/parts/eng_i4_forged.glb",
		"base_hp": 135.0, "base_weight": 1120.0, "base_grip": 1.02, "drag_cd": 0.39,
		"base_redline": 6900.0,
		"default_paint": Color(0.16, 0.19, 0.25)
	},
	{
		"id": "honda_civic", "name": "Honda Civic EK", "tier": 2, "price": 7500,
		"model": "res://models/cars/car_03_honda_civic_ek.glb",
		"eng_scale": 0.78, "stock_eng": "res://models/parts/eng_i4_forged.glb",
		"base_hp": 168.0, "base_weight": 1050.0, "base_grip": 1.06, "drag_cd": 0.35,
		"base_redline": 8200.0,
		"default_paint": Color(0.94, 0.76, 0.06)
	},
	{
		"id": "bmw_e36", "name": "BMW E36 M3", "tier": 2, "price": 12000,
		"model": "res://models/cars/car_04_bmw_e36_m3.glb",
		"eng_scale": 0.86, "stock_eng": "res://models/parts/eng_i6_2jz.glb",
		"base_hp": 240.0, "base_weight": 1360.0, "base_grip": 1.14, "drag_cd": 0.33,
		"base_redline": 7400.0,
		"default_paint": Color(0.06, 0.32, 0.78)
	},
	{
		"id": "dodge_charger", "name": "Dodge Charger '69", "tier": 3, "price": 24000,
		"model": "res://models/cars/car_05_dodge_charger_69.glb",
		"eng_scale": 0.94, "stock_eng": "res://models/parts/eng_v8_hemi.glb",
		"base_hp": 375.0, "base_weight": 1620.0, "base_grip": 1.16, "drag_cd": 0.41,
		"base_redline": 6200.0,
		"default_paint": Color(0.90, 0.26, 0.04)
	},
	{
		"id": "chevy_camaro", "name": "Camaro SS '69", "tier": 3, "price": 28000,
		"model": "res://models/cars/car_06_chevy_camaro_69.glb",
		"eng_scale": 0.92, "stock_eng": "res://models/parts/eng_v8_hemi.glb",
		"base_hp": 395.0, "base_weight": 1520.0, "base_grip": 1.20, "drag_cd": 0.39,
		"base_redline": 6400.0,
		"default_paint": Color(0.07, 0.36, 0.18)
	},
	{
		"id": "toyota_supra", "name": "Toyota Supra MK4", "tier": 4, "price": 55000,
		"model": "res://models/cars/car_07_toyota_supra_mk4.glb",
		"eng_scale": 0.88, "stock_eng": "res://models/parts/eng_i6_2jz.glb",
		"base_hp": 330.0, "base_weight": 1490.0, "base_grip": 1.28, "drag_cd": 0.31,
		"base_redline": 7200.0,
		"default_paint": Color(0.94, 0.95, 0.96)
	},
	{
		"id": "nissan_gtr", "name": "Nissan GT-R R35", "tier": 4, "price": 78000,
		"model": "res://models/cars/car_08_nissan_gtr_r35.glb",
		"eng_scale": 0.90, "stock_eng": "res://models/parts/eng_v8_hemi.glb",
		"base_hp": 565.0, "base_weight": 1720.0, "base_grip": 1.50, "drag_cd": 0.27,
		"base_redline": 7100.0,
		"default_paint": Color(0.56, 0.59, 0.64)
	},
	{
		"id": "camaro_promod", "name": "Camaro Pro Mod", "tier": 5, "price": 180000,
		"model": "res://models/cars/car_09_camaro_promod.glb",
		"eng_scale": 0.98, "stock_eng": "res://models/parts/eng_v8_top_fuel.glb",
		"base_hp": 1450.0, "base_weight": 1180.0, "base_grip": 1.78, "drag_cd": 0.29,
		"base_redline": 8400.0,
		"default_paint": Color(0.42, 0.06, 0.62)
	},
	{
		"id": "top_fuel", "name": "Top Fuel Dragster", "tier": 5, "price": 450000,
		"model": "res://models/cars/car_10_top_fuel_dragster.glb",
		"eng_scale": 1.05, "stock_eng": "res://models/parts/eng_v8_top_fuel.glb",
		"base_hp": 3200.0, "base_weight": 980.0, "base_grip": 2.25, "drag_cd": 0.34,
		"base_redline": 8800.0,
		"default_paint": Color(0.95, 0.72, 0.06)
	}
]

const PART_CATEGORIES: Array[String] = [
	"pistons", "valves", "block", "turbo", "nos", "gearbox", "tires", "chassis"
]

const PARTS: Dictionary = {
	"pistons": [
		{
			"id": "pis_cast_iron", "name": "Чавунні поршні (Сток)", "price": 0,
			"model": "res://models/parts/piston_cast_iron.glb",
			"desc": "+0 к.с. | Ліміт +0.0 Bar | Важкі",
			"hp_add": 0.0, "hp_mult": 1.00, "weight": 0.0, "max_boost_add": 0.0, "redline_add": 0.0
		},
		{
			"id": "pis_forged_alu", "name": "Ковані алюмінієві поршні", "price": 1900,
			"model": "res://models/parts/piston_forged_alu.glb",
			"desc": "+45 к.с. (x1.08) | +0.6 Bar | +400 RPM",
			"hp_add": 45.0, "hp_mult": 1.08, "weight": -12.0, "max_boost_add": 0.6, "redline_add": 400.0
		},
		{
			"id": "pis_magnesium", "name": "Поршні з магнієвого сплаву", "price": 7400,
			"model": "res://models/parts/piston_magnesium.glb",
			"desc": "+115 к.с. (x1.16) | +1.2 Bar | +850 RPM",
			"hp_add": 115.0, "hp_mult": 1.16, "weight": -24.0, "max_boost_add": 1.2, "redline_add": 850.0
		},
		{
			"id": "pis_ti_carbon", "name": "Титаново-карбонові поршні Pro", "price": 26000,
			"model": "res://models/parts/piston_titanium_carbon.glb",
			"desc": "+260 к.с. (x1.28) | +2.0 Bar | +1400 RPM",
			"hp_add": 260.0, "hp_mult": 1.28, "weight": -34.0, "max_boost_add": 2.0, "redline_add": 1400.0
		}
	],
	"valves": [
		{
			"id": "val_2v", "name": "2 клапани / циліндр (SOHC)", "price": 0,
			"model": "res://models/parts/valves_2v.glb",
			"desc": "Базова продувка ГБЦ | Сток оберти",
			"hp_add": 0.0, "hp_mult": 1.00, "weight": 0.0, "redline_add": 0.0
		},
		{
			"id": "val_3v", "name": "3 клапани / циліндр (2 вп. + 1 вип.)", "price": 2100,
			"model": "res://models/parts/valves_3v.glb",
			"desc": "+35 к.с. (x1.07) | +350 RPM",
			"hp_add": 35.0, "hp_mult": 1.07, "weight": -4.0, "redline_add": 350.0
		},
		{
			"id": "val_4v", "name": "4 клапани / циліндр (DOHC 16V/32V)", "price": 6800,
			"model": "res://models/parts/valves_4v.glb",
			"desc": "+95 к.с. (x1.15) | +750 RPM",
			"hp_add": 95.0, "hp_mult": 1.15, "weight": -8.0, "redline_add": 750.0
		},
		{
			"id": "val_5v", "name": "5 титанових клапанів / циліндр Racing", "price": 21500,
			"model": "res://models/parts/valves_5v.glb",
			"desc": "+210 к.с. (x1.25) | +1300 RPM",
			"hp_add": 210.0, "hp_mult": 1.25, "weight": -16.0, "redline_add": 1300.0
		}
	],
	"block": [
		{
			"id": "blk_cast_iron", "name": "Чавунний блок циліндрів (Сток)", "price": 0,
			"model": "res://models/parts/block_cast_iron.glb",
			"desc": "Базовий ліміт 0.9 Bar | Важкий чавун",
			"hp_add": 0.0, "hp_mult": 1.00, "weight": 0.0, "base_max_boost": 0.9
		},
		{
			"id": "blk_aluminum", "name": "Алюмінієвий посилений блок", "price": 3200,
			"model": "res://models/parts/block_aluminum.glb",
			"desc": "+40 к.с. (x1.06) | Ліміт 1.5 Bar | -38 кг",
			"hp_add": 40.0, "hp_mult": 1.06, "weight": -38.0, "base_max_boost": 1.5
		},
		{
			"id": "blk_magnesium", "name": "Магнієвий сплав з гільзами Darton", "price": 11800,
			"model": "res://models/parts/block_magnesium.glb",
			"desc": "+110 к.с. (x1.13) | Ліміт 2.2 Bar | -64 кг",
			"hp_add": 110.0, "hp_mult": 1.13, "weight": -64.0, "base_max_boost": 2.2
		},
		{
			"id": "blk_billet_cnc", "name": "Фрезерований Billet CNC Титан-Алюм.", "price": 38000,
			"model": "res://models/parts/block_billet_cnc.glb",
			"desc": "+250 к.с. (x1.22) | Ліміт 3.0 Bar | -52 кг",
			"hp_add": 250.0, "hp_mult": 1.22, "weight": -52.0, "base_max_boost": 3.0
		}
	],
	"turbo": [
		{
			"id": "trb_none", "name": "Атмосферний (без наддуву)", "price": 0,
			"model": "", "mount": "Mount_Turbo", "boost_type": "na",
			"desc": "0.0 Bar | Миттєвий відгук педалі",
			"boost_bar": 0.0, "hp_mult": 1.00, "spool_rate": 0.0, "weight": 0.0
		},
		{
			"id": "trb_s1", "name": "Турбіна Stage 1 Street (1.0 Bar)", "price": 2200,
			"model": "res://models/parts/turbo_single_kit.glb", "mount": "Mount_Turbo", "boost_type": "turbo",
			"desc": "Одиночна турбіна | x1.32 потужності",
			"boost_bar": 1.0, "hp_mult": 1.32, "spool_rate": 2.3, "weight": 18.0
		},
		{
			"id": "trb_s2", "name": "Турбіна Stage 2 Ball-Bearing (1.8 Bar)", "price": 8400,
			"model": "res://models/parts/turbo_stage2_sport.glb", "mount": "Mount_Turbo", "boost_type": "turbo",
			"desc": "Шарикопідшипникова | x1.64 потужності",
			"boost_bar": 1.8, "hp_mult": 1.64, "spool_rate": 2.1, "weight": 24.0
		},
		{
			"id": "trb_s3", "name": "Турбіна Stage 3 Pro-Mod 98mm (2.8 Bar)", "price": 26000,
			"model": "res://models/parts/turbo_stage3_promod.glb", "mount": "Mount_Turbo", "boost_type": "turbo",
			"desc": "Величезна 98мм равлик | x2.12 потужності",
			"boost_bar": 2.8, "hp_mult": 2.12, "spool_rate": 1.65, "weight": 32.0
		},
		{
			"id": "trb_twin", "name": "Подвійна Бі-Турбо система (3.4 Bar)", "price": 46000,
			"model": "res://models/parts/turbo_twin_kit.glb", "mount": "Mount_Turbo", "boost_type": "twin_turbo",
			"desc": "2 симетричні турбіни | x2.42 потужності",
			"boost_bar": 3.4, "hp_mult": 2.42, "spool_rate": 2.45, "weight": 44.0
		},
		{
			"id": "sc_s1", "name": "Нагнітач Stage 1 Відцентровий (0.9 Bar)", "price": 2900,
			"model": "res://models/parts/sc_centrifugal.glb", "mount": "Mount_Turbo", "boost_type": "supercharger",
			"desc": "Ремінний привід | Швидкий роздув x1.28",
			"boost_bar": 0.9, "hp_mult": 1.28, "spool_rate": 3.6, "weight": 20.0
		},
		{
			"id": "sc_s2", "name": "Нагнітач Stage 2 Гвинтовий Whipple (1.7 Bar)", "price": 11500,
			"model": "res://models/parts/sc_twin_screw.glb", "mount": "Mount_Blower", "boost_type": "supercharger",
			"desc": "Встановлюється зверху | Тяга з низів x1.58",
			"boost_bar": 1.7, "hp_mult": 1.58, "spool_rate": 4.4, "weight": 36.0
		},
		{
			"id": "sc_s3", "name": "Нагнітач Stage 3 Roots 14-71 Blower (3.2 Bar)", "price": 42000,
			"model": "res://models/parts/supercharger_blower.glb", "mount": "Mount_Blower", "boost_type": "supercharger",
			"desc": "Хромований монстр над капотом | x2.35",
			"boost_bar": 3.2, "hp_mult": 2.35, "spool_rate": 5.2, "weight": 62.0
		}
	],
	"nos": [
		{"id": "nos_none", "name": "Немає NOS", "price": 0, "model": "", "desc": "Без закису азоту", "nos_hp": 0.0, "nos_time": 0.0, "weight": 0.0},
		{"id": "nos_100", "name": "NOS Dual Kit (+120 к.с.)", "price": 1800, "model": "res://models/parts/nos_nitrous_kit.glb", "desc": "+120 к.с. на 3.0 сек", "nos_hp": 120.0, "nos_time": 3.0, "weight": 14.0},
		{"id": "nos_350", "name": "NOS Pro Direct Port (+380 к.с.)", "price": 14000, "model": "res://models/parts/nos_nitrous_kit.glb", "desc": "+380 к.с. на 4.2 сек", "nos_hp": 380.0, "nos_time": 4.2, "weight": 20.0}
	],
	"gearbox": [
		{"id": "gb_stock", "name": "5-ст. Сток КПП", "price": 0, "model": "res://models/parts/gearbox_6spd_seq.glb", "desc": "Перемикання 0.22 с", "gears": 5, "shift_delay": 0.22, "eff": 1.0, "weight": 0.0},
		{"id": "gb_seq", "name": "6-ст. Секвентальна КПП", "price": 8500, "model": "res://models/parts/gearbox_6spd_seq.glb", "desc": "Перемикання 0.05 с | ККД x1.14", "gears": 6, "shift_delay": 0.05, "eff": 1.14, "weight": -20.0},
		{"id": "gb_glide", "name": "3-ст. Драг Powerglide SFI", "price": 24000, "model": "res://models/parts/gearbox_powerglide.glb", "desc": "Перемикання 0.02 с | ККД x1.24", "gears": 3, "shift_delay": 0.02, "eff": 1.24, "weight": -28.0}
	],
	"tires": [
		{"id": "tir_street", "name": "Дорожня гума (Сток)", "price": 0, "desc": "Базовий зачіп", "use_drag_wheels": false, "grip_add": 0.0, "weight": 0.0},
		{"id": "tir_slick", "name": "Драг-сліки + Скінні", "price": 3600, "desc": "+0.58 зачепу | Легкі диски", "use_drag_wheels": true, "grip_add": 0.58, "weight": -12.0},
		{"id": "tir_pro", "name": "Про-сліки 33x16 Beadlock", "price": 14000, "desc": "+1.05 зачепу | Бедлоки", "use_drag_wheels": true, "grip_add": 1.05, "weight": -18.0}
	],
	"chassis": [
		{"id": "ch_stock", "name": "Сток кузов", "price": 0, "desc": "Заводська вага", "weight": 0.0, "wheelie_bar": false, "parachute": false},
		{"id": "ch_light", "name": "Полегшення кузова (-120 кг)", "price": 2200, "desc": "Карбон та зняття обшивки", "weight": -120.0, "wheelie_bar": false, "parachute": false},
		{"id": "ch_wbar", "name": "Трубчастий Віллі-бар (-180 кг)", "price": 6800, "desc": "Тримає старт без перевороту", "weight": -180.0, "wheelie_bar": true, "parachute": false},
		{"id": "ch_promod", "name": "Віллі-бар + Подвійний Парашут (-260 кг)", "price": 22000, "desc": "Повний драг-пакет Pro Mod", "weight": -260.0, "wheelie_bar": true, "parachute": true}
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
