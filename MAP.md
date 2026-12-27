# Карта проекта GameGonka 3D (Godot 4.8 Mobile)

## Папки
- `scripts/game_data.gd` — база 10 машин, 6 категорий деталей, красок, турниров.
- `scripts/game_manager.gd` — Autoload `GameManager` (деньги, сохранения, `compile_specs()`).
- `scripts/car_assembler_3d.gd` — `CarAssembler3D` (сборка `.glb`, слоты `Mount_*`, X-Ray, колёса, NOS, парашют).
- `scripts/garage_3d.gd` + `scenes/garage_3d.tscn` — 3D-гараж с орбитальной камерой и X-Ray.
- `scripts/race_3d.gd` + `scenes/race_3d.tscn` — 3D-заезд на 400м (физика, светофор, дым, вилли).
- `shaders/` — `xray_body.gdshader`, `highlight_part.gdshader`.
- `models/cars/` — 10 машин `car_01_vaz_2107.glb` … `car_10_top_fuel_dragster.glb`.
- `models/parts/` — 14 деталей тюнинга (`.glb`).
- `tools/mesh_base.py` — готовый Python-генератор `.glb` (PBR-материалы + примитивы).

## Контракт 3D-машин (оси: +Z вперёд, +Y вверх, шины на Y=0.0)
- Меши: `BodyShell`, `Glass`, `Trim`, `Interior`, `Wheels_Stock`.
- 11 слотов `Node3D`: `Mount_Engine`, `Mount_Turbo`, `Mount_Blower`, `Mount_Gearbox`, `Mount_NOS`, `Mount_WheelieBar`, `Mount_Parachute`, `Mount_Wheel_FL`, `Mount_Wheel_FR` (180° Y), `Mount_Wheel_RL`, `Mount_Wheel_RR` (180° Y).

## API `tools/mesh_base.py` (для новых 3D-деталей)
- `mb = MeshBuilder("part_name")`
- `mb.add_box(center, size, rot=(0,0,0), mat="cast_alu")`
- `mb.add_cylinder(p0, p1, r0, r1=None, segs=20, mat="chrome")`
- `mb.add_lathe(profile_zr, center, axis, segs=28, mat="billet_alu", smooth=True)`
- `mb.add_torus(center, axis, major_r, minor_r, mat="rubber_tire")`
- `mb.add_tube(points, radii, segs=14, mat="stainless_exhaust")`
- `mb.add_volute(center, axis, r_min, r_max, tr_min, tr_max, mat="chrome")`
- `mb.add_bolt_ring(center, axis, ring_r, bolt_r, bolt_h, count=8, mat="chrome")`
- `mb.add_pulley(center, axis, radius, width, mat="billet_alu")`
- `mb.export_glb("models/parts/my_part.glb")`
- Материалы: `cast_alu`, `billet_alu`, `chrome`, `dark_iron`, `gunmetal`, `hot_iron`, `stainless_exhaust`, `titanium_blue`, `red_crinkle`, `red_anodized`, `blue_nos`, `blue_silicone`, `brass`, `rubber_tire`, `rubber_belt`, `carbon`, `fabric_chute`, `red_strap`, `filter_red`, `gold_cad`.
