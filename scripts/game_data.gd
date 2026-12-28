extends RefCounted

const CARS: Array = [
	{
		"id": "vaz_2107", "name": "ВАЗ-2107", "tier": 1, "price": 0,
		"model": "res://models/cars/car_01_vaz_2107.glb",
		"eng_scale": 0.80, "stock_eng": "res://models/parts/eng_i4_forged.glb",
		"base_hp": 78.0, "base_disp": 1.6, "base_weight": 1030.0, "base_grip": 0.92,
		"drag_cd": 0.45, "frontal_area": 2.05, "wheelbase": 2.42, "cg_height": 0.56, "wheel_radius": 0.31,
		"base_redline": 6200.0,
		"default_paint": Color(0.74, 0.11, 0.10)
	},
	{
		"id": "bmw_e30", "name": "BMW E30", "tier": 1, "price": 3200,
		"model": "res://models/cars/car_02_bmw_e30.glb",
		"eng_scale": 0.82, "stock_eng": "res://models/parts/eng_i4_forged.glb",
		"base_hp": 138.0, "base_disp": 2.3, "base_weight": 1120.0, "base_grip": 1.02,
		"drag_cd": 0.38, "frontal_area": 1.98, "wheelbase": 2.57, "cg_height": 0.52, "wheel_radius": 0.32,
		"base_redline": 6800.0,
		"default_paint": Color(0.16, 0.19, 0.25)
	},
	{
		"id": "honda_civic", "name": "Honda Civic EK", "tier": 2, "price": 7500,
		"model": "res://models/cars/car_03_honda_civic_ek.glb",
		"eng_scale": 0.78, "stock_eng": "res://models/parts/eng_i4_forged.glb",
		"base_hp": 175.0, "base_disp": 1.8, "base_weight": 1050.0, "base_grip": 1.06,
		"drag_cd": 0.34, "frontal_area": 1.94, "wheelbase": 2.62, "cg_height": 0.50, "wheel_radius": 0.31,
		"base_redline": 8200.0,
		"default_paint": Color(0.94, 0.76, 0.06)
	},
	{
		"id": "bmw_e36", "name": "BMW E36 M3", "tier": 2, "price": 12000,
		"model": "res://models/cars/car_04_bmw_e36_m3.glb",
		"eng_scale": 0.86, "stock_eng": "res://models/parts/eng_i6_2jz.glb",
		"base_hp": 245.0, "base_disp": 3.0, "base_weight": 1360.0, "base_grip": 1.14,
		"drag_cd": 0.32, "frontal_area": 2.02, "wheelbase": 2.70, "cg_height": 0.50, "wheel_radius": 0.325,
		"base_redline": 7300.0,
		"default_paint": Color(0.06, 0.32, 0.78)
	},
	{
		"id": "dodge_charger", "name": "Dodge Charger '69", "tier": 3, "price": 24000,
		"model": "res://models/cars/car_05_dodge_charger_69.glb",
		"eng_scale": 0.94, "stock_eng": "res://models/parts/eng_v8_hemi.glb",
		"base_hp": 375.0, "base_disp": 7.0, "base_weight": 1620.0, "base_grip": 1.16,
		"drag_cd": 0.41, "frontal_area": 2.24, "wheelbase": 2.97, "cg_height": 0.55, "wheel_radius": 0.36,
		"base_redline": 6000.0,
		"default_paint": Color(0.90, 0.26, 0.04)
	},
	{
		"id": "chevy_camaro", "name": "Camaro SS '69", "tier": 3, "price": 28000,
		"model": "res://models/cars/car_06_chevy_camaro_69.glb",
		"eng_scale": 0.92, "stock_eng": "res://models/parts/eng_v8_hemi.glb",
		"base_hp": 395.0, "base_disp": 6.5, "base_weight": 1520.0, "base_grip": 1.20,
		"drag_cd": 0.39, "frontal_area": 2.16, "wheelbase": 2.74, "cg_height": 0.53, "wheel_radius": 0.36,
		"base_redline": 6200.0,
		"default_paint": Color(0.07, 0.36, 0.18)
	},
	{
		"id": "toyota_supra", "name": "Toyota Supra MK4", "tier": 4, "price": 55000,
		"model": "res://models/cars/car_07_toyota_supra_mk4.glb",
		"eng_scale": 0.88, "stock_eng": "res://models/parts/eng_i6_2jz.glb",
		"base_hp": 330.0, "base_disp": 3.0, "base_weight": 1490.0, "base_grip": 1.28,
		"drag_cd": 0.31, "frontal_area": 2.00, "wheelbase": 2.55, "cg_height": 0.48, "wheel_radius": 0.34,
		"base_redline": 7200.0,
		"default_paint": Color(0.94, 0.95, 0.96)
	},
	{
		"id": "nissan_gtr", "name": "Nissan GT-R R35", "tier": 4, "price": 78000,
		"model": "res://models/cars/car_08_nissan_gtr_r35.glb",
		"eng_scale": 0.90, "stock_eng": "res://models/parts/eng_v8_hemi.glb",
		"base_hp": 565.0, "base_disp": 3.8, "base_weight": 1720.0, "base_grip": 1.52,
		"drag_cd": 0.27, "frontal_area": 2.08, "wheelbase": 2.78, "cg_height": 0.49, "wheel_radius": 0.35,
		"base_redline": 7100.0,
		"default_paint": Color(0.56, 0.59, 0.64)
	},
	{
		"id": "camaro_promod", "name": "Camaro Pro Mod", "tier": 5, "price": 180000,
		"model": "res://models/cars/car_09_camaro_promod.glb",
		"eng_scale": 0.98, "stock_eng": "res://models/parts/eng_v8_top_fuel.glb",
		"base_hp": 1250.0, "base_disp": 8.6, "base_weight": 1180.0, "base_grip": 1.78,
		"drag_cd": 0.29, "frontal_area": 2.12, "wheelbase": 2.92, "cg_height": 0.44, "wheel_radius": 0.385,
		"base_redline": 8200.0,
		"default_paint": Color(0.42, 0.06, 0.62)
	},
	{
		"id": "top_fuel", "name": "Top Fuel Dragster", "tier": 5, "price": 450000,
		"model": "res://models/cars/car_10_top_fuel_dragster.glb",
		"eng_scale": 1.05, "stock_eng": "res://models/parts/eng_v8_top_fuel.glb",
		"base_hp": 2600.0, "base_disp": 8.2, "base_weight": 980.0, "base_grip": 2.25,
		"drag_cd": 0.34, "frontal_area": 1.65, "wheelbase": 6.10, "cg_height": 0.42, "wheel_radius": 0.44,
		"base_redline": 8600.0,
		"default_paint": Color(0.95, 0.72, 0.06)
	}
]

const PART_CATEGORIES: Array[String] = [
	"engine", "block", "pistons", "valves", "turbo", "nos", "gearbox", "tires", "chassis"
]

const PARTS: Dictionary = {
	"engine": [
		{
			"id": "eng_stock", "name": "Рідний двигун авто (Сток)", "price": 0,
			"model": "",
			"desc": "Заводський об'єм і базова геометрія",
			"is_stock": true, "disp_l": 0.0, "base_hp": 0.0, "weight": 0.0, "base_redline": 0.0
		},
		{
			"id": "eng_i4_forged", "name": "I4 2.0L Turbo-Ready (Свап)", "price": 3200,
			"model": "res://models/parts/eng_i4_forged.glb",
			"desc": "2.0 л | 210 к.с. база | Легкий (-25 кг), крутильний",
			"is_stock": false, "disp_l": 2.0, "base_hp": 210.0, "weight": -25.0, "base_redline": 7600.0
		},
		{
			"id": "eng_i6_2jz", "name": "I6 3.0L Twin-Cam 2JZ (Свап)", "price": 9800,
			"model": "res://models/parts/eng_i6_2jz.glb",
			"desc": "3.0 л | 330 к.с. база | Легенда під велике турбо",
			"is_stock": false, "disp_l": 3.0, "base_hp": 330.0, "weight": 35.0, "base_redline": 7400.0
		},
		{
			"id": "eng_v8_hemi", "name": "V8 7.0L Hemi Big-Block (Свап)", "price": 24000,
			"model": "res://models/parts/eng_v8_hemi.glb",
			"desc": "7.0 л | 540 к.с. база | Шалений момент з низів",
			"is_stock": false, "disp_l": 7.0, "base_hp": 540.0, "weight": 85.0, "base_redline": 6500.0
		},
		{
			"id": "eng_v8_top_fuel", "name": "V8 8.2L Nitro Pro-Billet (Свап)", "price": 92000,
			"model": "res://models/parts/eng_v8_top_fuel.glb",
			"desc": "8.2 л | 1380 к.с. база | Гоночний драг-монстр",
			"is_stock": false, "disp_l": 8.2, "base_hp": 1380.0, "weight": 110.0, "base_redline": 8400.0
		}
	],
	"block": [
		{
			"id": "blk_cast_iron", "name": "Чавунний блок циліндрів", "price": 0,
			"model": "res://models/parts/block_cast_iron.glb",
			"desc": "Важкий (+32 кг), але тримає великий буст до 2.3 Bar",
			"hp_mult": 1.00, "weight": 32.0, "max_boost": 2.3
		},
		{
			"id": "blk_aluminum", "name": "Алюмінієвий блок циліндрів", "price": 3400,
			"model": "res://models/parts/block_aluminum.glb",
			"desc": "Легший (-24 кг) | Середній ліміт бусту 1.6 Bar",
			"hp_mult": 1.04, "weight": -24.0, "max_boost": 1.6
		},
		{
			"id": "blk_magnesium", "name": "Ультралегкий магнієвий блок", "price": 11500,
			"model": "res://models/parts/block_magnesium.glb",
			"desc": "Ультралегкий (-68 кг), крихкий під наддув (ліміт 1.1 Bar)",
			"hp_mult": 1.08, "weight": -68.0, "max_boost": 1.1
		},
		{
			"id": "blk_billet_cnc", "name": "Фрезерований Billet CNC блок", "price": 39000,
			"model": "res://models/parts/block_billet_cnc.glb",
			"desc": "Легкий (-46 кг) і тримає екстремальний буст 4.2 Bar",
			"hp_mult": 1.16, "weight": -46.0, "max_boost": 4.2
		}
	],
	"pistons": [
		{
			"id": "pis_cast_iron", "name": "Чавунні поршні (Сток)", "price": 0,
			"model": "res://models/parts/piston_cast_iron.glb",
			"desc": "Сток відсічка | Слабкі під буст (ліміт 0.9 Bar)",
			"hp_mult": 1.00, "weight": 0.0, "max_boost": 0.9, "redline_add": 0.0
		},
		{
			"id": "pis_forged_alu", "name": "Ковані алюмінієві поршні", "price": 2400,
			"model": "res://models/parts/piston_forged_alu.glb",
			"desc": "Міцна ковка: ліміт 2.4 Bar | +350 RPM | x1.07 к.с.",
			"hp_mult": 1.07, "weight": -8.0, "max_boost": 2.4, "redline_add": 350.0
		},
		{
			"id": "pis_magnesium", "name": "Поршні з магнієвого сплаву", "price": 7800,
			"model": "res://models/parts/piston_magnesium.glb",
			"desc": "Легка ШПГ: +700 RPM | Середній буст 1.5 Bar | x1.12 к.с.",
			"hp_mult": 1.12, "weight": -18.0, "max_boost": 1.5, "redline_add": 700.0
		},
		{
			"id": "pis_ti_carbon", "name": "Титаново-карбонові поршні Pro", "price": 27000,
			"model": "res://models/parts/piston_titanium_carbon.glb",
			"desc": "Топ ШПГ: +1400 RPM | Ліміт бусту 4.2 Bar | x1.22 к.с.",
			"hp_mult": 1.22, "weight": -26.0, "max_boost": 4.2, "redline_add": 1400.0
		}
	],
	"valves": [
		{
			"id": "val_2v", "name": "ГБЦ 2 клапани / цил. (SOHC 2V)", "price": 0,
			"model": "res://models/parts/valves_2v.glb",
			"desc": "Пік моменту на низах (48% RPM) | Сток оберти",
			"hp_mult": 1.00, "weight": 0.0, "redline_add": 0.0,
			"peak_rpm_ratio": 0.50, "low_tq_mult": 1.12, "high_tq_mult": 0.78
		},
		{
			"id": "val_3v", "name": "ГБЦ 3 клапани / цил. (3V)", "price": 2200,
			"model": "res://models/parts/valves_3v.glb",
			"desc": "Баланс низів і середини | +300 RPM | x1.07 к.с.",
			"hp_mult": 1.07, "weight": -4.0, "redline_add": 300.0,
			"peak_rpm_ratio": 0.62, "low_tq_mult": 1.05, "high_tq_mult": 0.90
		},
		{
			"id": "val_4v", "name": "ГБЦ 4 клапани / цил. (DOHC 4V)", "price": 7200,
			"model": "res://models/parts/valves_4v.glb",
			"desc": "Потужна продувка на верхах | +750 RPM | x1.16 к.с.",
			"hp_mult": 1.16, "weight": -8.0, "redline_add": 750.0,
			"peak_rpm_ratio": 0.76, "low_tq_mult": 0.96, "high_tq_mult": 1.06
		},
		{
			"id": "val_5v", "name": "ГБЦ 5 титанових клапанів (5V Racing)", "price": 22000,
			"model": "res://models/parts/valves_5v.glb",
			"desc": "Макс. продувка під високі RPM і турбо | +1250 RPM | x1.27",
			"hp_mult": 1.27, "weight": -15.0, "redline_add": 1250.0,
			"peak_rpm_ratio": 0.86, "low_tq_mult": 0.90, "high_tq_mult": 1.18
		}
	],
	"turbo": [
		{
			"id": "trb_none", "name": "Атмосферний впуск (NA)", "price": 0,
			"model": "", "mount": "Mount_Turbo", "type": "na", "boost_type": "na",
			"desc": "0.0 Bar | Миттєвий відгук без турболагу",
			"boost_bar": 0.0, "boost_eff": 0.0, "spool_rate": 0.0, "spool_rpm_min": 0.0, "weight": 0.0
		},
		{
			"id": "trb_s1", "name": "Турбіна Stage 1 Street (1.0 Bar)", "price": 2400,
			"model": "res://models/parts/turbo_single_kit.glb", "mount": "Mount_Turbo", "type": "turbo", "boost_type": "turbo",
			"desc": "Ранній спул з 2800 RPM | Малий лаг",
			"boost_bar": 1.0, "boost_eff": 0.42, "spool_rate": 2.5, "spool_rpm_min": 2800.0, "weight": 18.0
		},
		{
			"id": "trb_s2", "name": "Турбіна Stage 2 Sport BB (1.8 Bar)", "price": 8800,
			"model": "res://models/parts/turbo_stage2_sport.glb", "mount": "Mount_Turbo", "type": "turbo", "boost_type": "turbo",
			"desc": "Шарикопідшипник | Спул з 3600 RPM",
			"boost_bar": 1.8, "boost_eff": 0.48, "spool_rate": 2.0, "spool_rpm_min": 3600.0, "weight": 24.0
		},
		{
			"id": "trb_s3", "name": "Турбіна Stage 3 Pro-Mod 98mm (2.8 Bar)", "price": 26500,
			"model": "res://models/parts/turbo_stage3_promod.glb", "mount": "Mount_Turbo", "type": "turbo", "boost_type": "turbo",
			"desc": "Величезний равлик: сильний лаг до 4600 RPM, вибух на верхах",
			"boost_bar": 2.8, "boost_eff": 0.52, "spool_rate": 1.35, "spool_rpm_min": 4600.0, "weight": 34.0
		},
		{
			"id": "trb_twin", "name": "Бі-Турбо Pro Symmetrical (3.4 Bar)", "price": 48000,
			"model": "res://models/parts/turbo_twin_kit.glb", "mount": "Mount_Turbo", "type": "turbo", "boost_type": "twin_turbo",
			"desc": "2 турбіни: швидший спул з 3800 RPM і шалений потік",
			"boost_bar": 3.4, "boost_eff": 0.54, "spool_rate": 2.15, "spool_rpm_min": 3800.0, "weight": 44.0
		},
		{
			"id": "sc_s1", "name": "Відцентровий нагнітач ProCharger (1.2 Bar)", "price": 3500,
			"model": "res://models/parts/sc_centrifugal.glb", "mount": "Mount_Turbo", "type": "centrifugal", "boost_type": "supercharger",
			"desc": "Буст росте як квадрат обертів (максимум біля відсічки)",
			"boost_bar": 1.2, "boost_eff": 0.44, "spool_rate": 7.0, "spool_rpm_min": 1800.0, "weight": 21.0
		},
		{
			"id": "sc_s2", "name": "Гвинтовий компресор Whipple (1.8 Bar)", "price": 12500,
			"model": "res://models/parts/sc_twin_screw.glb", "mount": "Mount_Blower", "type": "screw", "boost_type": "supercharger",
			"desc": "Миттєвий буст з холостих, рівна полиця моменту",
			"boost_bar": 1.8, "boost_eff": 0.46, "spool_rate": 11.0, "spool_rpm_min": 1200.0, "weight": 36.0
		},
		{
			"id": "sc_s3", "name": "Нагнітач Roots 14-71 Blower (3.2 Bar)", "price": 43000,
			"model": "res://models/parts/supercharger_blower.glb", "mount": "Mount_Blower", "type": "roots", "boost_type": "supercharger",
			"desc": "Хромований монстр: миттєвий підрив зі старту!",
			"boost_bar": 3.2, "boost_eff": 0.47, "spool_rate": 13.0, "spool_rpm_min": 1100.0, "weight": 64.0
		}
	],
	"nos": [
		{"id": "nos_none", "name": "Немає NOS", "price": 0, "model": "", "desc": "Без закису азоту", "nos_hp": 0.0, "nos_time": 0.0, "weight": 0.0},
		{"id": "nos_100", "name": "NOS Dual Kit (+125 к.с.)", "price": 1800, "model": "res://models/parts/nos_nitrous_kit.glb", "desc": "+125 к.с. на 3.0 сек", "nos_hp": 125.0, "nos_time": 3.0, "weight": 14.0},
		{"id": "nos_350", "name": "NOS Pro Direct Port (+380 к.с.)", "price": 14000, "model": "res://models/parts/nos_nitrous_kit.glb", "desc": "+380 к.с. на 4.2 сек", "nos_hp": 380.0, "nos_time": 4.2, "weight": 20.0}
	],
	"gearbox": [
		{
			"id": "gb_stock", "name": "5-ст. Механічна КПП (Сток)", "price": 0,
			"model": "res://models/parts/gearbox_6spd_seq.glb",
			"desc": "5 передач | Перемикання 0.20 с | ККД 88%",
			"gears": 5, "ratios": [3.25, 2.08, 1.44, 1.06, 0.84], "shift_delay": 0.20, "eff": 0.88, "weight": 0.0
		},
		{
			"id": "gb_seq", "name": "6-ст. Кулачкова Секвенталка", "price": 8500,
			"model": "res://models/parts/gearbox_6spd_seq.glb",
			"desc": "6 щільних передач | Бліц 0.06 с | ККД 93%",
			"gears": 6, "ratios": [3.40, 2.36, 1.75, 1.35, 1.08, 0.89], "shift_delay": 0.06, "eff": 0.93, "weight": -18.0
		},
		{
			"id": "gb_glide", "name": "2/3-ст. Драг Powerglide Pro", "price": 24000,
			"model": "res://models/parts/gearbox_powerglide.glb",
			"desc": "3 довгі драг-передачі | Без втрати бусту 0.03 с | ККД 95%",
			"gears": 3, "ratios": [2.18, 1.42, 1.00], "shift_delay": 0.03, "eff": 0.95, "weight": -26.0
		}
	],
	"tires": [
		{"id": "tir_street", "name": "Дорожня гума (Сток)", "price": 0, "desc": "Базовий зачіп (буксує >300 к.с.)", "use_drag_wheels": false, "grip_add": 0.0, "weight": 0.0},
		{"id": "tir_slick", "name": "Драг-сліки Mickey + Скінні", "price": 3600, "desc": "+0.58 зачепу | М'яка боковина", "use_drag_wheels": true, "grip_add": 0.58, "weight": -12.0},
		{"id": "tir_pro", "name": "Про-сліки 33x16 Beadlock", "price": 14000, "desc": "+1.08 зачепу | Максимальний старт з виллі", "use_drag_wheels": true, "grip_add": 1.08, "weight": -18.0}
	],
	"chassis": [
		{"id": "ch_stock", "name": "Сток кузов", "price": 0, "desc": "Заводська вага", "weight": 0.0, "wheelie_bar": false, "parachute": false},
		{"id": "ch_light", "name": "Полегшення кузова (-120 кг)", "price": 2200, "desc": "Карбон та зняття обшивки", "weight": -120.0, "wheelie_bar": false, "parachute": false},
		{"id": "ch_wbar", "name": "Трубчастий Віллі-бар (-180 кг)", "price": 6800, "desc": "Обмежує кут віллі і тримає розгін", "weight": -180.0, "wheelie_bar": true, "parachute": false},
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

const RACE_DISTANCES: Array = [
	{"meters": 100.0, "label": "100 м"},
	{"meters": 500.0, "label": "500 м"},
	{"meters": 1000.0, "label": "1 км"},
	{"meters": 2000.0, "label": "2 км"}
]

const RACE_MAPS: Array = [
	{"id": "drag_strip", "name": "Автодром (Драг-стрип)", "short": "Автодром"},
	{"id": "night_highway", "name": "Нічне шосе", "short": "Ніч"},
	{"id": "airfield", "name": "Закинутий аеродром", "short": "Аеродром"},
	{"id": "desert_road", "name": "Пустельна пряма", "short": "Пустеля"}
]

const TOURNAMENTS: Array = [
	{"id": "free", "name": "Вільний заїзд (Тренування)", "min_hp": 0, "max_hp": 99999, "entry_fee": 0, "rounds": 1, "prize": 0, "bot_hp_mult": 0.94},
	{"id": "street_250", "name": "Клас Street (до 250 к.с.)", "min_hp": 0, "max_hp": 250, "entry_fee": 450, "rounds": 3, "prize": 2000, "bot_hp_mult": 0.96},
	{"id": "sport_450", "name": "Клас Sport (200 – 450 к.с.)", "min_hp": 200, "max_hp": 450, "entry_fee": 1050, "rounds": 3, "prize": 4800, "bot_hp_mult": 0.98},
	{"id": "super_650", "name": "Клас Super (400 – 650 к.с.)", "min_hp": 400, "max_hp": 650, "entry_fee": 2200, "rounds": 3, "prize": 9800, "bot_hp_mult": 1.00},
	{"id": "pro_street_800", "name": "Клас Pro Street (600 – 800 к.с.)", "min_hp": 600, "max_hp": 800, "entry_fee": 3800, "rounds": 3, "prize": 17000, "bot_hp_mult": 1.01},
	{"id": "outlaw_1000", "name": "Клас Outlaw (800 – 1000 к.с.)", "min_hp": 800, "max_hp": 1000, "entry_fee": 6200, "rounds": 4, "prize": 28000, "bot_hp_mult": 1.02},
	{"id": "promod_2000", "name": "Клас Pro Mod (1000 – 2000 к.с.)", "min_hp": 1000, "max_hp": 2000, "entry_fee": 11000, "rounds": 4, "prize": 50000, "bot_hp_mult": 1.03},
	{"id": "top_fuel_unlim", "name": "Клас Top Fuel (від 1800 к.с.)", "min_hp": 1800, "max_hp": 99999, "entry_fee": 20000, "rounds": 4, "prize": 90000, "bot_hp_mult": 1.04}
]

static func format_distance_label(dist_m: float) -> String:
	for d_var: Variant in RACE_DISTANCES:
		if d_var is Dictionary:
			var dd: Dictionary = d_var as Dictionary
			if is_equal_approx(float(dd["meters"]), dist_m):
				return str(dd["label"])
	if dist_m >= 1000.0:
		return "%.0f км" % (dist_m / 1000.0)
	return "%.0f м" % dist_m

static func get_map_by_id(map_id: String) -> Dictionary:
	for m_var: Variant in RACE_MAPS:
		if m_var is Dictionary:
			var md: Dictionary = m_var as Dictionary
			if str(md["id"]) == map_id:
				return md
	return RACE_MAPS[0] as Dictionary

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
