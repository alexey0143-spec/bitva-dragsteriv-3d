extends Node

const SR: int = 22050
const ENGINE_BUS_NAME: String = "Engine"

var sound_enabled: bool = true
var master_vol: float = 0.80

var _streams: Dictionary = {}
var _eng_idle_p: AudioStreamPlayer = null
var _eng_mid_p: AudioStreamPlayer = null
var _eng_high_p: AudioStreamPlayer = null
var _boost_p: AudioStreamPlayer = null
var _nos_p: AudioStreamPlayer = null
var _screech_p: AudioStreamPlayer = null
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0

var _eng_lpf: AudioEffectLowPassFilter = null
var _fade_tween: Tween = null

var _cur_eng_profile: String = "inline"
var _cur_boost_type: String = "none"
var _veh_active: bool = false
var _fading_out: bool = false
var _lpf_cutoff: float = 440.0
var _turbo_lag: float = 0.0
var _prev_throttle: float = 0.0
var _shift_dip_t: float = 0.0
var _bov_cd: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 48151623
	_setup_engine_bus()
	_build_streams()
	_eng_idle_p = _make_player(ENGINE_BUS_NAME)
	_eng_mid_p = _make_player(ENGINE_BUS_NAME)
	_eng_high_p = _make_player(ENGINE_BUS_NAME)
	_boost_p = _make_player("Master")
	_nos_p = _make_player("Master")
	_screech_p = _make_player("Master")
	for i: int in range(8):
		_sfx_pool.append(_make_player("Master"))

func _process(delta: float) -> void:
	if _shift_dip_t > 0.0:
		_shift_dip_t = maxf(0.0, _shift_dip_t - delta)
	if _bov_cd > 0.0:
		_bov_cd = maxf(0.0, _bov_cd - delta)

func _setup_engine_bus() -> void:
	var idx: int = AudioServer.get_bus_index(ENGINE_BUS_NAME)
	if idx == -1:
		AudioServer.add_bus(AudioServer.bus_count)
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, ENGINE_BUS_NAME)
		AudioServer.set_bus_send(idx, "Master")
	while AudioServer.get_bus_effect_count(idx) > 0:
		AudioServer.remove_bus_effect(idx, 0)
	_eng_lpf = AudioEffectLowPassFilter.new()
	_eng_lpf.cutoff_hz = 440.0
	_eng_lpf.resonance = 0.55
	AudioServer.add_bus_effect(idx, _eng_lpf, 0)
	var dist: AudioEffectDistortion = AudioEffectDistortion.new()
	dist.mode = AudioEffectDistortion.MODE_OVERDRIVE
	dist.drive = 0.25
	dist.post_gain = -1.5
	AudioServer.add_bus_effect(idx, dist, 1)

func _make_player(bus_name: String) -> AudioStreamPlayer:
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	p.bus = bus_name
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

func _lpf_pass(data: PackedFloat32Array, alpha: float, looped: bool) -> void:
	var n: int = data.size()
	if n < 2:
		return
	var y: float = data[n - 1] if looped else data[0]
	for i: int in range(n):
		y = lerpf(y, data[i], alpha)
		data[i] = y

func _build_streams() -> void:
	_streams["idle_inline"] = _gen_idle_bass(68.0, false)
	_streams["idle_v8"] = _gen_idle_bass(50.0, true)
	_streams["idle_exotic"] = _gen_idle_bass(84.0, false)
	_streams["mid_inline"] = _gen_mid_growl(112.0, 0)
	_streams["mid_v8"] = _gen_mid_growl(74.0, 1)
	_streams["mid_exotic"] = _gen_mid_growl(146.0, 2)
	_streams["high_roar"] = _gen_high_roar(196.0)
	_streams["boost_turbo"] = _gen_boost_loop(false)
	_streams["boost_super"] = _gen_boost_loop(true)
	_streams["nos"] = _gen_nos_loop()
	_streams["screech"] = _gen_screech_loop()
	_streams["bov_flutter"] = _gen_bov_flutter()
	_streams["bov_twin"] = _gen_bov_twin()
	_streams["backfire"] = _gen_backfire()
	_streams["shift"] = _gen_shift()
	_streams["light_yellow"] = _gen_tone(540.0, 0.11, 0.52)
	_streams["light_green"] = _gen_tone(990.0, 0.22, 0.62)
	_streams["finish"] = _gen_finish()
	_streams["ui_click"] = _gen_ui_click()
	_streams["ui_buy"] = _gen_ui_buy()

func _gen_idle_bass(base_hz: float, is_v8: bool) -> AudioStreamWAV:
	var cycles: int = 16
	var n: int = int(roundf(float(SR) * float(cycles) / base_hz))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var ph: float = TAU * float(cycles) * float(i) / float(n)
		var pulse: float = 0.72 + 0.28 * sin(ph * (0.25 if is_v8 else 0.5))
		var s: float = (sin(ph) * 0.68 + sin(ph * 2.0) * 0.30 + sin(ph * 1.5) * (0.24 if is_v8 else 0.06)) * pulse
		out[i] = tanh(s * 1.45) * 0.76
	_lpf_pass(out, 0.22, true)
	_lpf_pass(out, 0.22, true)
	return _to_wav(out, true)

func _gen_mid_growl(base_hz: float, kind: int) -> AudioStreamWAV:
	var cycles: int = 24
	var n: int = int(roundf(float(SR) * float(cycles) / base_hz))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var ph: float = TAU * float(cycles) * float(i) / float(n)
		var s: float = 0.0
		if kind == 1:
			var lope: float = 0.74 + 0.26 * sin(ph * 0.5)
			s = (sin(ph) * 0.50 + sin(ph * 1.5) * 0.26 + sin(ph * 2.0) * 0.28 + sin(ph * 3.0) * 0.20 + sin(ph * 4.0) * 0.12 + sin(ph * 5.0) * 0.07) * lope
		elif kind == 2:
			s = sin(ph) * 0.38 + sin(ph * 2.0) * 0.34 + sin(ph * 3.0) * 0.26 + sin(ph * 4.0) * 0.16 + sin(ph * 5.0) * 0.14
		else:
			s = sin(ph) * 0.46 + sin(ph * 2.0) * 0.32 + sin(ph * 3.0) * 0.22 + sin(ph * 4.0) * 0.14 + sin(ph * 5.0) * 0.08
		out[i] = tanh(s * 1.75) * 0.74
	_lpf_pass(out, 0.38, true)
	_lpf_pass(out, 0.38, true)
	return _to_wav(out, true)

func _gen_high_roar(base_hz: float) -> AudioStreamWAV:
	var cycles: int = 36
	var n: int = int(roundf(float(SR) * float(cycles) / base_hz))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var ph: float = TAU * float(cycles) * float(i) / float(n)
		var nz: float = _rng.randf_range(-1.0, 1.0)
		var s: float = sin(ph) * 0.34 + sin(ph * 2.0) * 0.24 + sin(ph * 3.0) * 0.16 + nz * 0.32
		out[i] = tanh(s * 1.4) * 0.68
	_lpf_pass(out, 0.34, true)
	_lpf_pass(out, 0.34, true)
	return _to_wav(out, true)

func _gen_boost_loop(is_super: bool) -> AudioStreamWAV:
	var hz: float = 900.0 if is_super else 1460.0
	var cycles: int = 180
	var n: int = int(roundf(float(SR) * float(cycles) / hz))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var ph: float = TAU * float(cycles) * float(i) / float(n)
		var nz: float = _rng.randf_range(-1.0, 1.0)
		if is_super:
			out[i] = (sin(ph) * 0.44 + sin(ph * 2.0) * 0.22 + sin(ph * 3.0) * 0.10 + nz * 0.04) * 0.52
		else:
			out[i] = (sin(ph) * 0.36 + sin(ph * 2.0) * 0.14 + nz * 0.16) * 0.48
	_lpf_pass(out, 0.48, true)
	return _to_wav(out, true)

func _gen_nos_loop() -> AudioStreamWAV:
	var cycles: int = 32
	var n: int = int(roundf(float(SR) * float(cycles) / 160.0))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var lp: float = 0.0
	for i: int in range(n):
		var nz: float = _rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, nz, 0.24)
		var ph: float = TAU * float(cycles) * float(i) / float(n)
		out[i] = clampf((nz - lp) * 0.44 + lp * 0.42 + sin(ph) * 0.18, -1.0, 1.0) * 0.62
	_lpf_pass(out, 0.45, true)
	return _to_wav(out, true)

func _gen_screech_loop() -> AudioStreamWAV:
	var cycles: int = 160
	var n: int = int(roundf(float(SR) * float(cycles) / 880.0))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var lp1: float = 0.0
	var lp2: float = 0.0
	for i: int in range(n):
		var ph: float = TAU * float(cycles) * float(i) / float(n)
		var mod: float = 0.78 + 0.22 * sin(ph * 0.03125)
		var raw: float = sin(ph) * 0.32 + sin(ph * 1.5) * 0.22 + _rng.randf_range(-0.30, 0.30)
		lp1 = lerpf(lp1, raw, 0.36)
		lp2 = lerpf(lp2, raw, 0.10)
		out[i] = clampf((lp1 - lp2) * mod * 1.15, -1.0, 1.0) * 0.56
	return _to_wav(out, true)

func _gen_bov_flutter() -> AudioStreamWAV:
	var n: int = int(SR * 0.42)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var lp1: float = 0.0
	var lp2: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SR)
		var u: float = float(i) / float(n)
		var env: float = pow(1.0 - u, 1.45) * minf(1.0, u * 24.0)
		var chop: float = pow(0.5 + 0.5 * sin(TAU * (24.0 - u * 7.0) * t), 2.0)
		var nz: float = _rng.randf_range(-1.0, 1.0)
		lp1 = lerpf(lp1, nz, 0.42)
		lp2 = lerpf(lp2, nz, 0.12)
		var bp: float = (lp1 - lp2) * 1.8
		out[i] = clampf((bp + sin(TAU * 1350.0 * t) * 0.14) * env * (0.18 + 0.82 * chop), -1.0, 1.0) * 0.88
	return _to_wav(out, false)

func _gen_bov_twin() -> AudioStreamWAV:
	var n: int = int(SR * 0.20)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var lp: float = 0.0
	for i: int in range(n):
		var u: float = float(i) / float(n)
		var env: float = pow(1.0 - u, 2.0) * minf(1.0, u * 30.0)
		var nz: float = _rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, nz, 0.30)
		out[i] = clampf((nz - lp * 0.72) * env * 0.90, -1.0, 1.0)
	return _to_wav(out, false)

func _gen_backfire() -> AudioStreamWAV:
	var n: int = int(SR * 0.15)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var lp: float = 0.0
	var ph: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SR)
		var env: float = exp(-t * 26.0)
		var hz: float = lerpf(130.0, 35.0, minf(1.0, t / 0.09))
		ph += TAU * hz / float(SR)
		var thump: float = sin(ph) * 0.78
		var nz: float = _rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, nz, 0.32)
		var crack: float = lp * 0.65 * exp(-t * 38.0)
		out[i] = clampf(tanh((thump + crack) * 1.4) * env, -1.0, 1.0)
	return _to_wav(out, false)

func _gen_shift() -> AudioStreamWAV:
	var n: int = int(SR * 0.085)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var lp: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(SR)
		var env: float = exp(-t * 44.0)
		var nz: float = _rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, nz, 0.22)
		out[i] = clampf((sin(TAU * 95.0 * t) * 0.78 + lp * 0.45) * env * 0.88, -1.0, 1.0)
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
		out[i] = (sin(TAU * hz * t) * 0.52 + sin(TAU * hz * 1.5 * t) * 0.20) * env * 0.68
	return _to_wav(out, false)

func _gen_ui_click() -> AudioStreamWAV:
	var n: int = int(SR * 0.032)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var t: float = float(i) / float(SR)
		out[i] = sin(TAU * 1350.0 * t) * exp(-t * 140.0) * 0.40
	return _to_wav(out, false)

func _gen_ui_buy() -> AudioStreamWAV:
	var n: int = int(SR * 0.22)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var u: float = float(i) / float(n)
		var hz: float = 880.0 if u < 0.45 else 1320.0
		var env: float = minf(1.0, u * 30.0) * pow(1.0 - u, 1.1)
		out[i] = sin(TAU * hz * float(i) / float(SR)) * env * 0.48
	return _to_wav(out, false)

func _vol_db(linear: float) -> float:
	if not sound_enabled or master_vol <= 0.005 or linear <= 0.002:
		return -80.0
	return linear_to_db(clampf(linear * master_vol, 0.001, 1.25))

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
	if bt == "twin_turbo":
		return "twin_turbo"
	if bt == "turbo" or float(specs.get("boost_max", 0.0)) > 0.05:
		return "single_turbo"
	return "none"

func _cancel_fade() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null
	_fading_out = false

func start_vehicle_audio(profile: String, boost_type: String) -> void:
	_cancel_fade()
	_cur_eng_profile = profile if (profile == "v8" or profile == "exotic") else "inline"
	_cur_boost_type = boost_type
	_veh_active = true
	_turbo_lag = 0.0
	_prev_throttle = 0.0
	_shift_dip_t = 0.0
	_lpf_cutoff = 440.0
	if _eng_lpf != null:
		_eng_lpf.cutoff_hz = _lpf_cutoff
	if not sound_enabled or master_vol <= 0.005:
		return

	_eng_idle_p.stream = _streams["idle_" + _cur_eng_profile] as AudioStreamWAV
	_eng_idle_p.volume_db = _vol_db(0.24)
	_eng_idle_p.pitch_scale = 0.80
	_eng_idle_p.play()

	_eng_mid_p.stream = _streams["mid_" + _cur_eng_profile] as AudioStreamWAV
	_eng_mid_p.volume_db = _vol_db(0.14)
	_eng_mid_p.pitch_scale = 0.68
	_eng_mid_p.play()

	_eng_high_p.stream = _streams["high_roar"] as AudioStreamWAV
	_eng_high_p.volume_db = -80.0
	_eng_high_p.pitch_scale = 0.75
	_eng_high_p.play()

	if boost_type == "supercharger" or boost_type == "single_turbo" or boost_type == "twin_turbo" or boost_type == "turbo":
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
	if not _veh_active or _fading_out:
		return
	if not sound_enabled or master_vol <= 0.005:
		stop_vehicle_audio()
		return
	if not _eng_idle_p.playing:
		start_vehicle_audio(_cur_eng_profile, _cur_boost_type)
		if not _eng_idle_p.playing:
			return

	var rpm_norm: float = clampf((rpm - 850.0) / maxf(2500.0, redline - 850.0), 0.0, 1.15)
	var thr: float = clampf(throttle, 0.0, 1.0)
	var dip: float = 0.32 if _shift_dip_t > 0.0 else 1.0

	var target_cut: float = lerpf(420.0 + rpm_norm * 120.0, 3400.0 + rpm_norm * 1100.0, thr)
	_lpf_cutoff = lerpf(_lpf_cutoff, target_cut, 0.16)
	if _eng_lpf != null:
		_eng_lpf.cutoff_hz = clampf(_lpf_cutoff, 380.0, 4500.0)

	var idle_amp: float = clampf((0.36 - rpm_norm * 0.24) * (0.85 + thr * 0.25), 0.04, 0.42) * dip
	var mid_amp: float = clampf(0.14 + rpm_norm * 0.24 + thr * 0.18, 0.08, 0.52) * dip
	var high_gate: float = clampf((thr - 0.5) * 2.0, 0.0, 1.0) * clampf((rpm_norm - 0.38) * 1.6, 0.0, 1.0)
	var high_amp: float = high_gate * 0.34 * dip

	_eng_idle_p.pitch_scale = clampf(0.76 + rpm_norm * 1.25, 0.65, 2.2)
	_eng_idle_p.volume_db = _vol_db(idle_amp)
	_eng_mid_p.pitch_scale = clampf(0.66 + rpm_norm * 1.92, 0.58, 2.85)
	_eng_mid_p.volume_db = _vol_db(mid_amp)
	_eng_high_p.pitch_scale = clampf(0.72 + rpm_norm * 1.75, 0.65, 2.75)
	_eng_high_p.volume_db = _vol_db(high_amp) if high_amp > 0.01 else -80.0

	if _cur_boost_type != "none" and _boost_p.playing:
		var bn: float = clampf(boost_norm, 0.0, 1.2)
		if _cur_boost_type == "supercharger":
			_boost_p.pitch_scale = clampf(0.62 + rpm_norm * 1.78, 0.60, 2.55)
			_boost_p.volume_db = _vol_db((0.05 + thr * 0.17 + bn * 0.11) * clampf(rpm_norm * 1.4, 0.15, 1.0) * dip)
		else:
			var tgt_lag: float = bn * (0.45 + 0.55 * thr)
			_turbo_lag = lerpf(_turbo_lag, tgt_lag, 0.12 if tgt_lag > _turbo_lag else 0.07)
			_boost_p.pitch_scale = clampf(0.72 + _turbo_lag * 1.38 + rpm_norm * 0.28, 0.65, 2.45)
			_boost_p.volume_db = _vol_db(_turbo_lag * 0.25) if _turbo_lag > 0.06 else -80.0
			if _prev_throttle > 0.55 and thr < 0.15 and _turbo_lag > 0.42 and _bov_cd <= 0.0:
				_play_bov_for_type()

	_prev_throttle = thr

	if _nos_p.playing:
		_nos_p.volume_db = _vol_db(0.32) if nos_on else -80.0
		_nos_p.pitch_scale = 1.02 + rpm_norm * 0.22

	if _screech_p.playing:
		var sl: float = clampf(slip, 0.0, 1.0)
		_screech_p.volume_db = _vol_db((sl - 0.20) * 0.36) if sl > 0.20 else -80.0
		_screech_p.pitch_scale = clampf(0.92 + sl * 0.24, 0.85, 1.25)

func fade_out_engine(duration: float = 0.8) -> void:
	if not _veh_active:
		return
	_cancel_fade()
	_fading_out = true
	var d: float = maxf(0.08, duration)
	_fade_tween = create_tween()
	_fade_tween.set_parallel(true)
	for p: AudioStreamPlayer in [_eng_idle_p, _eng_mid_p, _eng_high_p]:
		if p != null and p.playing:
			_fade_tween.tween_property(p, "pitch_scale", 0.68, d)
			_fade_tween.tween_property(p, "volume_db", -50.0, d)
	for fx: AudioStreamPlayer in [_boost_p, _nos_p, _screech_p]:
		if fx != null and fx.playing:
			_fade_tween.tween_property(fx, "volume_db", -50.0, d * 0.6)
	_fade_tween.chain().tween_callback(stop_vehicle_audio)

func stop_vehicle_audio() -> void:
	_cancel_fade()
	_veh_active = false
	for p: AudioStreamPlayer in [_eng_idle_p, _eng_mid_p, _eng_high_p, _boost_p, _nos_p, _screech_p]:
		if p != null:
			p.stop()

func _play_bov_for_type() -> void:
	_bov_cd = 0.32
	if _cur_boost_type == "twin_turbo":
		play_sfx("bov_twin", _rng.randf_range(0.94, 1.10), 0.62)
	else:
		play_sfx("bov_flutter", _rng.randf_range(0.92, 1.08), 0.68)

func play_sfx(key: String, pitch: float = 1.0, amp: float = 0.72) -> void:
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
	_shift_dip_t = 0.060
	play_sfx("shift", _rng.randf_range(0.94, 1.06), 0.66)
	if had_turbo_boost and _bov_cd <= 0.0:
		_play_bov_for_type()

func play_backfire() -> void:
	play_sfx("backfire", _rng.randf_range(0.85, 1.15), 0.74)

func play_ui_click() -> void:
	play_sfx("ui_click", 1.0, 0.42)

func play_ui_buy() -> void:
	play_sfx("ui_buy", 1.0, 0.60)
