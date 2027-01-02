extends Node3D

const GameData = preload("res://scripts/game_data.gd")
const BeamNG = preload("res://scripts/beamng_hud.gd")
const UIHelpers = preload("res://scripts/ui_helpers.gd")
const BLUR_SHADER: Shader = preload("res://shaders/menu_blur.gdshader")
const CarAssemblerScript = preload("res://scripts/car_assembler_3d.gd")

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var sun_light: DirectionalLight3D = $DirectionalLight3D
@onready var cam: Camera3D = $Camera3D
@onready var bg_root: Node3D = $BgRoot
@onready var ui_layer: CanvasLayer = $UI

var bg_car: CarAssembler3D = null
var active_bg_map: String = "drag_strip"
var cam_angle: float = 0.35

var blur_mat: ShaderMaterial = null
var subtitle_lbl: Label = null
var toast_panel: PanelContainer = null
var toast_lbl: Label = null
var toast_timer: float = 0.0

var modal_backdrop: ColorRect = null
var modal_panel: PanelContainer = null
var modal_title_lbl: Label = null
var modal_content: VBoxContainer = null
var active_modal: String = ""
var reset_confirm_armed: bool = false

func _ready() -> void:
	randomize()
	var maps_count: int = GameData.RACE_MAPS.size()
	if maps_count > 0:
		var pick: Dictionary = GameData.RACE_MAPS[randi() % maps_count] as Dictionary
		active_bg_map = str(pick["id"])
	else:
		active_bg_map = GameManager.selected_map_id

	_build_ui()
	_rebuild_background(active_bg_map)
	_update_subtitle()
	SoundManager.stop_vehicle_audio()

func _process(delta: float) -> void:
	cam_angle += delta * 0.14
	var rad: float = 7.4
	var cx: float = sin(cam_angle) * rad
	var cz: float = cos(cam_angle) * rad + 2.0
	var cy: float = 2.05 + sin(cam_angle * 0.7) * 0.35
	cam.position = Vector3(cx, cy, cz)
	cam.look_at(Vector3(0.0, 0.85, 1.5), Vector3.UP)

	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0 and toast_panel != null:
			toast_panel.visible = false

# ==============================================================================
# ЖИВИЙ 3D-ФОН (4 карти + авто + MultiMesh для 60 FPS на телефоні)
# ==============================================================================
func _add_box(pos: Vector3, sz: Vector3, mat: Material) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	bg_root.add_child(mi)

func _add_mm_boxes(sz: Vector3, mat: Material, transforms: Array[Transform3D]) -> void:
	if transforms.is_empty():
		return
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	bm.material = mat
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = bm
	mm.instance_count = transforms.size()
	for i: int in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.multimesh = mm
	bg_root.add_child(mmi)

func _apply_graphics_quality() -> void:
	var q: String = GameManager.graphics_quality
	var env: Environment = world_env.environment
	if q == "low":
		sun_light.shadow_enabled = false
		if env != null:
			env.glow_enabled = false
		if blur_mat != null:
			blur_mat.set_shader_parameter("blur_radius", 1.1)
	elif q == "high":
		sun_light.shadow_enabled = true
		if env != null:
			env.glow_enabled = true
			env.glow_intensity = 0.55
			env.glow_bloom = 0.12
		if blur_mat != null:
			blur_mat.set_shader_parameter("blur_radius", 3.2)
	else:
		sun_light.shadow_enabled = true
		if env != null:
			env.glow_enabled = false
		if blur_mat != null:
			blur_mat.set_shader_parameter("blur_radius", 2.3)

func _rebuild_background(map_id: String) -> void:
	active_bg_map = map_id
	for c: Node in bg_root.get_children():
		bg_root.remove_child(c)
		c.queue_free()
	bg_car = null

	var sky_mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true

	var road_mat: StandardMaterial3D = StandardMaterial3D.new()
	var ground_mat: StandardMaterial3D = StandardMaterial3D.new()
	var white_mat: StandardMaterial3D = StandardMaterial3D.new()
	white_mat.albedo_color = Color(0.92, 0.92, 0.94)
	var yellow_mat: StandardMaterial3D = StandardMaterial3D.new()
	yellow_mat.albedo_color = Color(0.94, 0.76, 0.14)

	var road_w: float = 16.0
	var strip_len: float = 260.0

	if map_id == "night_highway":
		sky_mat.sky_top_color = Color(0.015, 0.025, 0.065)
		sky_mat.sky_horizon_color = Color(0.05, 0.08, 0.16)
		sky_mat.ground_bottom_color = Color(0.015, 0.02, 0.03)
		sky_mat.ground_horizon_color = Color(0.04, 0.055, 0.11)
		env.ambient_light_energy = 0.48
		env.fog_light_color = Color(0.05, 0.07, 0.15)
		env.fog_density = 0.0028
		sun_light.light_color = Color(0.60, 0.76, 1.0)
		sun_light.light_energy = 0.40
		sun_light.rotation_degrees = Vector3(-40.0, 28.0, 0.0)
		road_mat.albedo_color = Color(0.08, 0.085, 0.11)
		road_mat.roughness = 0.30
		road_mat.metallic = 0.12
		ground_mat.albedo_color = Color(0.03, 0.035, 0.055)
		ground_mat.roughness = 0.92
	elif map_id == "airfield":
		sky_mat.sky_top_color = Color(0.24, 0.28, 0.48)
		sky_mat.sky_horizon_color = Color(0.95, 0.52, 0.24)
		sky_mat.ground_bottom_color = Color(0.18, 0.14, 0.10)
		sky_mat.ground_horizon_color = Color(0.65, 0.38, 0.20)
		env.ambient_light_energy = 0.78
		env.fog_light_color = Color(0.88, 0.52, 0.28)
		env.fog_density = 0.0018
		sun_light.light_color = Color(1.0, 0.68, 0.36)
		sun_light.light_energy = 1.20
		sun_light.rotation_degrees = Vector3(-16.0, -32.0, 0.0)
		road_w = 22.0
		road_mat.albedo_color = Color(0.45, 0.44, 0.42)
		road_mat.roughness = 0.88
		ground_mat.albedo_color = Color(0.28, 0.26, 0.16)
		ground_mat.roughness = 0.96
	elif map_id == "desert_road":
		sky_mat.sky_top_color = Color(0.22, 0.54, 0.86)
		sky_mat.sky_horizon_color = Color(0.92, 0.80, 0.58)
		sky_mat.ground_bottom_color = Color(0.52, 0.38, 0.22)
		sky_mat.ground_horizon_color = Color(0.82, 0.68, 0.46)
		env.ambient_light_energy = 0.92
		env.fog_light_color = Color(0.88, 0.75, 0.54)
		env.fog_density = 0.0014
		sun_light.light_color = Color(1.0, 0.94, 0.80)
		sun_light.light_energy = 1.48
		sun_light.rotation_degrees = Vector3(-52.0, 22.0, 0.0)
		road_mat.albedo_color = Color(0.24, 0.22, 0.20)
		road_mat.roughness = 0.88
		ground_mat.albedo_color = Color(0.76, 0.60, 0.38)
		ground_mat.roughness = 0.96
	else:
		sky_mat.sky_top_color = Color(0.20, 0.48, 0.84)
		sky_mat.sky_horizon_color = Color(0.66, 0.80, 0.94)
		sky_mat.ground_bottom_color = Color(0.14, 0.17, 0.12)
		sky_mat.ground_horizon_color = Color(0.46, 0.56, 0.64)
		env.ambient_light_energy = 0.84
		env.fog_light_color = Color(0.66, 0.78, 0.90)
		env.fog_density = 0.0012
		sun_light.light_color = Color(1.0, 0.97, 0.90)
		sun_light.light_energy = 1.25
		sun_light.rotation_degrees = Vector3(-48.0, 35.0, 0.0)
		road_mat.albedo_color = Color(0.14, 0.145, 0.16)
		road_mat.roughness = 0.78
		ground_mat.albedo_color = Color(0.16, 0.22, 0.13)
		ground_mat.roughness = 0.96

	var sky: Sky = Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	world_env.environment = env
	_apply_graphics_quality()

	# Дорога та земля
	_add_box(Vector3(0.0, -0.05, 40.0), Vector3(road_w, 0.1, strip_len), road_mat)
	_add_box(Vector3(-68.0, -0.10, 40.0), Vector3(120.0, 0.1, strip_len), ground_mat)
	_add_box(Vector3(68.0, -0.10, 40.0), Vector3(120.0, 0.1, strip_len), ground_mat)
	_add_box(Vector3(0.0, 0.01, 40.0), Vector3(0.22, 0.02, strip_len - 10.0), yellow_mat if map_id != "airfield" else white_mat)
	_add_box(Vector3(-road_w * 0.43, 0.01, 40.0), Vector3(0.20, 0.02, strip_len - 10.0), white_mat)
	_add_box(Vector3(road_w * 0.43, 0.01, 40.0), Vector3(0.20, 0.02, strip_len - 10.0), white_mat)

	# Легкі декорації через MultiMesh
	if map_id == "night_highway":
		var pole_mat: StandardMaterial3D = StandardMaterial3D.new()
		pole_mat.albedo_color = Color(0.16, 0.18, 0.24)
		var lamp_mat: StandardMaterial3D = StandardMaterial3D.new()
		lamp_mat.albedo_color = Color(1.0, 0.72, 0.30)
		lamp_mat.emission_enabled = true
		lamp_mat.emission = Color(1.0, 0.65, 0.22)
		lamp_mat.emission_energy_multiplier = 4.0
		var bldg_mat: StandardMaterial3D = StandardMaterial3D.new()
		bldg_mat.albedo_color = Color(0.05, 0.06, 0.10)
		var p_xf: Array[Transform3D] = []
		var l_xf: Array[Transform3D] = []
		var b_xf: Array[Transform3D] = []
		for i: int in range(-2, 7):
			var z: float = float(i) * 32.0
			for sx: float in [-9.2, 9.2]:
				p_xf.append(Transform3D(Basis.IDENTITY, Vector3(sx, 4.5, z)))
				l_xf.append(Transform3D(Basis.IDENTITY, Vector3(sx * 0.8, 8.9, z)))
			var h: float = 1.0 + float((i + 4) % 4) * 0.5
			var bs: Basis = Basis.IDENTITY.scaled(Vector3(1.0, h, 1.0))
			b_xf.append(Transform3D(bs, Vector3(-34.0, 7.0 * h, z)))
			b_xf.append(Transform3D(bs, Vector3(36.0, 7.0 * h, z + 12.0)))
		_add_mm_boxes(Vector3(0.24, 9.0, 0.24), pole_mat, p_xf)
		_add_mm_boxes(Vector3(3.2, 0.22, 0.55), lamp_mat, l_xf)
		_add_mm_boxes(Vector3(12.0, 14.0, 16.0), bldg_mat, b_xf)
	elif map_id == "airfield":
		var h_mat: StandardMaterial3D = StandardMaterial3D.new()
		h_mat.albedo_color = Color(0.36, 0.38, 0.40)
		var r_mat: StandardMaterial3D = StandardMaterial3D.new()
		r_mat.albedo_color = Color(0.45, 0.24, 0.18)
		_add_box(Vector3(-24.0, 4.8, 22.0), Vector3(16.0, 9.6, 24.0), h_mat)
		_add_box(Vector3(-24.0, 10.2, 22.0), Vector3(17.0, 1.6, 25.0), r_mat)
		_add_box(Vector3(22.0, 7.5, 36.0), Vector3(4.8, 15.0, 4.8), h_mat)
	elif map_id == "desert_road":
		var rock_mat: StandardMaterial3D = StandardMaterial3D.new()
		rock_mat.albedo_color = Color(0.56, 0.32, 0.19)
		var r_xf: Array[Transform3D] = []
		for i: int in range(-2, 6):
			var z: float = float(i) * 40.0
			var hs: float = 0.8 + float((i + 3) % 3) * 0.55
			var bs: Basis = Basis.IDENTITY.scaled(Vector3(1.0, hs, 1.0))
			r_xf.append(Transform3D(bs, Vector3(-32.0, 5.5 * hs, z)))
			r_xf.append(Transform3D(bs, Vector3(36.0, 5.5 * hs, z + 18.0)))
		_add_mm_boxes(Vector3(16.0, 11.0, 22.0), rock_mat, r_xf)
	else:
		var wall_mat: StandardMaterial3D = StandardMaterial3D.new()
		wall_mat.albedo_color = Color(0.56, 0.58, 0.62)
		_add_box(Vector3(-8.4, 0.55, 40.0), Vector3(0.7, 1.1, strip_len), wall_mat)
		_add_box(Vector3(8.4, 0.55, 40.0), Vector3(0.7, 1.1, strip_len), wall_mat)
		var stand_mat: StandardMaterial3D = StandardMaterial3D.new()
		stand_mat.albedo_color = Color(0.30, 0.33, 0.38)
		var s_xf: Array[Transform3D] = []
		for i: int in range(-1, 4):
			var z: float = float(i) * 48.0
			s_xf.append(Transform3D(Basis.IDENTITY, Vector3(-16.5, 2.2, z)))
			s_xf.append(Transform3D(Basis.IDENTITY, Vector3(16.5, 2.2, z)))
		_add_mm_boxes(Vector3(7.0, 4.4, 30.0), stand_mat, s_xf)

	_spawn_bg_car()

func _spawn_bg_car() -> void:
	if bg_car != null and is_instance_valid(bg_car):
		bg_root.remove_child(bg_car)
		bg_car.queue_free()
	bg_car = CarAssemblerScript.new() as CarAssembler3D
	if bg_car == null:
		return
	bg_car.position = Vector3(0.0, 0.0, 1.5)
	bg_root.add_child(bg_car)
	var cd: Dictionary = GameData.get_car_by_id(GameManager.freeroam_car_id)
	var preview_specs: Dictionary = {
		"car_id": str(cd["id"]),
		"car_model": str(cd["model"]),
		"paint_idx": 0,
		"paint_color": cd["default_paint"],
		"eng_scale": 0.85,
		"engine_model": "",
		"turbo_model": "",
		"turbo_mount": "Mount_Turbo",
		"nos_model": "",
		"gearbox_model": "",
		"drag_wheels": GameManager.freeroam_max_tune,
		"wheelie_bar": GameManager.freeroam_max_tune,
		"parachute": GameManager.freeroam_max_tune
	}
	bg_car.build_car(preview_specs)

# ==============================================================================
# UI ГОЛОВНОГО МЕНЮ (BeamNG.drive: темний графіт, рамка 1px, оранжевий акцент)
# ==============================================================================
func _build_ui() -> void:
	# Повноекранний blur + віньєтка поверх 3D-сцени
	var blur_rect: ColorRect = ColorRect.new()
	blur_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	blur_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blur_mat = ShaderMaterial.new()
	blur_mat.shader = BLUR_SHADER
	blur_rect.material = blur_mat
	ui_layer.add_child(blur_rect)

	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(root)

	# Заголовок зверху по центру
	var header_box: VBoxContainer = VBoxContainer.new()
	header_box.anchor_left = 0.5
	header_box.anchor_right = 0.5
	header_box.anchor_top = 0.0
	header_box.anchor_bottom = 0.0
	header_box.offset_left = -320.0
	header_box.offset_right = 320.0
	header_box.offset_top = 34.0
	header_box.offset_bottom = 128.0
	header_box.alignment = BoxContainer.ALIGNMENT_CENTER
	header_box.add_theme_constant_override("separation", 6)
	root.add_child(header_box)

	var title_lbl: Label = Label.new()
	title_lbl.text = "БИТВА ДРАГСТЕРІВ 3D"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 34)
	title_lbl.add_theme_color_override("font_color", Color.WHITE)
	header_box.add_child(title_lbl)

	var accent_line: ColorRect = ColorRect.new()
	accent_line.custom_minimum_size = Vector2(220.0, 3.0)
	accent_line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	accent_line.color = BeamNG.ORANGE
	header_box.add_child(accent_line)

	subtitle_lbl = Label.new()
	subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_lbl.add_theme_font_size_override("font_size", 14)
	subtitle_lbl.add_theme_color_override("font_color", BeamNG.TEXT_MUTED)
	header_box.add_child(subtitle_lbl)

	# Вертикальний блок кнопок по центру екрана
	var center_panel: PanelContainer = PanelContainer.new()
	center_panel.anchor_left = 0.5
	center_panel.anchor_right = 0.5
	center_panel.anchor_top = 0.5
	center_panel.anchor_bottom = 0.5
	center_panel.offset_left = -170.0
	center_panel.offset_right = 170.0
	center_panel.offset_top = -170.0
	center_panel.offset_bottom = 200.0
	BeamNG.style_panel(center_panel, BeamNG.BG_PANEL, BeamNG.BORDER_SUBTLE, 5)
	root.add_child(center_panel)

	var menu_vbox: VBoxContainer = VBoxContainer.new()
	menu_vbox.add_theme_constant_override("separation", 9)
	center_panel.add_child(menu_vbox)

	var btn_career: Button = _make_menu_btn("КАР'ЄРА", true)
	btn_career.pressed.connect(_on_career_pressed)
	menu_vbox.add_child(btn_career)

	var btn_circuit: Button = _make_menu_btn("ПЕРЕГОНИ", false)
	btn_circuit.pressed.connect(_on_circuit_pressed)
	menu_vbox.add_child(btn_circuit)

	var btn_freeroam: Button = _make_menu_btn("ВІЛЬНА ГРА", false)
	btn_freeroam.pressed.connect(_on_freeroam_pressed)
	menu_vbox.add_child(btn_freeroam)

	var btn_maps: Button = _make_menu_btn("КАРТИ", false)
	btn_maps.pressed.connect(_open_modal.bind("maps"))
	menu_vbox.add_child(btn_maps)

	var btn_cars: Button = _make_menu_btn("АВТОМОБІЛІ", false)
	btn_cars.pressed.connect(_open_modal.bind("cars"))
	menu_vbox.add_child(btn_cars)

	var btn_settings: Button = _make_menu_btn("НАЛАШТУВАННЯ", false)
	btn_settings.pressed.connect(_open_modal.bind("settings"))
	menu_vbox.add_child(btn_settings)

	# Toast-повідомлення знизу по центру
	toast_panel = PanelContainer.new()
	toast_panel.anchor_left = 0.5
	toast_panel.anchor_right = 0.5
	toast_panel.anchor_top = 1.0
	toast_panel.anchor_bottom = 1.0
	toast_panel.offset_left = -220.0
	toast_panel.offset_right = 220.0
	toast_panel.offset_top = -66.0
	toast_panel.offset_bottom = -22.0
	toast_panel.visible = false
	BeamNG.style_panel(toast_panel, Color(0.10, 0.08, 0.06, 0.94), BeamNG.ORANGE, 5)
	toast_lbl = Label.new()
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_lbl.add_theme_font_size_override("font_size", 14)
	toast_lbl.add_theme_color_override("font_color", Color.WHITE)
	toast_panel.add_child(toast_lbl)
	root.add_child(toast_panel)

	# Модальне вікно (для Карт, Автомобілів, Налаштувань)
	modal_backdrop = ColorRect.new()
	modal_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_backdrop.color = Color(0.02, 0.025, 0.035, 0.68)
	modal_backdrop.visible = false
	root.add_child(modal_backdrop)

	modal_panel = PanelContainer.new()
	modal_panel.anchor_left = 0.5
	modal_panel.anchor_right = 0.5
	modal_panel.anchor_top = 0.5
	modal_panel.anchor_bottom = 0.5
	modal_panel.offset_left = -270.0
	modal_panel.offset_right = 270.0
	modal_panel.offset_top = -230.0
	modal_panel.offset_bottom = 230.0
	BeamNG.style_panel(modal_panel, Color(0.07, 0.08, 0.10, 0.95), BeamNG.BORDER_BRIGHT, 5)
	modal_backdrop.add_child(modal_panel)

	var mv: VBoxContainer = VBoxContainer.new()
	mv.add_theme_constant_override("separation", 10)
	modal_panel.add_child(mv)

	var mhdr: HBoxContainer = HBoxContainer.new()
	modal_title_lbl = Label.new()
	modal_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modal_title_lbl.add_theme_font_size_override("font_size", 20)
	modal_title_lbl.add_theme_color_override("font_color", BeamNG.ORANGE)
	mhdr.add_child(modal_title_lbl)

	var close_btn: Button = Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(36.0, 32.0)
	BeamNG.style_btn(close_btn, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 4)
	close_btn.pressed.connect(_close_modal)
	mhdr.add_child(close_btn)
	mv.add_child(mhdr)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mv.add_child(scroll)

	modal_content = VBoxContainer.new()
	modal_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modal_content.add_theme_constant_override("separation", 8)
	scroll.add_child(modal_content)
	UIHelpers.setup_mobile_scroll(scroll)

func _make_menu_btn(text: String, is_primary: bool) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0.0, 50.0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 17)
	if is_primary:
		BeamNG.style_btn_cta(b, BeamNG.ORANGE, 5)
	else:
		BeamNG.style_btn(b, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 5)
	return b

func _show_toast(msg: String) -> void:
	if toast_lbl != null and toast_panel != null:
		toast_lbl.text = msg
		toast_panel.visible = true
		toast_timer = 2.6

func _update_subtitle() -> void:
	if subtitle_lbl == null:
		return
	var md: Dictionary = GameData.get_map_by_id(GameManager.selected_map_id)
	var cd: Dictionary = GameData.get_car_by_id(GameManager.freeroam_car_id)
	var cfg_s: String = "Макс. тюнінг" if GameManager.freeroam_max_tune else "Сток"
	subtitle_lbl.text = "Траса: %s  •  Вільна гра: %s (%s)" % [str(md["name"]), str(cd["name"]), cfg_s]

func _on_career_pressed() -> void:
	get_tree().change_scene_to_file.call_deferred("res://scenes/garage_3d.tscn")

func _on_circuit_pressed() -> void:
	var path: String = "res://scenes/circuit_race_3d.tscn"
	if ResourceLoader.exists(path):
		GameManager.circuit_return_scene = "res://scenes/main_menu.tscn"
		get_tree().change_scene_to_file.call_deferred(path)
	else:
		_show_toast("Режим завантажується...")

func _on_freeroam_pressed() -> void:
	var path: String = "res://scenes/freeroam_3d.tscn"
	if ResourceLoader.exists(path):
		get_tree().change_scene_to_file.call_deferred(path)
	else:
		_show_toast("Режим завантажується...")

func _open_modal(kind: String) -> void:
	active_modal = kind
	reset_confirm_armed = false
	modal_backdrop.visible = true
	_rebuild_modal_content()

func _close_modal() -> void:
	active_modal = ""
	reset_confirm_armed = false
	modal_backdrop.visible = false

func _rebuild_modal_content() -> void:
	for c: Node in modal_content.get_children():
		modal_content.remove_child(c)
		c.queue_free()

	if active_modal == "maps":
		modal_title_lbl.text = "ВИБІР КАРТИ"
		for m_var: Variant in GameData.RACE_MAPS:
			if m_var is Dictionary:
				var md: Dictionary = m_var as Dictionary
				var mid: String = str(md["id"])
				var is_sel: bool = (GameManager.selected_map_id == mid)
				var b: Button = Button.new()
				b.custom_minimum_size = Vector2(0.0, 56.0)
				b.alignment = HORIZONTAL_ALIGNMENT_LEFT
				b.add_theme_font_size_override("font_size", 15)
				b.text = ("%s  [ОБРАНО]" % str(md["name"])) if is_sel else str(md["name"])
				if is_sel:
					BeamNG.style_btn_active(b, BeamNG.ORANGE, 5)
				else:
					BeamNG.style_btn(b, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 5)
				b.pressed.connect(_on_pick_map.bind(mid))
				modal_content.add_child(b)

	elif active_modal == "cars":
		modal_title_lbl.text = "АВТОМОБІЛІ (ВІЛЬНА ГРА)"
		var cfg_row: HBoxContainer = HBoxContainer.new()
		cfg_row.add_theme_constant_override("separation", 8)
		var b_stock: Button = Button.new()
		b_stock.text = "Сток"
		b_stock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_stock.custom_minimum_size = Vector2(0.0, 38.0)
		var b_max: Button = Button.new()
		b_max.text = "Макс. тюнінг"
		b_max.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_max.custom_minimum_size = Vector2(0.0, 38.0)
		if GameManager.freeroam_max_tune:
			BeamNG.style_btn(b_stock, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 5)
			BeamNG.style_btn_active(b_max, BeamNG.ORANGE, 5)
		else:
			BeamNG.style_btn_active(b_stock, BeamNG.ORANGE, 5)
			BeamNG.style_btn(b_max, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 5)
		b_stock.pressed.connect(_on_pick_car_tune.bind(false))
		b_max.pressed.connect(_on_pick_car_tune.bind(true))
		cfg_row.add_child(b_stock)
		cfg_row.add_child(b_max)
		modal_content.add_child(cfg_row)

		for c_var: Variant in GameData.CARS:
			if c_var is Dictionary:
				var cd: Dictionary = c_var as Dictionary
				var cid: String = str(cd["id"])
				var is_sel: bool = (GameManager.freeroam_car_id == cid)
				var cb: Button = Button.new()
				cb.custom_minimum_size = Vector2(0.0, 52.0)
				cb.alignment = HORIZONTAL_ALIGNMENT_LEFT
				cb.add_theme_font_size_override("font_size", 14)
				var tag: String = " [ОБРАНО]" if is_sel else ""
				cb.text = "%s%s\nКлас %d  •  %s  •  %.0f к.с.  •  %.0f кг" % [
					str(cd["name"]), tag, int(cd["tier"]), str(cd.get("drivetrain", "RWD")), float(cd.get("base_hp", 120.0)), float(cd.get("base_weight", 1100.0))
				]
				if is_sel:
					BeamNG.style_btn_active(cb, BeamNG.ORANGE, 5)
				else:
					BeamNG.style_btn(cb, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 5)
				cb.pressed.connect(_on_pick_freeroam_car.bind(cid))
				modal_content.add_child(cb)

	elif active_modal == "settings":
		modal_title_lbl.text = "НАЛАШТУВАННЯ"
		_add_setting_row("Якість графіки (тіні, розмиття, Glow):", [
			{"label": "Низька", "val": "low"},
			{"label": "Середня", "val": "medium"},
			{"label": "Висока", "val": "high"}
		], GameManager.graphics_quality, _on_set_quality)

		_add_setting_row("Лічильник FPS:", [
			{"label": "Увімк", "val": "on"},
			{"label": "Вимк", "val": "off"}
		], "on" if GameManager.show_fps else "off", _on_set_fps)

		_add_setting_row("Коробка у Вільній грі:", [
			{"label": "Автомат", "val": "auto"},
			{"label": "Механіка", "val": "manual"}
		], GameManager.freeroam_gearbox, _on_set_gearbox)

		_add_setting_row("Звук:", [
			{"label": "Увімк", "val": "on"},
			{"label": "Вимк", "val": "off"}
		], "on" if GameManager.sound_enabled else "off", _on_set_sound)

		var vol_lbl: Label = Label.new()
		vol_lbl.text = "Гучність звуку: %d%%" % int(roundf(GameManager.sound_volume * 100.0))
		vol_lbl.add_theme_font_size_override("font_size", 13)
		vol_lbl.add_theme_color_override("font_color", BeamNG.TEXT_MUTED)
		modal_content.add_child(vol_lbl)

		var vol_sl: HSlider = HSlider.new()
		vol_sl.min_value = 0.0
		vol_sl.max_value = 100.0
		vol_sl.step = 5.0
		vol_sl.value = roundf(GameManager.sound_volume * 100.0)
		UIHelpers.style_mobile_slider(vol_sl)
		vol_sl.value_changed.connect(_on_set_volume.bind(vol_lbl))
		modal_content.add_child(vol_sl)

		var sep: HSeparator = HSeparator.new()
		modal_content.add_child(sep)

		var rst_btn: Button = Button.new()
		rst_btn.custom_minimum_size = Vector2(0.0, 44.0)
		rst_btn.add_theme_font_size_override("font_size", 14)
		rst_btn.text = "ПІДТВЕРДИТИ СКИДАННЯ КАР'ЄРИ?" if reset_confirm_armed else "Скинути збереження кар'єри"
		BeamNG.style_btn(rst_btn, Color(0.26, 0.08, 0.08, 0.92), BeamNG.RED, 5)
		rst_btn.pressed.connect(_on_reset_career_pressed)
		modal_content.add_child(rst_btn)

func _add_setting_row(title: String, opts: Array[Dictionary], cur_val: String, cb: Callable) -> void:
	var lbl: Label = Label.new()
	lbl.text = title
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", BeamNG.TEXT_MUTED)
	modal_content.add_child(lbl)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	for o: Dictionary in opts:
		var val: String = str(o["val"])
		var b: Button = Button.new()
		b.text = str(o["label"])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0.0, 38.0)
		if cur_val == val:
			BeamNG.style_btn_active(b, BeamNG.ORANGE, 5)
		else:
			BeamNG.style_btn(b, BeamNG.BG_BTN, BeamNG.BORDER_SUBTLE, 5)
		b.pressed.connect(cb.bind(val))
		row.add_child(b)
	modal_content.add_child(row)

func _on_pick_map(mid: String) -> void:
	GameManager.set_selected_map(mid)
	_rebuild_background(mid)
	_update_subtitle()
	_rebuild_modal_content()

func _on_pick_freeroam_car(cid: String) -> void:
	GameManager.set_freeroam_car(cid, GameManager.freeroam_max_tune)
	_update_subtitle()
	_rebuild_modal_content()

func _on_pick_car_tune(max_tune: bool) -> void:
	GameManager.set_freeroam_car(GameManager.freeroam_car_id, max_tune)
	_update_subtitle()
	_rebuild_modal_content()

func _on_set_quality(q: String) -> void:
	GameManager.set_graphics_quality(q)
	_apply_graphics_quality()
	_rebuild_modal_content()

func _on_set_fps(v: String) -> void:
	GameManager.set_show_fps(v == "on")
	_rebuild_modal_content()

func _on_set_gearbox(mode: String) -> void:
	SoundManager.play_ui_click()
	GameManager.set_freeroam_gearbox(mode)
	_rebuild_modal_content()

func _on_set_sound(v: String) -> void:
	GameManager.set_sound_settings(v == "on", GameManager.sound_volume)
	SoundManager.play_ui_click()
	_rebuild_modal_content()

func _on_set_volume(v: float, lbl: Label) -> void:
	GameManager.set_sound_settings(GameManager.sound_enabled, v / 100.0)
	if lbl != null:
		lbl.text = "Гучність звуку: %d%%" % int(roundf(v))

func _on_reset_career_pressed() -> void:
	SoundManager.play_ui_click()
	if not reset_confirm_armed:
		reset_confirm_armed = true
		_rebuild_modal_content()
		return
	GameManager.reset_all()
	reset_confirm_armed = false
	_close_modal()
	_show_toast("Збереження кар'єри скинуто.")
