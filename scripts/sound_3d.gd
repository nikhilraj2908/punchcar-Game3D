extends Node
## Procedural 3D game sound synthesizer using AudioStreamWAV (tones, arpeggios, and noise bursts).

const MG_SFX_PATH := "res://audio/weapons/machine_gun_burst.mp3"
const COUNTDOWN_SFX_PATH := "res://audio/match/starting_countdown_321.mp3"
const CRASH_SFX_PATH := "res://audio/sfx/car_crash.mp3"
var _players: Array[AudioStreamPlayer] = []
var _next_idx := 0
var _wav_cache: Dictionary = {}
var _mg_player: AudioStreamPlayer = null
var _mg_hold_timer := 0.0
var _mg_high_timer := 0.0
var _mg_clip_len := 1.44
var _mg_target_gain := 0.0
var _cd_player: AudioStreamPlayer = null
var _crash_clip: AudioStream = null
var _last_crash_ms := -1000
var _last_fatal_crash_ms := -1000
var listener_pos := Vector3.ZERO
var listener_valid := false
const SAMPLE_RATE := 22050
const GAIN_PLAYER := 0.80
const GAIN_FULL := 1.00
const GAIN_ARENA := 0.20
const GAIN_OTHER_MIN := 0.06
const GAIN_OTHER_MAX := 0.50
var _crash_player: AudioStreamPlayer = null
var _last_player_crash_ms := -1000


func set_listener(pos: Vector3, valid: bool = true) -> void:
	listener_pos = pos
	listener_valid = valid


func gain_for_car(source: Node3D = null, is_player: bool = false) -> float:
	if is_player:
		return GAIN_PLAYER
	if source != null and is_instance_valid(source) and listener_valid:
		var d := listener_pos.distance_to(source.global_position)
		if d >= 135.0:
			return 0.0
		var t := 1.0 - clampf((d - 14.0) / 81.0, 0.0, 1.0)
		return lerpf(GAIN_OTHER_MIN, GAIN_OTHER_MAX, t)
	return GAIN_ARENA


func gain_for_arena(pos: Vector3 = Vector3.ZERO, has_pos: bool = false) -> float:
	if has_pos and listener_valid:
		var d := listener_pos.distance_to(pos)
		if d >= 135.0:
			return 0.0
		var t := 1.0 - clampf((d - 20.0) / 90.0, 0.0, 1.0)
		return GAIN_ARENA * lerpf(0.25, 1.0, t)
	return GAIN_ARENA


func _ready() -> void:
	# Headless automated tests have no audio output; avoid unused playback resources.
	if DisplayServer.get_name() == "headless":
		return
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


func gain_for_crash(pos: Vector3, involves_player: bool = false) -> float:
	if involves_player:
		return GAIN_FULL
	if listener_valid:
		var d := listener_pos.distance_to(pos)
		if d >= 85.0:
			return 0.0
		var t := 1.0 - clampf((d - 14.0) / 71.0, 0.0, 1.0)
		return lerpf(0.05, 0.20, t)
	return 0.20


func play_countdown(is_fight: bool = false, gain: float = GAIN_PLAYER, count_num: int = -1) -> void:
	if gain <= 0.005 or GameConfig.muted or DisplayServer.get_name() == "headless":
		return
	if count_num == 3:
		if not is_instance_valid(_cd_player):
			var clip := load(COUNTDOWN_SFX_PATH) as AudioStream
			if clip != null:
				_cd_player = AudioStreamPlayer.new()
				_cd_player.stream = clip
				add_child(_cd_player)
		if is_instance_valid(_cd_player):
			_cd_player.stop()
			_cd_player.volume_db = linear_to_db(clampf(1.80 * clampf(gain, 0.45, 1.0), 0.04, 2.0))
			_cd_player.play(0.0)
			return
	elif count_num >= 0 and is_instance_valid(_cd_player) and _cd_player.playing:
		# Let the single 3-2-1-Fight countdown clip play smoothly across steps 2, 1, and FIGHT!.
		return
	if is_fight:
		_play_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.055, 0.14, 0.25 * gain)
	else:
		_play_tone(440.0, 420.0, 0.12, 0.22 * gain)


func stop_countdown() -> void:
	if is_instance_valid(_cd_player) and _cd_player.playing:
		_cd_player.stop()


func play_car_crash(gain: float = GAIN_FULL, is_fatal: bool = false, is_player_event: bool = true) -> void:
	if gain <= 0.005 or GameConfig.muted or DisplayServer.get_name() == "headless":
		return
	var now_ms := Time.get_ticks_msec()
	if is_player_event:
		if now_ms - _last_player_crash_ms < 120:
			return
		_last_player_crash_ms = now_ms
	else:
		if now_ms - _last_crash_ms < 420:
			return
		_last_crash_ms = now_ms
	if _crash_clip == null:
		_crash_clip = load(CRASH_SFX_PATH) as AudioStream
	if _crash_clip != null:
		if is_player_event:
			if not is_instance_valid(_crash_player):
				_crash_player = AudioStreamPlayer.new()
				add_child(_crash_player)
			_crash_player.stream = _crash_clip
			_crash_player.volume_db = linear_to_db(clampf((1.15 if is_fatal else 0.90) * gain, 0.02, 1.4))
			_crash_player.play(0.0)
		else:
			var other_gain := clampf(gain, 0.01, 0.20)
			_dispatch_stream(_crash_clip, linear_to_db(other_gain))
		return
	_play_noise(0.24, 0.34 * gain)
	_play_tone(190.0, 42.0, 0.36, 0.36 * gain)


func play_punch(is_mega: bool = false, gain: float = GAIN_PLAYER) -> void:
	if gain <= 0.005:
		return
	_play_tone(190.0 if is_mega else 310.0, 68.0 if is_mega else 95.0, 0.18 if is_mega else 0.13, 0.28 * gain)


func play_hit(is_mega: bool = false, gain: float = GAIN_PLAYER) -> void:
	if gain <= 0.005:
		return
	_play_tone(145.0 if is_mega else 210.0, 42.0, 0.24 if is_mega else 0.18, 0.36 * gain)
	_play_noise(0.14 if is_mega else 0.09, 0.26 * gain)


func play_shield_deflect(gain: float = GAIN_PLAYER) -> void:
	if gain <= 0.005:
		return
	_play_arpeggio([760.0, 1140.0], 0.03, 0.12, 0.24 * gain)


func play_bounce(gain: float = GAIN_ARENA) -> void:
	if gain <= 0.005:
		return
	_play_tone(180.0, 420.0, 0.16, 0.26 * gain)


func play_crate_smash(gain: float = GAIN_ARENA) -> void:
	if gain <= 0.005:
		return
	_play_noise(0.14, 0.28 * gain)
	_play_tone(240.0, 90.0, 0.12, 0.22 * gain)


func play_boost_pad(gain: float = GAIN_ARENA) -> void:
	if gain <= 0.005:
		return
	_play_tone(320.0, 860.0, 0.20, 0.24 * gain)


func play_pickup(gain: float = GAIN_PLAYER) -> void:
	if gain <= 0.005:
		return
	_play_arpeggio([523.25, 659.25, 783.99], 0.05, 0.10, 0.24 * gain)


func play_power(power_type: int, gain: float = GAIN_PLAYER) -> void:
	if gain <= 0.005:
		return
	match power_type:
		GameConfig.PowerType.TRAP_CIRCLE:
			_play_tone(300.0, 120.0, 0.26, 0.26 * gain)
		GameConfig.PowerType.TYRE_JAM:
			_play_tone(640.0, 210.0, 0.24, 0.25 * gain)
		GameConfig.PowerType.PIT_HOVER:
			_play_tone(260.0, 620.0, 0.26, 0.24 * gain)
		GameConfig.PowerType.PUNCH_LOCK:
			_play_arpeggio([420.0, 280.0], 0.07, 0.12, 0.26 * gain)
		GameConfig.PowerType.GIANT_GLOVE:
			_play_tone(140.0, 320.0, 0.26, 0.30 * gain)
		GameConfig.PowerType.SPIN_360:
			_play_arpeggio([440.0, 587.33, 740.0], 0.04, 0.10, 0.24 * gain)
		GameConfig.PowerType.IRON_SHIELD:
			_play_arpeggio([520.0, 780.0], 0.05, 0.14, 0.26 * gain)
		GameConfig.PowerType.BULLDOZER:
			_play_tone(110.0, 165.0, 0.28, 0.30 * gain)
		GameConfig.PowerType.DRONE_PUNCH:
			_play_arpeggio([660.0, 880.0, 660.0], 0.045, 0.08, 0.22 * gain)
		GameConfig.PowerType.MACHINE_GUN:
			_play_arpeggio([360.0, 480.0, 640.0], 0.035, 0.07, 0.24 * gain)
		_:
			play_pickup(gain)


func play_gun_shot(gain: float = GAIN_PLAYER) -> void:
	if gain <= 0.005 or GameConfig.muted or DisplayServer.get_name() == "headless":
		return
	if not is_instance_valid(_mg_player):
		var clip := load(MG_SFX_PATH) as AudioStream
		if clip == null:
			_play_noise(0.055, 0.20 * gain)
			_play_tone(520.0, 140.0, 0.06, 0.18 * gain)
			return
		if clip.get_length() > 0.1:
			_mg_clip_len = clip.get_length()
		_mg_player = AudioStreamPlayer.new()
		_mg_player.stream = clip
		_mg_player.volume_db = -80.0
		add_child(_mg_player)
	_mg_hold_timer = 0.22
	if gain >= _mg_target_gain or _mg_high_timer <= 0.0:
		_mg_target_gain = gain
		_mg_high_timer = 0.16
	_mg_player.volume_db = linear_to_db(maxf(0.02, 0.72 * _mg_target_gain))
	if not _mg_player.playing or _mg_player.get_playback_position() >= _mg_clip_len - 0.12:
		_mg_player.play(0.0)


func play_explosion(gain: float = GAIN_PLAYER) -> void:
	if gain <= 0.005:
		return
	_play_noise(0.24, 0.34 * gain)
	_play_tone(125.0, 36.0, 0.32, 0.34 * gain)


func play_pit_fall(gain: float = GAIN_ARENA) -> void:
	if gain <= 0.005:
		return
	_play_tone(480.0, 75.0, 0.42, 0.30 * gain)


func play_ko(streak: int = 1, gain: float = GAIN_FULL, is_player_event: bool = true) -> void:
	var _unused := streak
	if gain <= 0.005:
		return
	play_car_crash(gain, true, is_player_event)


func play_smash_happy(streak: int = 1, gain: float = GAIN_PLAYER) -> void:
	if gain <= 0.005:
		return
	if streak >= 3:
		_play_arpeggio([587.33, 739.99, 880.0, 1174.66, 1479.98], 0.045, 0.16, 0.18 * gain)
	else:
		_play_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.05, 0.15, 0.16 * gain)


func play_ko_sad(gain: float = GAIN_PLAYER) -> void:
	if gain <= 0.005:
		return
	_play_arpeggio([311.13, 277.18, 220.0], 0.11, 0.24, 0.14 * gain)


func play_victory(gain: float = GAIN_PLAYER) -> void:
	if gain <= 0.005:
		return
	_play_arpeggio([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.08, 0.18, 0.28 * gain)


func play_victory_fanfare(gain: float = GAIN_PLAYER) -> void:
	if gain <= 0.005 or GameConfig.muted or _players.is_empty():
		return
	var asset_path := "res://assets/victory/audio/victory_fanfare.wav"
	if ResourceLoader.exists(asset_path, "AudioStream"):
		var s := load(asset_path) as AudioStream
		if s != null:
			_dispatch_stream(s, linear_to_db(clampf(0.75 * gain, 0.02, 1.0)))
			return
	_play_arpeggio([523.25, 659.25, 783.99, 1046.5, 1318.5, 1567.98], 0.09, 0.28, 0.30 * gain)


func play_crowd_cheer(gain: float = 0.65) -> void:
	if gain <= 0.005 or GameConfig.muted or _players.is_empty():
		return
	var key := "crowd_cheer"
	if not _wav_cache.has(key):
		var dur := 1.45
		var count := int(SAMPLE_RATE * dur)
		var data := PackedByteArray()
		data.resize(count * 2)
		var smooth := 0.0
		for i in count:
			var t := float(i) / float(count)
			var env := sin(minf(1.0, t * 4.5) * PI * 0.5) * pow(maxf(0.0, 1.0 - t), 0.85)
			var raw := randf_range(-1.0, 1.0)
			smooth = lerpf(smooth, raw, 0.22)
			var crowd := (smooth * 0.72 + raw * 0.28 + sin(t * 28.0) * 0.10 * smooth) * env * 0.35
			var sample := clampi(int(crowd * 32767.0), -32768, 32767)
			data[i * 2] = sample & 0xFF
			data[i * 2 + 1] = (sample >> 8) & 0xFF
		_wav_cache[key] = _make_wav(data)
	_dispatch_stream(_wav_cache[key], linear_to_db(clampf(0.28 * gain / 0.35, 0.001, 2.0)))


func play_firework_burst(gain: float = 0.72) -> void:
	if gain <= 0.005 or GameConfig.muted or _players.is_empty():
		return
	_play_tone(320.0, 1180.0, 0.16, 0.14 * gain)
	_play_noise(0.32, 0.32 * gain)


func play_glove_extend(gain: float = GAIN_PLAYER) -> void:
	if gain <= 0.005:
		return
	_play_arpeggio([240.0, 390.0, 560.0], 0.025, 0.08, 0.22 * gain)


func play_punch_whoosh(is_big: bool = true, gain: float = GAIN_PLAYER) -> void:
	if gain <= 0.005:
		return
	play_punch(is_big, gain)
	_play_noise(0.11 if is_big else 0.07, 0.18 * gain)


func play_car_land(gain: float = GAIN_PLAYER) -> void:
	if gain <= 0.005:
		return
	_play_tone(135.0, 44.0, 0.18, 0.32 * gain)
	_play_noise(0.08, 0.16 * gain)


func play_engine_rev(gain: float = GAIN_PLAYER) -> void:
	if gain <= 0.005 or GameConfig.muted or _players.is_empty():
		return
	var key := "engine_rev"
	if not _wav_cache.has(key):
		var dur := 0.85
		var count := int(SAMPLE_RATE * dur)
		var data := PackedByteArray()
		data.resize(count * 2)
		var phase := 0.0
		for i in count:
			var t := float(i) / float(count)
			var f := lerpf(85.0, 235.0, sin(t * PI * 0.72))
			phase += TAU * f / float(SAMPLE_RATE)
			var env := sin(minf(1.0, t * 5.0) * PI * 0.5) * (1.0 - t * 0.65) * 0.40
			var wave_val := (sin(phase) * 0.65 + sin(phase * 2.0) * 0.28 + sin(phase * 3.0) * 0.15) * env
			var sample := clampi(int(wave_val * 32767.0), -32768, 32767)
			data[i * 2] = sample & 0xFF
			data[i * 2 + 1] = (sample >> 8) & 0xFF
		_wav_cache[key] = _make_wav(data)
	_dispatch_stream(_wav_cache[key], linear_to_db(clampf(0.26 * gain / 0.40, 0.001, 2.0)))


func play_reward_chime(gain: float = GAIN_PLAYER) -> void:
	if gain <= 0.005:
		return
	_play_arpeggio([659.25, 880.0, 1174.66, 1567.98], 0.055, 0.18, 0.25 * gain)


func _play_arpeggio(freqs: Array, step_gap: float, note_dur: float, vol: float) -> void:
	if GameConfig.muted or _players.is_empty() or vol <= 0.001:
		return
	var key := "arp_%s_%.3f_%.3f" % [str(freqs), step_gap, note_dur]
	if not _wav_cache.has(key):
		var total_dur := step_gap * float(maxi(0, freqs.size() - 1)) + note_dur
		var count := int(SAMPLE_RATE * total_dur)
		var data := PackedByteArray()
		data.resize(count * 2)
		var accum := PackedFloat32Array()
		accum.resize(count)

		for n in freqs.size():
			var start_i := int(n * step_gap * SAMPLE_RATE)
			var note_len := int(note_dur * SAMPLE_RATE)
			var f := float(freqs[n])
			var phase := 0.0
			for j in note_len:
				var idx := start_i + j
				if idx >= count:
					break
				var t := float(j) / float(note_len)
				phase += TAU * f / float(SAMPLE_RATE)
				accum[idx] += sin(phase) * (1.0 - t) * 0.40

		for i in count:
			var sample := clampi(int(accum[i] * 32767.0), -32768, 32767)
			data[i * 2] = sample & 0xFF
			data[i * 2 + 1] = (sample >> 8) & 0xFF
		_wav_cache[key] = _make_wav(data)
	_dispatch_stream(_wav_cache[key], linear_to_db(clampf(vol / 0.40, 0.001, 2.0)))


func _play_noise(dur: float, vol: float) -> void:
	if GameConfig.muted or _players.is_empty() or vol <= 0.001:
		return
	var key := "noise_%.3f" % dur
	if not _wav_cache.has(key):
		var count := int(SAMPLE_RATE * dur)
		var data := PackedByteArray()
		data.resize(count * 2)
		for i in count:
			var t := float(i) / float(count)
			var env := (1.0 - t) * (1.0 - t)
			var sample := clampi(int(randf_range(-1.0, 1.0) * env * 32767.0), -32768, 32767)
			data[i * 2] = sample & 0xFF
			data[i * 2 + 1] = (sample >> 8) & 0xFF
		_wav_cache[key] = _make_wav(data)
	_dispatch_stream(_wav_cache[key], linear_to_db(clampf(vol, 0.001, 1.0)))


func _play_tone(freq_start: float, freq_end: float, dur: float, vol: float) -> void:
	if GameConfig.muted or _players.is_empty() or vol <= 0.001:
		return
	var key := "tone_%.1f_%.1f_%.3f" % [freq_start, freq_end, dur]
	if not _wav_cache.has(key):
		var count := int(SAMPLE_RATE * dur)
		var data := PackedByteArray()
		data.resize(count * 2)
		var phase := 0.0
		for i in count:
			var t := float(i) / float(count)
			var f := lerpf(freq_start, freq_end, t)
			phase += TAU * f / float(SAMPLE_RATE)
			var env := 1.0 - t
			var sample := clampi(int(sin(phase) * env * 32767.0), -32768, 32767)
			data[i * 2] = sample & 0xFF
			data[i * 2 + 1] = (sample >> 8) & 0xFF
		_wav_cache[key] = _make_wav(data)
	_dispatch_stream(_wav_cache[key], linear_to_db(clampf(vol, 0.001, 1.0)))


func _make_wav(data: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = data
	return wav


func _dispatch_stream(stream: AudioStream, db_vol: float = 0.0) -> void:
	if _players.is_empty() or stream == null:
		return
	var p: AudioStreamPlayer = _players[_next_idx]
	_next_idx = (_next_idx + 1) % _players.size()
	p.volume_db = db_vol
	p.stream = stream
	p.play()


# Recorded driving mix and continuous background music. All levels in dB.
const MOTOR_DB := -14.0 # engine loudness: lower number = quieter
const ENGINE_CUTOFF_HZ := 3500.0 # lower = softer, higher = sharper
const GEARS := 4
var _gear := 0
const TYRES_DB := -17.0
const BG_MUSIC_DB := -27.0
const DRIVE_LOOPS := [
	"res://audio/drive/engine_low.wav",
	"res://audio/drive/engine_mid.wav",
	"res://audio/drive/engine_high.wav",
	"res://audio/drive/skid.ogg",
]
const BG_MUSIC_PATH := "res://audio/drive/roadway.ogg"
var _drive: Array[AudioStreamPlayer] = []
var _bg_player: AudioStreamPlayer = null
var _rev := 0.0


func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var scene := get_tree().current_scene
	_mix_bg_music(delta)
	_mix_drive(scene, delta)
	_mix_mg(scene, delta)
	if is_instance_valid(_cd_player) and _cd_player.playing:
		var in_match := is_instance_valid(scene) and scene.scene_file_path == "res://scenes/Match3D.tscn"
		var match_paused := in_match and not bool(scene.get("playing"))
		if GameConfig.muted or not in_match or match_paused:
			_cd_player.stop()


func _mix_mg(scene: Node, delta: float) -> void:
	if _mg_hold_timer > 0.0:
		_mg_hold_timer = maxf(0.0, _mg_hold_timer - delta)
	if _mg_high_timer > 0.0:
		_mg_high_timer = maxf(0.0, _mg_high_timer - delta)
	var in_match := is_instance_valid(scene) and scene.scene_file_path == "res://scenes/Match3D.tscn"
	var match_paused := in_match and not bool(scene.get("playing"))
	if GameConfig.muted or match_paused or _mg_hold_timer <= 0.0:
		_mg_target_gain = 0.0
		_mg_high_timer = 0.0
		if is_instance_valid(_mg_player) and _mg_player.playing:
			_mg_player.stop()
		return
	if is_instance_valid(_mg_player):
		_mg_player.volume_db = linear_to_db(maxf(0.02, 0.72 * maxf(_mg_target_gain, 0.06)))


func _configure_loop_stream(stream: AudioStream) -> void:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		if wav.loop_end <= 0:
			wav.loop_begin = 0
			# From the length, so it is also right for compressed imports.
			wav.loop_end = int(round(wav.get_length() * wav.mix_rate))


func _mix_bg_music(delta: float) -> void:
	if GameConfig.muted:
		if is_instance_valid(_bg_player):
			if _bg_player.playing:
				_bg_player.stop()
			_bg_player.volume_db = -80.0
		return
	if not is_instance_valid(_bg_player):
		var clip := load(BG_MUSIC_PATH) as AudioStream
		if clip == null:
			return
		_configure_loop_stream(clip)
		_bg_player = AudioStreamPlayer.new()
		_bg_player.stream = clip
		_bg_player.pitch_scale = 1.0
		_bg_player.volume_db = -80.0
		add_child(_bg_player)
	_fade_player(_bg_player, db_to_linear(BG_MUSIC_DB), delta, 2.5)


func _compute_drive_mix(kart: Node, delta: float) -> Dictionary:
	var motor := 0.0
	var scrub := 0.0
	var rev_target := 0.0
	if is_instance_valid(kart) and kart.is_alive and not kart.is_falling:
		var speed_norm := clampf(absf(float(kart.speed)) / 32.26, 0.0, 1.0)
		var throttle := float(kart.throttle_input)
		var boosting := float(kart.boost_timer) > 0.0
		var accel_drive := clampf((throttle - 1.05) / 0.40, 0.0, 1.0)
		if not GameConfig.auto_accelerate and throttle > 0.1:
			accel_drive = maxf(accel_drive, clampf(throttle, 0.0, 1.0))
		if boosting:
			accel_drive = 1.0
		# Virtual gearbox: revs climb in each gear and dip on the shift.
		if speed_norm * GEARS > _gear + 1.08 and _gear < GEARS - 1:
			_gear += 1
		elif speed_norm * GEARS < _gear - 0.2 and _gear > 0:
			_gear -= 1
		var in_gear := clampf(speed_norm * GEARS - _gear, 0.0, 1.0)
		rev_target = 0.08
		if speed_norm > 0.03:
			rev_target = clampf(0.18 + 0.52 * in_gear + 0.07 * _gear + 0.10 * accel_drive, 0.0, 1.0)
		if boosting:
			rev_target = minf(rev_target + 0.14, 1.0)
		var motor_gain := 0.25 + 0.30 * speed_norm + 0.45 * accel_drive + (0.10 if boosting else 0.0)
		if throttle < -0.1:
			rev_target = clampf(speed_norm * 0.55 + 0.12, 0.0, 0.65)
			motor_gain = 0.28 + 0.28 * speed_norm
		motor = db_to_linear(MOTOR_DB) * clampf(motor_gain, 0.0, 1.12)
		if kart.is_on_floor():
			scrub = smoothstep(0.20, 0.75, speed_norm) * smoothstep(0.28, 0.95, absf(float(kart._steer_visual)))
		elif speed_norm > 0.05:
			motor *= 0.58
	_rev = lerpf(_rev, rev_target, 1.0 - exp(-(6.0 if rev_target > _rev else 4.0) * delta))
	return {"motor": motor, "scrub": scrub, "rev": _rev}


func _mix_drive(scene: Node, delta: float) -> void:
	var in_match := is_instance_valid(scene) and scene.scene_file_path == "res://scenes/Match3D.tscn"
	if not in_match or GameConfig.muted:
		for p in _drive:
			if p.playing:
				p.stop()
			p.volume_db = -80.0
		_rev = 0.0
		return
	if not scene.get("playing"):
		for p in _drive:
			_fade_player(p, 0.0, delta, 5.0)
		_rev = 0.0
		return
	if _drive.is_empty():
		for path in DRIVE_LOOPS:
			var clip := load(path) as AudioStream
			if clip == null:
				continue
			_configure_loop_stream(clip)
			var player := AudioStreamPlayer.new()
			player.stream = clip
			player.volume_db = -80.0
			if path != DRIVE_LOOPS[3]:
				player.bus = _engine_bus()
			add_child(player)
			_drive.append(player)
	if _drive.size() < 4:
		return
	var mix := _compute_drive_mix(scene.get("player_kart"), delta)
	var motor: float = float(mix["motor"])
	var scrub: float = float(mix["scrub"])
	# Equal-power fades across Porsche 911 loops, pitched to matching RPM fundamentals.
	var first := smoothstep(0.26, 0.54, _rev) * PI * 0.5
	var second := smoothstep(0.58, 0.86, _rev) * PI * 0.5
	var hz := 90.0 + 170.0 * _rev # wider sweep than before
	_drive[0].pitch_scale = clampf(hz / 120.0, 0.7, 1.45)
	_drive[1].pitch_scale = clampf(hz / 180.0, 0.7, 1.45)
	_drive[2].pitch_scale = clampf(hz / 240.0, 0.7, 1.45)
	_drive[3].pitch_scale = 0.86 + _rev * 0.18
	_fade_player(_drive[0], motor * maxf(0.0, cos(first)), delta, 18.0)
	_fade_player(_drive[1], motor * maxf(0.0, sin(first) * cos(second)), delta, 18.0)
	_fade_player(_drive[2], motor * sin(second), delta, 18.0)
	_fade_player(_drive[3], scrub * db_to_linear(TYRES_DB), delta, 14.0)


# A separate audio bus that trims the harsh high frequencies off the engine.
func _engine_bus() -> StringName:
	if AudioServer.get_bus_index("Engine") == -1:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, "Engine")
		var low_pass := AudioEffectLowPassFilter.new()
		low_pass.cutoff_hz = ENGINE_CUTOFF_HZ
		AudioServer.add_bus_effect(i, low_pass)
	return &"Engine"


func _fade_player(p: AudioStreamPlayer, target: float, dt: float, rate: float) -> void:
	if not is_instance_valid(p):
		return
	var level := lerpf(db_to_linear(p.volume_db), target, 1.0 - exp(-rate * dt))
	if level < 0.0004 and target < 0.0004:
		if p.playing:
			p.stop()
		p.volume_db = -80.0
		return
	p.volume_db = linear_to_db(maxf(level, 0.0001))
	if not p.playing:
		p.play()
