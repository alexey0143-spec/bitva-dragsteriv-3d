extends Node

const SR: int = 22050

var sound_enabled: bool = true
var master_vol: float = 0.80

var _streams: Dictionary = {}
var _eng_p: AudioStreamPlayer = null
var _boost_p: AudioStreamPlayer = null
var _nos_p: AudioStreamPlayer = null
var _screech_p: AudioStreamPlayer = null
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0
var _cur_eng_profile: String = ""
var _cur_boost_type: String = "none"
var _veh_active: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 48151623
	_build_streams()
	_eng_p = _make_player()
	_boost_p = _make_player()
	_nos_p = _make_player()
	_screech_p = _make_player()
	for i: int in range(6):
		_sfx_pool.append(_make_player())

func _make_player() -> AudioStreamPlayer:
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	add_child(p)
	return p

func _to_wav(samples: PackedFloat32Array, looped: bool) -> AudioStreamWAV:
	var n: int = samples.size()
	var buf: PackedByteArray = PackedByteArray()
	buf.resize(n * 2)
	for i: int in range(n):
		var v: int = clampi(int(roundf(clampf(samples[i], -1.0, 1.0) * 32767.0)), -32768, 32767)
		buf[i * 2] = v & 0xFF
		buf[i * 2 + 1] = (v >> 8) & 0xFF
	var w: AudioStreamWAV = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = SR
	w.stereo = false
	w.data = buf
	if looped:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = n
	return w

func _build_streams() -> void:
	_streams["eng_inline"] = _gen_engine_loop(110.0, 0)
	_streams["eng_v8"] = _gen_engine_loop(76.0, 1)
	_streams["eng_exotic"] = _gen_engine_loop(144.0, 2)
	_streams["boost_turbo"] = _gen_boost_loop(false)
	_streams["boost_super"] = _gen_boost_loop(true)
	_streams["nos"] = _gen_nos_loop()
	_streams["screech"] = _gen_screech_loop()
	_streams["bov"] = _gen_bov()
	_streams["backfire"] = _gen_backfire()
	_streams["shift"] = _gen_shift()
	_streams["light_yellow"] = _gen_tone(520.0, 0.12, 0.55)
	_streams["light_green"] = _gen_tone(980.0, 0.24, 0.65)
	_streams["finish"] = _gen_finish()
	_streams["ui_click"] = _gen_ui_click()
	_streams["ui_buy"] = _gen_ui_buy()

func _gen_engine_loop(base_hz: float, kind: int) -> AudioStreamWAV:
	var cycles: int = 24
	var n: int = int(roundf(float(SR) * float(cycles) / base_hz))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var ph: float = TAU * float(cycles) * float(i) / float(n)
		var s: float = 0.0
		if kind == 1:
			var lope: float = 0.78 + 0.22 * sin(ph * 0.5)
			s = (sin(ph) * 0.52 + sin(ph * 1.5) * 0.28 + sin(ph * 2.0) * 0.24 + sin(ph * 3.0) * 0.16) * lope
		elif kind == 2:
			s = sin(ph) * 0.42 + sin(ph * 2.0) * 0.34 + sin(ph * 3.0) * 0.22 + sin(ph * 5.0) * 0.12
		else:
			s = sin(ph) * 0.48 + sin(ph * 2.0) * 0.30 + sin(ph * 3.0) * 0.18 + sin(ph * 4.0) * 0.10
		s = tanh(s * 1.55) * 0.72
		out[i] = s
	return _to_wav(out, true)

func _gen_boost_loop(is_super: bool) -> AudioStreamWAV:
	var hz: float = 920.0 if is_super else 1480.0
	var cycles: int = 180
	var n: int = int(roundf(float(SR) * float(cycles) / hz))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var ph: float = TAU * float(cycles) * float(i) / float(n)
		var nz: float = _rng.randf_range(-1.0, 1.0)
		if is_super:
			out[i] = (sin(ph) * 0.42 + sin(ph * 2.0) * 0.24 + sin(ph * 3.0) * 0.12 + nz * 0.05) * 0.55
		else:
			out[i] = (sin(ph) * 0.34 + sin(ph * 1.98) * 0.15 + nz * 0.14) * 0.50
	return _to_wav(out, true)

func _gen_nos_loop() -> AudioStreamWAV:
	var n: int = int(SR * 0.24)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var lp: float = 0.0
	for i: int in range(n):
		var nz: float = _rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, nz, 0.28)
		var ph: float = TAU * 180.0 * float(i) / float(SR)
		out[i] = clampf((nz - lp) * 0.48 + lp * 0.38 + sin(ph) * 0.14, -1.0, 1.0) * 0.65
	return _to_wav(out, true)

func _gen_screech_loop() -> AudioStreamWAV:
	var n: int = int(SR * 0.22)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var t: float = float(i) / float(SR)
		var mod: float = 0.72 + 0.28 * sin(TAU * 18.0 * t)
		var s: float = sin(TAU * 960.0 * t) * 0.34 + sin(TAU * 1490.0 * t) * 0.26 + _rng.randf_range(-0.22, 0.22)
		out[i] = clampf(s * mod * 0.55, -1.0, 1.0)
	return _to_wav(out, true)

func _gen_bov() -> AudioStreamWAV:
	var n: int = int(SR * 0.28)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var lp: float = 0.0
	for i: int in range(n):
		var u: float = float(i) / float(n)
		var env: float = pow(1.0 - u, 1.7) * minf(1.0, u * 18.0)
		var flut: float = 0.65 + 0.35 * sin(TAU * 34.0 * float(i) / float(SR))
		var nz: float = _rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, nz, 0.35)
		out[i] = clampf((nz - lp * 0.65) * env * flut * 0.85, -1.0, 1.0)
	return _to_wav(out, false)

func _gen_backfire() -> AudioStreamWAV:
	var n: int = int(SR * 0.14)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var t: float = float(i) / float(SR)
		var env: float = exp(-t * 30.0)
		var pop: float = sin(TAU * (150.0 * exp(-t * 14.0)) * t) * 0.72
		var crack: float = _rng.randf_range(-1.0, 1.0) * 0.55 * exp(-t * 44.0)
		out[i] = clampf((pop + crack) * env, -1.0, 1.0)
	return _to_wav(out, false)

func _gen_shift() -> AudioStreamWAV:
	var n: int = int(SR * 0.085)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var t: float = float(i) / float(SR)
		var env: float = exp(-t * 42.0)
		out[i] = clampf((sin(TAU * 135.0 * t) * 0.7 + _rng.randf_range(-0.35, 0.35)) * env * 0.85, -1.0, 1.0)
	return _to_wav(out, false)

func _gen_tone(hz: float, dur: float, amp: float) -> AudioStreamWAV:
	var n: int = int(SR * dur)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var u: float = float(i) / float(n)
		var env: float = minf(1.0, u * 25.0) * minf(1.0, (1.0 - u) * 14.0)
		out[i] = sin(TAU * hz * float(i) / float(SR)) * env * amp
	return _to_wav(out, false)

func _gen_finish() -> AudioStreamWAV:
	var n: int = int(SR * 0.44)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var u: float = float(i) / float(n)
		var hz: float = 660.0 if u < 0.42 else 990.0
		var env: float = minf(1.0, u * 24.0) * pow(1.0 - u, 0.8)
		var t: float = float(i) / float(SR)
		out[i] = (sin(TAU * hz * t) * 0.55 + sin(TAU * hz * 1.5 * t) * 0.22) * env * 0.72
	return _to_wav(out, false)

func _gen_ui_click() -> AudioStreamWAV:
	var n: int = int(SR * 0.032)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var t: float = float(i) / float(SR)
		out[i] = sin(TAU * 1350.0 * t) * exp(-t * 140.0) * 0.42
	return _to_wav(out, false)

func _gen_ui_buy() -> AudioStreamWAV:
	var n: int = int(SR * 0.22)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var u: float = float(i) / float(n)
		var hz: float = 880.0 if u < 0.45 else 1320.0
		var env: float = minf(1.0, u * 30.0) * pow(1.0 - u, 1.1)
		out[i] = sin(TAU * hz * float(i) / float(SR)) * env * 0.50
	return _to_wav(out, false)

func _vol_db(linear: float) -> float:
	if not sound_enabled or master_vol <= 0.005 or linear <= 0.002:
		return -80.0
	return linear_to_db(clampf(linear * master_vol, 0.001, 1.5))

func apply_settings(enabled: bool, vol: float) -> void:
	sound_enabled = enabled
	master_vol = clampf(vol, 0.0, 1.0)
	if not sound_enabled or master_vol <= 0.005:
		stop_vehicle_audio()

func detect_engine_profile(specs: Dictionary) -> String:
	var sw: String = str(specs.get("engine_swap", "")).to_lower()
	var cm: String = str(specs.get("car_model", "")).to_lower()
	if sw.contains("v10") or sw.contains("w16") or cm.contains("huracan") or cm.contains("chiron") or cm.contains("top_fuel"):
		return "exotic"
	if sw.contains("v8") or sw.contains("ls") or cm.contains("hellcat") or cm.contains("challenger") or cm.contains("charger") or cm.contains("mustang") or cm.contains("camaro"):
		return "v8"
	return "inline"

func detect_boost_type(specs: Dictionary) -> String:
	var bt: String = str(specs.get("boost_type", "")).to_lower()
	if bt == "na" or bt == "itb":
		return "none"
	if bt.contains("super") or bt.contains("blower") or bt.contains("roots") or bt.contains("screw") or bt.contains("centrifugal"):
		return "supercharger"
	if float(specs.get("boost_max", 0.0)) > 0.05:
		return "turbo"
	return "none"

func start_vehicle_audio(profile: String, boost_type: String) -> void:
	_cur_eng_profile = profile
	_cur_boost_type = boost_type
	_veh_active = true
	if not sound_enabled or master_vol <= 0.005:
		return
	var eng_key: String = "eng_" + (profile if (profile == "v8" or profile == "exotic") else "inline")
	_eng_p.stream = _streams[eng_key] as AudioStreamWAV
	_eng_p.volume_db = _vol_db(0.20)
	_eng_p.pitch_scale = 0.72
	_eng_p.play()

	if boost_type == "supercharger" or boost_type == "turbo":
		_boost_p.stream = _streams["boost_super" if boost_type == "supercharger" else "boost_turbo"] as AudioStreamWAV
		_boost_p.volume_db = -80.0
		_boost_p.play()
	else:
		_boost_p.stop()

	_nos_p.stream = _streams["nos"] as AudioStreamWAV
	_nos_p.volume_db = -80.0
	_nos_p.play()

	_screech_p.stream = _streams["screech"] as AudioStreamWAV
	_screech_p.volume_db = -80.0
	_screech_p.play()

func update_vehicle_audio(rpm: float, redline: float, throttle: float, boost_norm: float, nos_on: bool, slip: float) -> void:
	if not _veh_active:
		return
	if not sound_enabled or master_vol <= 0.005:
		stop_vehicle_audio()
		return
	if not _eng_p.playing:
		start_vehicle_audio(_cur_eng_profile, _cur_boost_type)
		if not _eng_p.playing:
			return
	var rpm_f: float = clampf((rpm - 850.0) / maxf(2500.0, redline - 850.0), 0.0, 1.15)
	_eng_p.pitch_scale = clampf(0.68 + rpm_f * 1.95, 0.55, 2.85)
	_eng_p.volume_db = _vol_db(0.22 + throttle * 0.24 + rpm_f * 0.14)

	if _cur_boost_type != "none" and _boost_p.playing:
		var bn: float = clampf(boost_norm, 0.0, 1.2)
		if _cur_boost_type == "supercharger":
			_boost_p.pitch_scale = clampf(0.65 + rpm_f * 1.65, 0.6, 2.5)
			_boost_p.volume_db = _vol_db((0.06 + throttle * 0.18 + bn * 0.12) * clampf(rpm_f * 1.4, 0.15, 1.0))
		else:
			_boost_p.pitch_scale = clampf(0.70 + bn * 1.35 + rpm_f * 0.35, 0.65, 2.4)
			_boost_p.volume_db = _vol_db(bn * 0.24) if bn > 0.08 else -80.0

	if _nos_p.playing:
		_nos_p.volume_db = _vol_db(0.36) if nos_on else -80.0
		_nos_p.pitch_scale = 1.05 + rpm_f * 0.22

	if _screech_p.playing:
		var sl: float = clampf(slip, 0.0, 1.0)
		_screech_p.volume_db = _vol_db((sl - 0.18) * 0.42) if sl > 0.18 else -80.0
		_screech_p.pitch_scale = clampf(0.92 + sl * 0.28, 0.85, 1.3)

func stop_vehicle_audio() -> void:
	_veh_active = false
	if _eng_p != null:
		_eng_p.stop()
	if _boost_p != null:
		_boost_p.stop()
	if _nos_p != null:
		_nos_p.stop()
	if _screech_p != null:
		_screech_p.stop()

func play_sfx(key: String, pitch: float = 1.0, amp: float = 0.75) -> void:
	if not sound_enabled or master_vol <= 0.005:
		return
	if not _streams.has(key) or _sfx_pool.is_empty():
		return
	var p: AudioStreamPlayer = _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_pool.size()
	p.stream = _streams[key] as AudioStreamWAV
	p.pitch_scale = clampf(pitch, 0.5, 2.0)
	p.volume_db = _vol_db(amp)
	p.play()

func play_shift(had_turbo_boost: bool) -> void:
	play_sfx("shift", _rng.randf_range(0.94, 1.08), 0.68)
	if had_turbo_boost:
		play_sfx("bov", _rng.randf_range(0.92, 1.12), 0.62)

func play_backfire() -> void:
	play_sfx("backfire", _rng.randf_range(0.85, 1.18), 0.78)

func play_ui_click() -> void:
	play_sfx("ui_click", 1.0, 0.45)

func play_ui_buy() -> void:
	play_sfx("ui_buy", 1.0, 0.65)
