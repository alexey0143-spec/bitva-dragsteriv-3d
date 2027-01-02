extends RefCounted

const CARS: Array = [
	# ==================== ТИР 1 ====================
	{
		"id": "vaz_2107", "name": "ВАЗ-2107", "tier": 1, "price": 0, "drivetrain": "RWD",
		"model": "res://models/cars/car_01_vaz_2107.glb",
		"eng_scale": 0.78, "stock_eng": "res://models/parts/eng_i4_forged.glb",
		"base_hp": 78.0, "base_disp": 1.6, "base_weight": 1030.0, "base_grip": 0.92,
		"drag_cd": 0.45, "frontal_area": 2.05, "wheelbase": 2.46, "cg_height": 0.56, "wheel_radius": 0.305,
		"base_redline": 6200.0,
		"default_paint": Color(0.76, 0.10, 0.09)
	},
	{
		"id": "vaz_2108", "name": "Mazda MX-5 Miata", "tier": 1, "price": 2200, "drivetrain": "RWD",
		"model": "res://models/cars/car_11_mazda_mx5.glb",
		"eng_scale": 0.76, "stock_eng": "res://models/parts/eng_i4_forged.glb",
		"base_hp": 140.0, "base_disp": 1.8, "base_weight": 1050.0, "base_grip": 1.04,
		"drag_cd": 0.34, "frontal_area": 1.78, "wheelbase": 2.27, "cg_height": 0.45, "wheel_radius": 0.295,
		"base_redline": 7200.0,
		"default_paint": Color(0.86, 0.12, 0.10)
	},
	{
		"id": "vw_golf_gti", "name": "VW Golf GTI Mk2", "tier": 1, "price": 2900, "drivetrain": "FWD",
		"model": "res://models/cars/car_12_vw_golf_gti.glb",
		"eng_scale": 0.78, "stock_eng": "res://models/parts/eng_i4_forged.glb",
		"base_hp": 139.0, "base_disp": 1.8, "base_weight": 980.0, "base_grip": 1.02,
		"drag_cd": 0.35, "frontal_area": 1.96, "wheelbase": 2.48, "cg_height": 0.52, "wheel_radius": 0.305,
		"base_redline": 7000.0,
		"default_paint": Color(0.84, 0.11, 0.11)
	},
	{
		"id": "bmw_e30", "name": "BMW E30 M3", "tier": 1, "price": 4400, "drivetrain": "RWD",
		"model": "res://models/cars/car_02_bmw_e30.glb",
		"eng_scale": 0.80, "stock_eng": "res://models/parts/eng_i4_forged.glb",
		"base_hp": 195.0, "base_disp": 2.3, "base_weight": 1165.0, "base_grip": 1.06,
		"drag_cd": 0.35, "frontal_area": 1.98, "wheelbase": 2.57, "cg_height": 0.51, "wheel_radius": 0.32,
		"base_redline": 7300.0,
		"default_paint": Color(0.18, 0.21, 0.27)
	},

	# ==================== ТИР 2 ====================
	{
		"id": "honda_civic", "name": "Honda Civic EK9", "tier": 2, "price": 7500, "drivetrain": "FWD",
		"model": "res://models/cars/car_03_honda_civic_ek.glb",
		"eng_scale": 0.76, "stock_eng": "res://models/parts/eng_i4_forged.glb",
		"base_hp": 185.0, "base_disp": 1.6, "base_weight": 1050.0, "base_grip": 1.08,
		"drag_cd": 0.33, "frontal_area": 1.94, "wheelbase": 2.60, "cg_height": 0.49, "wheel_radius": 0.31,
		"base_redline": 8400.0,
		"default_paint": Color(0.95, 0.77, 0.06)
	},
	{
		"id": "mazda_rx7_fc", "name": "Mazda RX-7 FC3S", "tier": 2, "price": 9800, "drivetrain": "RWD",
		"model": "res://models/cars/car_13_mazda_rx7_fc.glb",
		"eng_scale": 0.78, "stock_eng": "res://models/parts/eng_i4_forged.glb",
		"base_hp": 215.0, "base_disp": 1.3, "base_weight": 1220.0, "base_grip": 1.12,
		"drag_cd": 0.31, "frontal_area": 1.90, "wheelbase": 2.43, "cg_height": 0.48, "wheel_radius": 0.318,
		"base_redline": 7800.0,
		"default_paint": Color(0.94, 0.95, 0.97)
	},
	{
		"id": "bmw_e36", "name": "BMW E36 M3", "tier": 2, "price": 12500, "drivetrain": "RWD",
		"model": "res://models/cars/car_04_bmw_e36_m3.glb",
		"eng_scale": 0.84, "stock_eng": "res://models/parts/eng_i6_2jz.glb",
		"base_hp": 286.0, "base_disp": 3.0, "base_weight": 1380.0, "base_grip": 1.15,
		"drag_cd": 0.32, "frontal_area": 2.02, "wheelbase": 2.68, "cg_height": 0.50, "wheel_radius": 0.325,
		"base_redline": 7400.0,
		"default_paint": Color(0.07, 0.34, 0.82)
	},
	{
		"id": "nissan_silvia_s15", "name": "Nissan Silvia S15", "tier": 2, "price": 15800, "drivetrain": "RWD",
		"model": "res://models/cars/car_14_nissan_silvia_s15.glb",
		"eng_scale": 0.80, "stock_eng": "res://models/parts/eng_i4_forged.glb",
		"base_hp": 250.0, "base_disp": 2.0, "base_weight": 1240.0, "base_grip": 1.18,
		"drag_cd": 0.30, "frontal_area": 1.93, "wheelbase": 2.53, "cg_height": 0.48, "wheel_radius": 0.325,
		"base_redline": 7500.0,
		"default_paint": Color(0.14, 0.46, 0.92)
	},

	# ==================== ТИР 3 ====================
	{
		"id": "subaru_wrx_sti", "name": "Subaru Impreza WRX STI", "tier": 3, "price": 22500, "drivetrain": "AWD",
		"model": "res://models/cars/car_15_subaru_wrx_sti.glb",
		"eng_scale": 0.80, "stock_eng": "res://models/parts/eng_i4_forged.glb",
		"base_hp": 305.0, "base_disp": 2.5, "base_weight": 1440.0, "base_grip": 1.34,
		"drag_cd": 0.34, "frontal_area": 2.06, "wheelbase": 2.54, "cg_height": 0.51, "wheel_radius": 0.325,
		"base_redline": 7300.0,
		"default_paint": Color(0.05, 0.26, 0.76)
	},
	{
		"id": "mitsubishi_evo9", "name": "Mitsubishi Lancer Evo IX", "tier": 3, "price": 26000, "drivetrain": "AWD",
		"model": "res://models/cars/car_16_mitsubishi_evo9.glb",
		"eng_scale": 0.80, "stock_eng": "res://models/parts/eng_i4_forged.glb",
		"base_hp": 320.0, "base_disp": 2.0, "base_weight": 1410.0, "base_grip": 1.36,
		"drag_cd": 0.33, "frontal_area": 2.05, "wheelbase": 2.62, "cg_height": 0.50, "wheel_radius": 0.325,
		"base_redline": 7600.0,
		"default_paint": Color(0.82, 0.08, 0.10)
	},
	{
		"id": "bmw_m3_e46", "name": "BMW M3 E46", "tier": 3, "price": 29500, "drivetrain": "RWD",
		"model": "res://models/cars/car_17_bmw_m3_e46.glb",
		"eng_scale": 0.84, "stock_eng": "res://models/parts/eng_i6_2jz.glb",
		"base_hp": 343.0, "base_disp": 3.2, "base_weight": 1470.0, "base_grip": 1.24,
		"drag_cd": 0.31, "frontal_area": 2.04, "wheelbase": 2.73, "cg_height": 0.49, "wheel_radius": 0.335,
		"base_redline": 8000.0,
		"default_paint": Color(0.85, 0.68, 0.08)
	},
	{
		"id": "dodge_charger", "name": "Dodge Charger R/T '69", "tier": 3, "price": 34000, "drivetrain": "RWD",
		"model": "res://models/cars/car_05_dodge_charger_69.glb",
		"eng_scale": 0.90, "stock_eng": "res://models/parts/eng_v8_hemi.glb",
		"base_hp": 395.0, "base_disp": 7.0, "base_weight": 1620.0, "base_grip": 1.20,
		"drag_cd": 0.40, "frontal_area": 2.22, "wheelbase": 2.98, "cg_height": 0.54, "wheel_radius": 0.36,
		"base_redline": 6100.0,
		"default_paint": Color(0.92, 0.28, 0.04)
	},

	# ==================== ТИР 4 ====================
	{
		"id": "toyota_supra", "name": "Toyota Supra MK4", "tier": 4, "price": 52000, "drivetrain": "RWD",
		"model": "res://models/cars/car_07_toyota_supra_mk4.glb",
		"eng_scale": 0.85, "stock_eng": "res://models/parts/eng_i6_2jz.glb",
		"base_hp": 330.0, "base_disp": 3.0, "base_weight": 1490.0, "base_grip": 1.28,
		"drag_cd": 0.31, "frontal_area": 2.00, "wheelbase": 2.56, "cg_height": 0.48, "wheel_radius": 0.34,
		"base_redline": 7200.0,
		"default_paint": Color(0.94, 0.95, 0.97)
	},
	{
		"id": "nissan_skyline_r34", "name": "Nissan Skyline GT-R R34", "tier": 4, "price": 62000, "drivetrain": "AWD",
		"model": "res://models/cars/car_18_nissan_skyline_r34.glb",
		"eng_scale": 0.85, "stock_eng": "res://models/parts/eng_i6_2jz.glb",
		"base_hp": 385.0, "base_disp": 2.6, "base_weight": 1540.0, "base_grip": 1.44,
		"drag_cd": 0.32, "frontal_area": 2.04, "wheelbase": 2.66, "cg_height": 0.49, "wheel_radius": 0.335,
		"base_redline": 8000.0,
		"default_paint": Color(0.06, 0.34, 0.88)
	},
	{
		"id": "dodge_hellcat", "name": "Dodge Challenger Hellcat", "tier": 4, "price": 76000, "drivetrain": "RWD",
		"model": "res://models/cars/car_20_dodge_hellcat.glb",
		"eng_scale": 0.90, "stock_eng": "res://models/parts/eng_v8_hemi.glb",
		"base_hp": 717.0, "base_disp": 6.2, "base_weight": 1980.0, "base_grip": 1.32,
		"drag_cd": 0.36, "frontal_area": 2.28, "wheelbase": 2.94, "cg_height": 0.53, "wheel_radius": 0.36,
		"base_redline": 6300.0,
		"default_paint": Color(0.46, 0.08, 0.64)
	},
	{
		"id": "porsche_911_turbo", "name": "Porsche 911 Turbo S", "tier": 4, "price": 94000, "drivetrain": "AWD",
		"model": "res://models/cars/car_19_porsche_911_turbo.glb",
		"eng_scale": 0.80, "stock_eng": "res://models/parts/eng_i6_2jz.glb",
		"base_hp": 650.0, "base_disp": 3.8, "base_weight": 1640.0, "base_grip": 1.58,
		"drag_cd": 0.28, "frontal_area": 1.98, "wheelbase": 2.45, "cg_height": 0.46, "wheel_radius": 0.35,
		"base_redline": 7400.0,
		"default_paint": Color(0.88, 0.10, 0.08)
	},

	# ==================== ТИР 5 ====================
	{
		"id": "nissan_gtr", "name": "Nissan GT-R R35 NISMO", "tier": 5, "price": 125000, "drivetrain": "AWD",
		"model": "res://models/cars/car_08_nissan_gtr_r35.glb",
		"eng_scale": 0.86, "stock_eng": "res://models/parts/eng_v8_hemi.glb",
		"base_hp": 600.0, "base_disp": 3.8, "base_weight": 1700.0, "base_grip": 1.56,
		"drag_cd": 0.27, "frontal_area": 2.08, "wheelbase": 2.78, "cg_height": 0.48, "wheel_radius": 0.35,
		"base_redline": 7200.0,
		"default_paint": Color(0.58, 0.61, 0.66)
	},
	{
		"id": "lambo_huracan", "name": "Lamborghini Huracán", "tier": 5, "price": 195000, "drivetrain": "AWD",
		"model": "res://models/cars/car_21_lambo_huracan.glb",
		"eng_scale": 0.82, "stock_eng": "res://models/parts/eng_v8_hemi.glb",
		"base_hp": 640.0, "base_disp": 5.2, "base_weight": 1420.0, "base_grip": 1.64,
		"drag_cd": 0.26, "frontal_area": 1.92, "wheelbase": 2.62, "cg_height": 0.43, "wheel_radius": 0.345,
		"base_redline": 8500.0,
		"default_paint": Color(0.34, 0.84, 0.10)
	},
	{
		"id": "bugatti_chiron", "name": "Koenigsegg Jesko Absolut", "tier": 5, "price": 360000, "drivetrain": "RWD",
		"model": "res://models/cars/car_22_koenigsegg_jesko.glb",
		"eng_scale": 0.86, "stock_eng": "res://models/parts/eng_v8_hemi.glb",
		"base_hp": 1600.0, "base_disp": 5.0, "base_weight": 1320.0, "base_grip": 1.88,
		"drag_cd": 0.24, "frontal_area": 1.88, "wheelbase": 2.70, "cg_height": 0.41, "wheel_radius": 0.355,
		"base_redline": 8500.0,
		"default_paint": Color(0.76, 0.79, 0.84)
	},
	{
		"id": "top_fuel", "name": "Top Fuel Dragster", "tier": 5, "price": 480000, "drivetrain": "RWD",
		"model": "res://models/cars/car_10_top_fuel_dragster.glb",
		"eng_scale": 1.05, "stock_eng": "res://models/parts/eng_v8_top_fuel.glb",
		"base_hp": 2600.0, "base_disp": 8.2, "base_weight": 980.0, "base_grip": 2.25,
		"drag_cd": 0.34, "frontal_area": 1.65, "wheelbase": 6.10, "cg_height": 0.42, "wheel_radius": 0.44,
		"base_redline": 8600.0,
		"default_paint": Color(0.95, 0.72, 0.06)
	}
]

const PART_CATEGORIES: Array[String] = [
	"engine", "block", "pistons", "cams", "valves",
	"turbo", "cooling", "fuel", "nos", "ecu",
	"drivetrain", "gearbox", "diff", "tires", "chassis"
]

const PARTS: Dictionary = {
	"engine": [
		{
			"id": "eng_stock", "name": "Рідний двигун авто (Сток)", "price": 0,
			"model": "",
			"desc": "Заводський об'єм і базова геометрія",
			"is_stock": true, "disp_l": 0.0, "base_hp": 0.0, "weight": 0.0, "base_redline": 0.0, "tune_ceiling": 1.00
		},
		{
			"id": "eng_i4_forged", "name": "I4 2.0L Turbo-Ready (Свап)", "price": 3200,
			"model": "res://models/parts/eng_i4_forged.glb",
			"desc": "2.0 л | 210 к.с. база | Легкий (-25 кг), крутильний",
			"is_stock": false, "disp_l": 2.0, "base_hp": 210.0, "weight": -25.0, "base_redline": 7600.0, "tune_ceiling": 1.04
		},
		{
			"id": "eng_rb26", "name": "RB26DETT 2.6L I6 (Свап)", "price": 8600,
			"model": "res://models/parts/eng_i6_2jz.glb",
			"desc": "2.6 л | 315 к.с. база | 8200 RPM, високий потенціал",
			"is_stock": false, "disp_l": 2.6, "base_hp": 315.0, "weight": 28.0, "base_redline": 8200.0, "tune_ceiling": 1.08
		},
		{
			"id": "eng_i6_2jz", "name": "2JZ-GTE 3.0L I6 (Свап)", "price": 11500,
			"model": "res://models/parts/eng_i6_2jz.glb",
			"desc": "3.0 л | 350 к.с. база | Легенда під Big Single Turbo",
			"is_stock": false, "disp_l": 3.0, "base_hp": 350.0, "weight": 35.0, "base_redline": 7600.0, "tune_ceiling": 1.12
		},
		{
			"id": "eng_ls_v8", "name": "LS V8 6.2L Aluminum (Свап)", "price": 19500,
			"model": "res://models/parts/eng_v8_hemi.glb",
			"desc": "6.2 л | 465 к.с. база | Компактний V8 для сліперів (+52 кг)",
			"is_stock": false, "disp_l": 6.2, "base_hp": 465.0, "weight": 52.0, "base_redline": 6800.0, "tune_ceiling": 1.14
		},
		{
			"id": "eng_v8_hemi", "name": "V8 7.0L Hemi Big-Block (Свап)", "price": 26000,
			"model": "res://models/parts/eng_v8_hemi.glb",
			"desc": "7.0 л | 560 к.с. база | Шалений момент з низів",
			"is_stock": false, "disp_l": 7.0, "base_hp": 560.0, "weight": 85.0, "base_redline": 6500.0, "tune_ceiling": 1.15
		},
		{
			"id": "eng_v10", "name": "V10 5.2L Racing (Свап)", "price": 46000,
			"model": "res://models/parts/eng_v8_hemi.glb",
			"desc": "5.2 л | 660 к.с. база | 8600 RPM, вибуховий характер (+68 кг)",
			"is_stock": false, "disp_l": 5.2, "base_hp": 660.0, "weight": 68.0, "base_redline": 8600.0, "tune_ceiling": 1.20
		},
		{
			"id": "eng_w16", "name": "W16 8.0L Hyper-Swap (Свап)", "price": 82000,
			"model": "res://models/parts/eng_v8_top_fuel.glb",
			"desc": "8.0 л | 1240 к.с. база | Гіперкар-свап у будь-який кузов (+125 кг)",
			"is_stock": false, "disp_l": 8.0, "base_hp": 1240.0, "weight": 125.0, "base_redline": 7200.0, "tune_ceiling": 1.25
		},
		{
			"id": "eng_v8_top_fuel", "name": "V8 8.2L Nitro Pro-Billet (Свап)", "price": 105000,
			"model": "res://models/parts/eng_v8_top_fuel.glb",
			"desc": "8.2 л | 1420 к.с. база | Гоночний драг-монстр",
			"is_stock": false, "disp_l": 8.2, "base_hp": 1420.0, "weight": 110.0, "base_redline": 8400.0, "tune_ceiling": 1.28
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
	"cams": [
		{
			"id": "cam_stock", "name": "Сток вали та шатуни", "price": 0,
			"model": "",
			"desc": "Заводська міцність і фази газорозподілу",
			"hp_mult": 1.00, "weight": 0.0, "redline_add": 0.0, "boost_limit_add": 0.0
		},
		{
			"id": "cam_street", "name": "Ковані шатуни + Спорт вали 264°", "price": 3600,
			"model": "",
			"desc": "+500 RPM | +0.45 Bar запас міцності | x1.08 к.с.",
			"hp_mult": 1.08, "weight": -5.0, "redline_add": 500.0, "boost_limit_add": 0.45
		},
		{
			"id": "cam_race", "name": "Кована ШПГ + Агресивні вали 288°", "price": 11500,
			"model": "",
			"desc": "+1050 RPM | +0.95 Bar запас міцності | x1.16 к.с.",
			"hp_mult": 1.16, "weight": -11.0, "redline_add": 1050.0, "boost_limit_add": 0.95
		},
		{
			"id": "cam_pro", "name": "Титанові вали Pro-Drag 304°", "price": 28000,
			"model": "",
			"desc": "+1600 RPM | +1.50 Bar запас міцності | x1.24 к.с.",
			"hp_mult": 1.24, "weight": -16.0, "redline_add": 1600.0, "boost_limit_add": 1.50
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
			"id": "trb_none", "name": "Атмосферний впуск (Сток NA)", "price": 0,
			"model": "", "mount": "Mount_Turbo", "type": "na", "boost_type": "na",
			"desc": "0.0 Bar | Миттєвий відгук без турболагу",
			"boost_bar": 0.0, "boost_eff": 0.0, "spool_rate": 0.0, "spool_rpm_min": 0.0, "weight": 0.0,
			"na_hp_mult": 1.0, "redline_add": 0.0
		},
		{
			"id": "trb_itb", "name": "Атмо ITB (Індивідуальні дроселі)", "price": 4200,
			"model": "", "mount": "Mount_Turbo", "type": "itb", "boost_type": "itb",
			"desc": "Миттєвий відгук | +1200 RPM | x1.24 к.с. без турбоями",
			"boost_bar": 0.0, "boost_eff": 0.0, "spool_rate": 0.0, "spool_rpm_min": 0.0, "weight": -6.0,
			"na_hp_mult": 1.24, "redline_add": 1200.0
		},
		{
			"id": "trb_s1", "name": "Single Turbo Stage 1 Street (1.0 Bar)", "price": 2400,
			"model": "res://models/parts/turbo_single_kit.glb", "mount": "Mount_Turbo", "type": "turbo", "boost_type": "turbo",
			"desc": "Ранній спул з 2800 RPM | Малий лаг",
			"boost_bar": 1.0, "boost_eff": 0.42, "spool_rate": 2.5, "spool_rpm_min": 2800.0, "weight": 18.0
		},
		{
			"id": "trb_s2", "name": "Single Turbo Stage 2 Sport BB (1.8 Bar)", "price": 8800,
			"model": "res://models/parts/turbo_stage2_sport.glb", "mount": "Mount_Turbo", "type": "turbo", "boost_type": "turbo",
			"desc": "Шарикопідшипник | Спул з 3600 RPM",
			"boost_bar": 1.8, "boost_eff": 0.48, "spool_rate": 2.0, "spool_rpm_min": 3600.0, "weight": 24.0
		},
		{
			"id": "trb_s3", "name": "Big Single Turbo 98mm (2.8 Bar)", "price": 26500,
			"model": "res://models/parts/turbo_stage3_promod.glb", "mount": "Mount_Turbo", "type": "turbo", "boost_type": "turbo",
			"desc": "Турбояма до 4600 RPM, вибуховий пінок на верхах!",
			"boost_bar": 2.8, "boost_eff": 0.53, "spool_rate": 1.35, "spool_rpm_min": 4600.0, "weight": 34.0
		},
		{
			"id": "trb_twin", "name": "Twin-Turbo Pro Symmetrical (3.4 Bar)", "price": 48000,
			"model": "res://models/parts/turbo_twin_kit.glb", "mount": "Mount_Turbo", "type": "twin_turbo", "boost_type": "twin_turbo",
			"desc": "2 турбіни: рівна тяга з 3400 RPM і шалений потік",
			"boost_bar": 3.4, "boost_eff": 0.54, "spool_rate": 2.45, "spool_rpm_min": 3400.0, "weight": 44.0
		},
		{
			"id": "sc_s1", "name": "Компресор ProCharger (1.2 Bar)", "price": 3500,
			"model": "res://models/parts/sc_centrifugal.glb", "mount": "Mount_Turbo", "type": "centrifugal", "boost_type": "supercharger",
			"desc": "Відцентровий наддув: росте до відсічки без лагу",
			"boost_bar": 1.2, "boost_eff": 0.44, "spool_rate": 7.0, "spool_rpm_min": 1800.0, "weight": 21.0
		},
		{
			"id": "sc_s2", "name": "Компресор Whipple Screw (1.8 Bar)", "price": 12500,
			"model": "res://models/parts/sc_twin_screw.glb", "mount": "Mount_Blower", "type": "screw", "boost_type": "supercharger",
			"desc": "Миттєвий момент з холостих, рівна полиця бусту",
			"boost_bar": 1.8, "boost_eff": 0.46, "spool_rate": 11.0, "spool_rpm_min": 1200.0, "weight": 36.0
		},
		{
			"id": "sc_s3", "name": "Компресор Roots 14-71 Blower (3.2 Bar)", "price": 43000,
			"model": "res://models/parts/supercharger_blower.glb", "mount": "Mount_Blower", "type": "roots", "boost_type": "supercharger",
			"desc": "Максимальний момент зі старту, хромований нагнітач!",
			"boost_bar": 3.2, "boost_eff": 0.47, "spool_rate": 13.0, "spool_rpm_min": 1100.0, "weight": 64.0
		}
	],
	"cooling": [
		{
			"id": "cool_stock", "name": "Сток радіатор", "price": 0, "model": "",
			"desc": "Базове охолодження (гріється на 1–2 км під бустом)",
			"cool_mult": 1.0, "heat_resist": 1.0, "weight": 0.0
		},
		{
			"id": "cool_alu", "name": "Алюмінієвий радіатор + FMIC", "price": 2600, "model": "",
			"desc": "-22% нагріву на довгій дистанції | +35% охолодження",
			"cool_mult": 1.35, "heat_resist": 0.78, "weight": 8.0
		},
		{
			"id": "cool_race", "name": "Інтеркулер 4\" + Маслокулер", "price": 8200, "model": "",
			"desc": "-44% нагріву на 1000–2000 м | +75% охолодження",
			"cool_mult": 1.75, "heat_resist": 0.56, "weight": 14.0
		},
		{
			"id": "cool_ice", "name": "Водяний інтеркулер Ice-Box Pro", "price": 21000, "model": "",
			"desc": "-65% нагріву на 2 км | Макс. стабільність бусту",
			"cool_mult": 2.30, "heat_resist": 0.35, "weight": 22.0
		}
	],
	"fuel": [
		{
			"id": "fuel_98", "name": "Бензин А-98 (Сток)", "price": 0, "model": "",
			"desc": "Стандартне пальне без бонусів",
			"hp_mult": 1.00, "cool_bonus": 0.0, "boost_limit_add": 0.0, "weight": 0.0
		},
		{
			"id": "fuel_e85", "name": "Спирт E85 (Біоетанол)", "price": 2200, "model": "",
			"desc": "+9% к.с. | +0.35 Bar ліміт | Охолоджує камеру (+22%)",
			"hp_mult": 1.09, "cool_bonus": 0.22, "boost_limit_add": 0.35, "weight": 0.0
		},
		{
			"id": "fuel_wmi", "name": "Водометанол (Вприск WMI)", "price": 6800, "model": "",
			"desc": "+15% к.с. | +0.65 Bar ліміт | Сильне охолодження (+42%)",
			"hp_mult": 1.15, "cool_bonus": 0.42, "boost_limit_add": 0.65, "weight": 10.0
		},
		{
			"id": "fuel_nitro", "name": "Нітрометан Pro Racing", "price": 24000, "model": "",
			"desc": "+28% к.с. | +0.90 Bar ліміт | Топове пальне (+35% охол.)",
			"hp_mult": 1.28, "cool_bonus": 0.35, "boost_limit_add": 0.90, "weight": 6.0
		}
	],
	"nos": [
		{"id": "nos_none", "name": "Немає NOS", "price": 0, "model": "", "desc": "Без закису азоту", "nos_hp": 0.0, "nos_time": 0.0, "weight": 0.0},
		{"id": "nos_100", "name": "Сухий NOS (Dry Shot +115 к.с.)", "price": 1800, "model": "res://models/parts/nos_nitrous_kit.glb", "desc": "М'який удар +115 к.с. на 3.2 сек", "nos_hp": 115.0, "nos_time": 3.2, "weight": 12.0},
		{"id": "nos_wet", "name": "Мокрий NOS (Wet Direct +240 к.с.)", "price": 6400, "model": "res://models/parts/nos_nitrous_kit.glb", "desc": "Потужний вприск +240 к.с. на 3.8 сек", "nos_hp": 240.0, "nos_time": 3.8, "weight": 16.0},
		{"id": "nos_350", "name": "Подвійний балон Pro (+420 к.с.)", "price": 16000, "model": "res://models/parts/nos_nitrous_kit.glb", "desc": "Максимальний тиск +420 к.с. на 5.5 сек", "nos_hp": 420.0, "nos_time": 5.5, "weight": 24.0}
	],
	"ecu": [
		{
			"id": "ecu_stock", "name": "Сток ЕБУ (Завод)", "price": 0, "model": "",
			"desc": "Заводська прошивка без систем старту",
			"hp_mult": 1.00, "two_step": false, "transbrake": false, "weight": 0.0
		},
		{
			"id": "ecu_s1", "name": "Чіп-тюнінг Stage 1", "price": 2400, "model": "",
			"desc": "+6% к.с. | Оптимізація карт запалювання",
			"hp_mult": 1.06, "two_step": false, "transbrake": false, "weight": 0.0
		},
		{
			"id": "ecu_s2", "name": "Чіп Stage 2 + 2-Step / Anti-Lag", "price": 7800, "model": "",
			"desc": "+12% к.с. | 2-Step на старті: роздув турбіни + відстріли!",
			"hp_mult": 1.12, "two_step": true, "transbrake": false, "weight": 0.0
		},
		{
			"id": "ecu_s3", "name": "Чіп Stage 3 + 2-Step + Трансбрейк", "price": 18500, "model": "",
			"desc": "+18% к.с. | Трансбрейк фіксує авто на лінії і миттєво вистрілює!",
			"hp_mult": 1.18, "two_step": true, "transbrake": true, "weight": 2.0
		}
	],
	"drivetrain": [
		{
			"id": "dt_stock", "name": "Рідний привід авто (Сток)", "price": 0, "model": "",
			"desc": "Заводська схема приводу авто",
			"mode": "stock", "grip_add": 0.0, "weight": 0.0
		},
		{
			"id": "dt_fwd", "name": "Свап приводу: Передній (FWD)", "price": 3200, "model": "",
			"desc": "Легший на -20 кг | Передній привід",
			"mode": "FWD", "grip_add": 0.0, "weight": -20.0
		},
		{
			"id": "dt_rwd", "name": "Свап приводу: Задній (RWD)", "price": 4500, "model": "",
			"desc": "+10 кг | Класичний драг-привід з віллі",
			"mode": "RWD", "grip_add": 0.05, "weight": 10.0
		},
		{
			"id": "dt_awd", "name": "Свап приводу: Повний (AWD)", "price": 14500, "model": "",
			"desc": "+80 кг | Прибирає букс на старті (+0.22 зачепу)",
			"mode": "AWD", "grip_add": 0.22, "weight": 80.0
		}
	],
	"gearbox": [
		{
			"id": "gb_stock", "name": "5-ст. Механічна КПП (Сток)", "price": 0,
			"model": "res://models/parts/gearbox_6spd_seq.glb",
			"desc": "5 передач | Перемикання 0.20 с | ККД 88%",
			"gears": 5, "ratios": [3.25, 2.08, 1.44, 1.06, 0.84], "shift_delay": 0.20, "eff": 0.88, "no_lift_shift": false, "weight": 0.0
		},
		{
			"id": "gb_seq", "name": "Кулачкова КПП (Dogbox 6-ст.)", "price": 8500,
			"model": "res://models/parts/gearbox_6spd_seq.glb",
			"desc": "Миттєві перемикання 0.04 с без втрати бусту | ККД 93%",
			"gears": 6, "ratios": [3.40, 2.36, 1.75, 1.35, 1.08, 0.89], "shift_delay": 0.04, "eff": 0.93, "no_lift_shift": true, "weight": -18.0
		},
		{
			"id": "gb_glide", "name": "Драг-автомат Powerglide Pro", "price": 24000,
			"model": "res://models/parts/gearbox_powerglide.glb",
			"desc": "Довгі передачі під 1000+ к.с. | 0.02 с без втрати бусту | ККД 95%",
			"gears": 3, "ratios": [2.18, 1.42, 1.00], "shift_delay": 0.02, "eff": 0.95, "no_lift_shift": true, "weight": -26.0
		}
	],
	"diff": [
		{
			"id": "dif_stock", "name": "Диференціал (Сток)", "price": 0, "model": "",
			"desc": "Вільний диференціал без блокування",
			"grip_add": 0.0, "weight": 0.0
		},
		{
			"id": "dif_lsd", "name": "Блокування LSD 1.5-Way", "price": 3400, "model": "",
			"desc": "+0.18 зачепу | Рівномірна тяга на обидва колеса",
			"grip_add": 0.18, "weight": 4.0
		},
		{
			"id": "dif_weld", "name": "Заварка (100% Spool Lock)", "price": 7200, "model": "",
			"desc": "+0.34 зачепу | Жорстке блокування під пряму",
			"grip_add": 0.34, "weight": 6.0
		}
	],
	"tires": [
		{"id": "tir_street", "name": "Дорожня гума (Сток)", "price": 0, "desc": "Базовий зачіп (буксує >300 к.с.)", "use_drag_wheels": false, "grip_add": 0.0, "weight": 0.0},
		{"id": "tir_slick", "name": "Напівсліки Semi-Slick R888", "price": 3600, "desc": "+0.58 зачепу | М'яка боковина", "use_drag_wheels": true, "grip_add": 0.58, "weight": -12.0},
		{"id": "tir_pro", "name": "Драг-сліки Hoosier Pro 33x16", "price": 14000, "desc": "+1.12 зачепу | Максимальний старт з віллі", "use_drag_wheels": true, "grip_add": 1.12, "weight": -18.0}
	],
	"chassis": [
		{"id": "ch_stock", "name": "Сток кузов", "price": 0, "desc": "Заводська вага", "weight": 0.0, "wheelie_bar": false, "parachute": false},
		{"id": "ch_light", "name": "Зняття салону (-120 кг)", "price": 2200, "desc": "Полегшення інтер'єру та шумоізоляції", "weight": -120.0, "wheelie_bar": false, "parachute": false},
		{"id": "ch_wbar", "name": "Каркас + Віллі-бар (-180 кг)", "price": 6800, "desc": "Трубчастий каркас і віллі-бар для старту", "weight": -180.0, "wheelie_bar": true, "parachute": false},
		{"id": "ch_promod", "name": "Карбонові панелі + Парашут (-250 кг)", "price": 22000, "desc": "Максимальне полегшення -250 кг + віллі-бар + парашут", "weight": -250.0, "wheelie_bar": true, "parachute": true}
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
	{"name": "Чорний", "color": Color(0.06, 0.06, 0.07)},
	{"name": "Бірюза", "color": Color(0.05, 0.72, 0.74)},
	{"name": "Золото", "color": Color(0.88, 0.68, 0.16)}
]

const PAINT_FINISHES: Array = [
	{"id": "metallic", "name": "Металік"},
	{"id": "gloss", "name": "Глянець"},
	{"id": "matte", "name": "Мат"},
	{"id": "pearl", "name": "Перламутр"},
	{"id": "chrome", "name": "Хром"},
	{"id": "carbon", "name": "Карбон"}
]

const HEADLIGHT_PRESETS: Array = [
	{"name": "Ксенон", "color": Color(0.86, 0.95, 1.0)},
	{"name": "Теплий", "color": Color(1.0, 0.88, 0.62)},
	{"name": "Жовтий GT", "color": Color(1.0, 0.78, 0.08)},
	{"name": "Лід-Синій", "color": Color(0.28, 0.68, 1.0)},
	{"name": "Фіолет.", "color": Color(0.74, 0.30, 1.0)},
	{"name": "Червоний", "color": Color(1.0, 0.18, 0.14)}
]

const CALIPER_PRESETS: Array = [
	{"name": "Червоний", "color": Color(0.86, 0.10, 0.08)},
	{"name": "Золото", "color": Color(0.90, 0.70, 0.12)},
	{"name": "Синій", "color": Color(0.10, 0.42, 0.92)},
	{"name": "Кислотний", "color": Color(0.42, 0.92, 0.10)},
	{"name": "Помаранч.", "color": Color(1.0, 0.42, 0.04)},
	{"name": "Чорний", "color": Color(0.10, 0.11, 0.13)}
]

const NEON_PRESETS: Array = [
	{"name": "Вимк", "color": Color(0.0, 0.0, 0.0, 0.0)},
	{"name": "Ціан", "color": Color(0.05, 0.92, 1.0)},
	{"name": "Помаранч.", "color": Color(1.0, 0.42, 0.04)},
	{"name": "Фіолет.", "color": Color(0.72, 0.16, 1.0)},
	{"name": "Зелений", "color": Color(0.14, 0.96, 0.22)},
	{"name": "Червоний", "color": Color(1.0, 0.10, 0.12)}
]

const RIM_STYLES: Array = [
	{"id": 0, "name": "Завод (Сток)"},
	{"id": 1, "name": "Класика Хром"},
	{"id": 2, "name": "Спорт 5 спиць"},
	{"id": 3, "name": "JDM 6 спиць"},
	{"id": 4, "name": "Драг Weld Star"}
]

const SPOILER_STYLES: Array = [
	{"id": 0, "name": "Сток", "downforce": 0.14, "cd_add": 0.000},
	{"id": 1, "name": "Немає", "downforce": 0.00, "cd_add": -0.014},
	{"id": 2, "name": "Дактейл", "downforce": 0.26, "cd_add": 0.015},
	{"id": 3, "name": "GT-крило", "downforce": 0.52, "cd_add": 0.032},
	{"id": 4, "name": "Драг-крило", "downforce": 0.68, "cd_add": 0.024}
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
	{"id": "top_fuel_unlim", "name": "Клас Top Fuel (від 1800 к.с.)", "min_hp": 1800, "max_hp": 99999, "entry_fee": 20000, "rounds": 4, "prize": 90000, "bot_hp_mult": 1.04},
	{"id": "circuit_cup", "name": "Кубок Перегонів (4 етапи)", "min_hp": 0, "max_hp": 99999, "entry_fee": 600, "rounds": 4, "prize": 5500, "bot_hp_mult": 0.98, "mode": "circuit", "tracks": ["port_docks", "touge_pass", "night_autobahn", "sunset_canyon"]},
	{"id": "circuit_pro", "name": "Чемпіонат Тоге & Каньйон (4 етапи)", "min_hp": 350, "max_hp": 99999, "entry_fee": 2500, "rounds": 4, "prize": 18500, "bot_hp_mult": 1.04, "mode": "circuit", "tracks": ["touge_pass", "port_docks", "sunset_canyon", "night_autobahn"]}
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
	if list.is_empty():
		return {}
	return list[0] as Dictionary
