extends CanvasLayer
## Landscape Dual-Thumb HUD for Punch Arena 3D with 12-Gate Radar,
## Top-4 Leaderboard, Countdown/Callouts, Active Buffs, and Match Results overlay.

const SKIN := preload("res://scripts/gameplay_hud_skin.gd")
const GIFT_TEXTURES := preload("res://scripts/match_dropdown_skin.gd").GIFT_TEXTURES

signal exit_requested
signal replay_requested
signal camera_cycle_requested
@warning_ignore("unused_signal")
signal use_power_requested
signal spectate_prev_requested
signal spectate_next_requested

var player: Kart3D = null
var arena: Arena3D = null

var steer_vector := Vector2.ZERO
var reverse_held := false
var punch_held := false

var _joy_touch_id := -1
var _joy_rest_center := Vector2(145.0, 565.0)
var _joy_center := Vector2(145.0, 565.0)
var _joy_knob := Vector2(145.0, 565.0)
var _left_center := Vector2(96.0, 592.0)
var _right_center := Vector2(228.0, 592.0)
var _rev_center := Vector2(162.0, 482.0)
var _punch_center := Vector2(1135.0, 560.0)
var _power_center := Vector2(965.0, 600.0)

var _controls_layer: TouchOverlay
var _radar: RadarView
var _timer_lbl: Label
var _stats_lbl: Label
var _power_bar: ProgressBar
var _power_bar_lbl: Label
var _debuff_lbl: Label
var _speed_panel: Panel
var _speed_lbl: Label
var _health_bar: ProgressBar
var _health_lbl: Label
var _bridge_lbl: Label
var _feed_vbox: VBoxContainer
var _lb_vbox: VBoxContainer
var _callout_lbl: Label
var _callout_ttl := 0.0
var _power_toast: Panel
var _power_toast_bar: ColorRect
var _power_toast_icon: TextureRect
var _power_toast_tag: Label
var _power_toast_name: Label
var _power_toast_ttl := 0.0
var _power_toast_tween: Tween = null
var _results_panel: Control
var _results_text: Label
var _rewards_lbl: Label
var _again_btn: Button
var _snd_btn: Button
var _cam_btn: Button
var _standings_lbl: Label
var _player_marker: PlayerMarker
var _hit_overlay: HitFeedbackOverlay
var _hit_flash_alpha := 0.0
var _hit_flash_color := Color("#facc15")
var _hit_outgoing := true
var _hit_is_mega := false
var _test_power_cursor := -1
var _vis_gen := 0
var _is_spectating := false
var _is_respawning := false
var _respawn_eta := 0.0
var _spectate_target: Kart3D = null
var _spectator_bar: Panel
var _spec_title_lbl: Label
var _spec_target_lbl: Label
var _spec_prev_btn: Button
var _spec_next_btn: Button
var _spec_exit_btn: Button
var _ko_banner: Panel
var _ko_banner_fx: SmashBannerFX
var _ko_banner_top: Label
var _ko_banner_main: Label
var _ko_banner_sub: Label
var _ko_banner_bar: ColorRect
var _ko_banner_ttl := 0.0
var _ko_banner_tween: Tween = null
var _prev_spd := -1
var _prev_hp := -1
var _prev_hp_tier := -1
var _prev_zone := -1
var _prev_power_type := -999
var _prev_power_txt := ""
var _prev_power_val := -1.0
var _prev_debuff_txt := ""
var _prev_cam := -1
var _prev_auto_drive := true
var _prev_controls_sig := ""
var _prev_marker_sig := ""
var _prev_hud_key := ""
var _radar_timer := 0.0


func _ready() -> void:
	_build_ui()
	get_viewport().size_changed.connect(_reposition_controls)
	_reposition_controls()


func bind_match(p_player: Kart3D, p_arena: Arena3D) -> void:
	player = p_player
	arena = p_arena
	_reposition_controls()
	steer_vector = Vector2.ZERO
	reverse_held = false
	punch_held = false
	_joy_touch_id = -1
	_joy_center = _joy_rest_center
	_joy_knob = _joy_center
	_is_spectating = false
	_is_respawning = false
	_respawn_eta = 0.0
	_spectate_target = null
	if is_instance_valid(_spectator_bar):
		_spectator_bar.visible = false
	if is_instance_valid(_controls_layer):
		_controls_layer.reset_touches()
		_controls_layer.visible = true
		_controls_layer.modulate.a = 1.0
	if is_instance_valid(_radar):
		_radar.arena = p_arena
		_radar.player = p_player
		_radar.spectate_target = null
		_radar.queue_redraw()
	_prev_spd = -1
	_prev_hp = -1
	_prev_hp_tier = -1
	_prev_zone = -1
	_prev_power_type = -999
	_prev_power_txt = ""
	_prev_power_val = -1.0
	_prev_debuff_txt = ""
	_prev_cam = -1
	_prev_auto_drive = GameConfig.auto_accelerate
	_prev_controls_sig = ""
	_prev_marker_sig = ""
	_prev_hud_key = ""
	_radar_timer = 0.0
	if is_instance_valid(_controls_layer):
		_controls_layer.queue_redraw()
	if is_instance_valid(_player_marker):
		_player_marker.queue_redraw()


func _reposition_controls() -> void:
	if not is_instance_valid(_controls_layer):
		return
	var vp := get_viewport().get_visible_rect().size
	_joy_rest_center = Vector2(160.0, vp.y - 160.0)
	if _joy_touch_id == -1:
		_joy_center = _joy_rest_center
		_joy_knob = _joy_center
	if GameConfig.auto_accelerate:
		_left_center = Vector2(96.0, vp.y - 128.0)
		_right_center = Vector2(228.0, vp.y - 128.0)
		_rev_center = Vector2(162.0, vp.y - 238.0)
	else:
		_left_center = Vector2(96.0, vp.y - 128.0)
		_right_center = Vector2(228.0, vp.y - 128.0)
		_rev_center = Vector2(342.0, vp.y - 92.0)
	_punch_center = Vector2(vp.x - 165.0, vp.y - 160.0)
	_power_center = Vector2(vp.x - 365.0, vp.y - 112.0)
	_controls_layer.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_C:
			camera_cycle_requested.emit()
		elif kc == KEY_M:
			GameConfig.muted = not GameConfig.muted
			GameConfig.save_progress()
			if is_instance_valid(_snd_btn):
				_snd_btn.text = "MUTE" if GameConfig.muted else "SND"
		elif kc == KEY_T:
			_test_next_power()
		elif _is_spectating and not (is_instance_valid(_results_panel) and _results_panel.visible):
			if kc == KEY_LEFT or kc == KEY_A or kc == KEY_Q:
				spectate_prev_requested.emit()
			elif kc == KEY_RIGHT or kc == KEY_D or kc == KEY_E:
				spectate_next_requested.emit()


func _test_next_power() -> void:
	if LanManager.is_online():
		return
	if is_instance_valid(player) and player.input_enabled and not player.is_falling:
		_test_power_cursor = (_test_power_cursor + 1) % GameConfig.POWER_ORDER.size()
		player.held_power = GameConfig.POWER_ORDER[_test_power_cursor]
		show_power_collected(player.held_power)


func _process(delta: float) -> void:
	if _hit_flash_alpha > 0.0:
		_hit_flash_alpha = maxf(0.0, _hit_flash_alpha - delta * 3.4)
		if is_instance_valid(_hit_overlay):
			_hit_overlay.queue_redraw()
	if _callout_ttl > 0.0:
		_callout_ttl -= delta
		if is_instance_valid(_callout_lbl):
			_callout_lbl.scale = _callout_lbl.scale.lerp(Vector2.ONE, minf(delta * 14.0, 1.0))
			if _callout_ttl <= 0.0:
				_callout_lbl.visible = false
	if _ko_banner_ttl > 0.0:
		_ko_banner_ttl -= delta
		if is_instance_valid(_ko_banner_fx):
			_ko_banner_fx.anim_time += delta
			_ko_banner_fx.queue_redraw()
		if is_instance_valid(_ko_banner) and _ko_banner_ttl < 0.35 and (_ko_banner_tween == null or not _ko_banner_tween.is_running()):
			_ko_banner.modulate.a = clampf(_ko_banner_ttl / 0.35, 0.0, 1.0)
		if _ko_banner_ttl <= 0.0 and is_instance_valid(_ko_banner):
			_ko_banner.visible = false
	if _power_toast_ttl > 0.0 and is_instance_valid(_power_toast):
		_power_toast_ttl -= delta
		var base_top := 134.0 if (is_instance_valid(_power_bar) and _power_bar.visible) else 104.0
		_power_toast.offset_top = base_top
		_power_toast.offset_bottom = base_top + 62.0
		if _power_toast_ttl < 0.35 and (_power_toast_tween == null or not _power_toast_tween.is_running()):
			_power_toast.modulate.a = clampf(_power_toast_ttl / 0.35, 0.0, 1.0)
		if _power_toast_ttl <= 0.0:
			_power_toast.visible = false

	_radar_timer += delta
	if _radar_timer >= 0.085:
		_radar_timer = 0.0
		if is_instance_valid(_radar):
			_radar.queue_redraw()

	if is_instance_valid(player) and player.is_alive and not player.is_falling:
		if steer_vector.length_squared() > 0.01:
			player.steer_input = steer_vector
		else:
			player.steer_input = Vector2.ZERO

		player.touch_reverse = reverse_held
		player.touch_punch = punch_held

		var raw_spd := maxf(absf(player.speed), player.velocity.length() if player.knockback_vel.length() > 10.0 else 0.0)
		var spd := int(raw_spd * 3.1)
		if spd != _prev_spd:
			_prev_spd = spd
			_speed_lbl.text = "%d KM/H" % spd
		var hp_ratio := clampf(player.hp / maxf(1.0, player.max_hp), 0.0, 1.0)
		var hp_val: float = hp_ratio * 100.0
		var hp_int := int(hp_val)
		var hp_tier := _hp_tier(hp_ratio)
		if hp_int != _prev_hp or hp_tier != _prev_hp_tier:
			_prev_hp = hp_int
			_prev_hp_tier = hp_tier
			_health_bar.value = hp_val
			_health_lbl.text = "%d%%" % hp_int
			var hp_fill := _health_bar.get_theme_stylebox("fill") as StyleBoxFlat
			hp_fill.bg_color = _hp_tier_color(hp_ratio)
		var zone := 2 if player.has_power(GameConfig.PowerType.PIT_HOVER) else (1 if player.global_position.y > 2.2 else 0)
		if zone != _prev_zone:
			_prev_zone = zone
			if zone == 2:
				_bridge_lbl.text = "HOVERING (PIT SAFE)"
				_bridge_lbl.add_theme_color_override("font_color", Color("#34d399"))
			elif zone == 1:
				var aid_hud := String(GameConfig.ARENAS[GameConfig.arena_index].get("id", "")) if (GameConfig.arena_index >= 0 and GameConfig.arena_index < GameConfig.ARENAS.size()) else ""
				_bridge_lbl.text = "AIRBORNE" if (aid_hud == "desert" or aid_hud == "graveyard") else "ON OVERPASS BRIDGE"
				_bridge_lbl.add_theme_color_override("font_color", Color("#facc15"))
			else:
				_bridge_lbl.text = "ARENA FLOOR"
				_bridge_lbl.add_theme_color_override("font_color", Color("#38bdf8"))

		if player.active_power != GameConfig.PowerType.NONE:
			if not _power_bar.visible:
				_power_bar.visible = true
			var p_val := (player.power_timer / GameConfig.POWER_DURATION) * 100.0
			if absf(p_val - _prev_power_val) >= 0.4:
				_prev_power_val = p_val
				_power_bar.value = p_val
			var p_txt := "%s %s (%.1fs)" % [GameConfig.get_power_icon(player.active_power), GameConfig.get_power_name(player.active_power), player.power_timer]
			if p_txt != _prev_power_txt:
				_prev_power_txt = p_txt
				_power_bar_lbl.text = p_txt
			if player.active_power != _prev_power_type:
				_prev_power_type = player.active_power
				var pcol := GameConfig.get_power_color(player.active_power)
				var pfill := _power_bar.get_theme_stylebox("fill") as StyleBoxFlat
				if pfill != null:
					pfill.bg_color = pcol.darkened(0.32)
					pfill.border_color = pcol.lightened(0.25)
				var pbg := _power_bar.get_theme_stylebox("background") as StyleBoxFlat
				if pbg != null:
					pbg.border_color = pcol
					pbg.shadow_color = Color(pcol.r, pcol.g, pcol.b, 0.35)
		else:
			if _power_bar.visible:
				_power_bar.visible = false
				_prev_power_type = -999
				_prev_power_txt = ""
				_prev_power_val = -1.0

		var status_parts: Array[String] = []
		if player.tyre_jam_timer > 0.0:
			status_parts.append("🧊 TIRE JAM %.1fs" % player.tyre_jam_timer)
		if player.punch_lock_timer > 0.0:
			status_parts.append("🔒 PUNCH BLOCKED %.1fs" % player.punch_lock_timer)
		if player.streak >= 2:
			status_parts.append("🔥 %dx ON FIRE!" % player.streak)
		if player.buff_timers.size() > 1:
			for p in player.buff_timers:
				if p != player.active_power:
					status_parts.append("%s %.0fs" % [GameConfig.get_power_name(p), player.buff_timers[p]])
					if status_parts.size() >= 3:
						break
		var debuff_txt := "   •   ".join(status_parts)
		if debuff_txt != _prev_debuff_txt:
			_prev_debuff_txt = debuff_txt
			_debuff_lbl.visible = not status_parts.is_empty()
			if _debuff_lbl.visible:
				_debuff_lbl.text = debuff_txt
	elif _is_spectating:
		_power_bar.visible = false
		_debuff_lbl.visible = false
		if is_instance_valid(_spectate_target):
			var spd_s := int(absf(_spectate_target.speed) * 3.1)
			_speed_lbl.text = "%d KM/H" % spd_s
			var sp_ratio := clampf(_spectate_target.hp / maxf(1.0, _spectate_target.max_hp), 0.0, 1.0)
			_health_bar.value = sp_ratio * 100.0
			_health_lbl.text = "%d%%" % int(_health_bar.value)
			var hp_fill_s := _health_bar.get_theme_stylebox("fill") as StyleBoxFlat
			hp_fill_s.bg_color = _hp_tier_color(sp_ratio)
			_bridge_lbl.text = "CAM: " + _spectate_target.kart_name.to_upper()
			_bridge_lbl.add_theme_color_override("font_color", Color("#22d3ee"))
		else:
			_speed_lbl.text = "LIVE"
			_health_bar.value = 0.0
			_health_lbl.text = "SPECTATING"
			_bridge_lbl.text = "ARENA CAMERA"
			_bridge_lbl.add_theme_color_override("font_color", Color("#38bdf8"))
	elif _is_respawning:
		_power_bar.visible = false
		_debuff_lbl.visible = false
		var eta_sec := ceili(maxf(0.0, _respawn_eta))
		_speed_lbl.text = "IN %ds" % eta_sec if _respawn_eta > 0.05 else "OUT"
		_health_bar.value = 0.0
		_health_lbl.text = "RESPAWNING IN %ds..." % eta_sec if _respawn_eta > 0.05 else "RESPAWNING..."
		_bridge_lbl.text = "RETURNING TO ARENA"
		_bridge_lbl.add_theme_color_override("font_color", Color("#fb923c"))

	if GameConfig.auto_accelerate != _prev_auto_drive:
		_prev_auto_drive = GameConfig.auto_accelerate
		steer_vector = Vector2.ZERO
		if is_instance_valid(_controls_layer):
			_controls_layer.reset_touches()
		_reposition_controls()
	if is_instance_valid(_controls_layer) and _controls_layer.visible:
		var has_gun := is_instance_valid(player) and player.has_power(GameConfig.PowerType.MACHINE_GUN)
		var has_spin := is_instance_valid(player) and player.has_power(GameConfig.PowerType.SPIN_360)
		var held_p := player.held_power if is_instance_valid(player) else 0
		var q_charge := int(roundf((player._punch_charge if is_instance_valid(player) else 0.0) * 20.0))
		var res_vis := is_instance_valid(_results_panel) and _results_panel.visible
		var jkx := int(roundf(_joy_knob.x * 0.5))
		var jky := int(roundf(_joy_knob.y * 0.5))
		var turn_s := int(signf(player.turn_axis)) if is_instance_valid(player) else 0
		var kb_rev := int(is_instance_valid(player) and player.reverse_held)
		var sig := "%d|%d|%d,%d|%d|%d|%d|%d|%d|%d|%d|%d|%d" % [int(GameConfig.auto_accelerate), _joy_touch_id, jkx, jky, int(roundf(steer_vector.x * 10.0)), turn_s, int(punch_held), int(reverse_held), kb_rev, held_p, int(has_gun), int(has_spin), q_charge + int(res_vis) * 100]
		if sig != _prev_controls_sig:
			_prev_controls_sig = sig
			_controls_layer.queue_redraw()
	if is_instance_valid(_player_marker) and _player_marker.visible:
		var cam := get_viewport().get_camera_3d()
		var p_valid := is_instance_valid(player) and player.is_alive and not player.is_falling
		var p_pos := (player.global_position * 2.0).round() if p_valid else Vector3.ZERO
		var c_pos := (cam.global_position * 2.0).round() if cam else Vector3.ZERO
		var c_fwd := (cam.global_basis.z * 12.0).round() if cam else Vector3.ZERO
		var m_spin := int(p_valid and player.has_power(GameConfig.PowerType.SPIN_360))
		var m_ext := int(roundf((player._glove_ext if p_valid else 0.0) * 10.0))
		var m_hp := int(roundf(clampf(player.hp, 0.0, player.max_hp))) if p_valid else 0
		var r_acc := 0
		var any_crit := false
		if is_instance_valid(arena):
			var karts_n: Node = arena.get_parent().get_node_or_null("Karts")
			if karts_n != null:
				for rk in karts_n.get_children():
					var k := rk as Kart3D
					if k != null and k != player and k.is_alive and not k.is_falling and not k.kart_name.is_empty():
						var rp: Vector3 = (k.global_position * 2.0).round()
						var rhp := int(roundf(clampf(k.hp, 0.0, k.max_hp)))
						r_acc += int(rp.x) * 3 + int(rp.z) * 7 + rhp * 13
						if k.hp / maxf(1.0, k.max_hp) <= 0.28:
							any_crit = true
		var crit_pulse := int(Time.get_ticks_msec() / 90) % 12 if any_crit else 0
		var m_sig := "%d|%s|%s|%s|%d|%d|%d|%d|%d" % [int(p_valid), str(p_pos), str(c_pos), str(c_fwd), m_spin, m_ext, m_hp, r_acc, crit_pulse]
		if m_sig != _prev_marker_sig:
			_prev_marker_sig = m_sig
			_player_marker.queue_redraw()
	if is_instance_valid(_cam_btn) and GameConfig.camera_style != _prev_cam:
		_prev_cam = GameConfig.camera_style
		_cam_btn.text = ["SMASH", "ACTION", "ISO"][GameConfig.camera_style]


func update_match_hud(time_val: float, alive: int, kos: int, frenzy: bool = false, total_karts: int = -1) -> void:
	var mins := int(floorf(time_val / 60.0))
	var secs := int(time_val) % 60
	var tot: int = total_karts if total_karts > 0 else (GameConfig.bot_count + 1)
	var key := "%02d:%02d|%d|%d|%d|%d" % [mins, secs, int(frenzy), alive, tot, kos]
	if key == _prev_hud_key:
		return
	_prev_hud_key = key
	_timer_lbl.text = "%02d:%02d" % [mins, secs]
	_timer_lbl.add_theme_color_override("font_color", Color("#fb923c") if frenzy else Color("#facc15"))
	_stats_lbl.text = "%s   •   ALIVE %d/%d   •   %d KOs" % [GameConfig.MODES[GameConfig.mode_index]["title"].to_upper(), alive, tot, kos]


func update_leaderboard(names: Array[String], kills: Array[int], paints: Array[int], local_idx: int = 0) -> void:
	if not is_instance_valid(_lb_vbox):
		return
	var indices: Array[int] = []
	for i in names.size():
		indices.append(i)
	indices.sort_custom(func(a: int, b: int) -> bool: return kills[a] > kills[b])
	var shown := mini(4, indices.size())
	while _lb_vbox.get_child_count() < shown:
		var nl := Label.new()
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		SKIN.label_style(nl)
		nl.add_theme_font_size_override("font_size", 15)
		_lb_vbox.add_child(nl)
	for r in _lb_vbox.get_child_count():
		var l := _lb_vbox.get_child(r) as Label
		if r >= shown:
			l.visible = false
			continue
		var idx: int = indices[r]
		l.visible = true
		l.text = "#%d %s  (%d)" % [r + 1, names[idx], kills[idx]]
		var col: Color = Color("#00e5ff") if idx == local_idx else GameConfig.PAINTS[paints[idx] % GameConfig.PAINTS.size()]["glow"]
		l.add_theme_color_override("font_color", col)


func show_countdown(txt: String) -> void:
	show_callout(txt, Color("#facc15") if txt != "FIGHT!" else Color("#34d399"), 0.85, 56)


func set_gameplay_visible(vis: bool, fade_dur: float = 0.35) -> void:
	_vis_gen += 1
	var my_gen := _vis_gen
	if vis:
		if is_instance_valid(_ko_banner):
			_ko_banner.visible = false
		_ko_banner_ttl = 0.0
	else:
		_is_spectating = false
		_is_respawning = false
		_spectate_target = null
		steer_vector = Vector2.ZERO
		reverse_held = false
		punch_held = false
		_joy_touch_id = -1
		_joy_center = _joy_rest_center
		_joy_knob = _joy_center
		if is_instance_valid(_controls_layer):
			_controls_layer.visible = false
		if is_instance_valid(_spectator_bar):
			_spectator_bar.visible = false
		if is_instance_valid(_player_marker):
			_player_marker.visible = false
		if is_instance_valid(_callout_lbl):
			_callout_lbl.visible = false
		if is_instance_valid(_ko_banner):
			_ko_banner.visible = false
		if is_instance_valid(_power_toast):
			_power_toast.visible = false
		_ko_banner_ttl = 0.0
		_callout_ttl = 0.0
		_power_toast_ttl = 0.0
	for child in get_children():
		if child == _results_panel or child == _spectator_bar or child == _ko_banner or child == _power_toast:
			continue
		if child is CanvasItem:
			var ci := child as CanvasItem
			if vis:
				if ci != _power_bar and ci != _debuff_lbl and ci != _callout_lbl and ci != _power_toast and ci != _speed_panel:
					ci.visible = true
				ci.modulate.a = 1.0
			else:
				if ci == _controls_layer or ci == _player_marker or ci == _callout_lbl or ci == _power_toast:
					continue
				if fade_dur > 0.01 and ci.visible:
					var ci_id := ci.get_instance_id()
					var tw := create_tween()
					tw.tween_property(ci, "modulate:a", 0.0, fade_dur)
					tw.tween_callback(func():
						if _vis_gen == my_gen and is_instance_id_valid(ci_id):
							var obj := instance_from_id(ci_id) as CanvasItem
							if is_instance_valid(obj):
								obj.visible = false
					)
				else:
					ci.visible = false
					ci.modulate.a = 0.0


func set_spectator_state(spectating: bool, respawning: bool, target: Kart3D, rank: int, alive_cnt: int, total_cnt: int, respawn_eta: float = 0.0) -> void:
	_is_spectating = spectating
	_is_respawning = respawning and not spectating
	_respawn_eta = respawn_eta if _is_respawning else 0.0
	_spectate_target = target
	if is_instance_valid(_radar):
		_radar.spectate_target = target if spectating else null
	if spectating:
		steer_vector = Vector2.ZERO
		reverse_held = false
		punch_held = false
		_joy_touch_id = -1
		_joy_center = _joy_rest_center
		_joy_knob = _joy_center
		if is_instance_valid(_controls_layer):
			_controls_layer.reset_touches()
			_controls_layer.visible = false
		if is_instance_valid(_spectator_bar):
			_spectator_bar.visible = true
			var safe_rank := maxi(2, rank)
			var safe_total := maxi(safe_rank, total_cnt)
			_spec_title_lbl.text = "YOU ARE OUT (#%d / %d)  •  %d ALIVE  •  SPECTATING" % [safe_rank, safe_total, alive_cnt]
			if is_instance_valid(target):
				_spec_target_lbl.text = "FOLLOWING: %s   •   %d KOs" % [target.kart_name.to_upper(), target.kills]
			else:
				_spec_target_lbl.text = "SWITCHING TO LIVE BATTLE..."
			var can_cycle := alive_cnt > 1
			_spec_prev_btn.disabled = not can_cycle
			_spec_next_btn.disabled = not can_cycle
	elif respawning:
		steer_vector = Vector2.ZERO
		reverse_held = false
		punch_held = false
		_joy_touch_id = -1
		_joy_center = _joy_rest_center
		_joy_knob = _joy_center
		if is_instance_valid(_spectator_bar):
			_spectator_bar.visible = false
		if is_instance_valid(_controls_layer):
			_controls_layer.reset_touches()
			_controls_layer.visible = true
			_controls_layer.modulate.a = 0.35
	else:
		if is_instance_valid(_spectator_bar):
			_spectator_bar.visible = false
		if is_instance_valid(_controls_layer) and _controls_layer.visible:
			_controls_layer.modulate.a = 1.0


func show_callout(txt: String, col: Color = Color("#facc15"), dur: float = 1.6, font_sz: int = 30) -> void:
	if not is_instance_valid(_callout_lbl):
		return
	_callout_lbl.text = txt
	_callout_lbl.add_theme_color_override("font_color", col)
	_callout_lbl.add_theme_font_size_override("font_size", font_sz)
	_callout_lbl.pivot_offset = _callout_lbl.size * 0.5
	_callout_lbl.scale = Vector2(1.32, 1.32)
	_callout_lbl.visible = true
	_callout_ttl = dur


func show_power_collected(p_type: int) -> void:
	if not is_instance_valid(_power_toast) or p_type == GameConfig.PowerType.NONE:
		return
	var info: Dictionary = GameConfig.POWERS.get(p_type, {})
	var p_col: Color = GameConfig.get_power_color(p_type)
	var full_name := String(info.get("name", GameConfig.get_power_name(p_type))).to_upper()
	if _power_toast_tween != null and _power_toast_tween.is_running():
		_power_toast_tween.kill()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.032, 0.088, 0.165, 0.94)
	st.border_color = p_col
	st.set_border_width_all(2)
	st.set_corner_radius_all(12)
	st.shadow_color = Color(p_col.r, p_col.g, p_col.b, 0.35)
	st.shadow_size = 12
	_power_toast.add_theme_stylebox_override("panel", st)
	_power_toast_bar.color = p_col
	_power_toast_icon.texture = GIFT_TEXTURES.get(p_type, GIFT_TEXTURES[GameConfig.PowerType.TRAP_CIRCLE])
	_power_toast_tag.text = "POWER COLLECTED  •  PRESS [E] OR TAP POWER"
	_power_toast_name.text = full_name
	_power_toast_name.add_theme_color_override("font_color", p_col.lightened(0.25))
	var base_top := 134.0 if (is_instance_valid(_power_bar) and _power_bar.visible) else 104.0
	_power_toast.offset_top = base_top
	_power_toast.offset_bottom = base_top + 62.0
	_power_toast.pivot_offset = Vector2(180.0, 31.0)
	_power_toast.scale = Vector2(0.74, 0.74)
	_power_toast.modulate.a = 0.0
	_power_toast.visible = true
	_power_toast_ttl = 2.6
	_power_toast_tween = create_tween().set_parallel(true)
	_power_toast_tween.tween_property(_power_toast, "modulate:a", 1.0, 0.18)
	_power_toast_tween.tween_property(_power_toast, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func show_smash_kill_banner(victim_name: String, streak_count: int, total_kills: int) -> void:
	if not is_instance_valid(_ko_banner):
		return
	if is_instance_valid(_callout_lbl):
		_callout_lbl.visible = false
		_callout_ttl = 0.0
	if _ko_banner_tween != null and _ko_banner_tween.is_running():
		_ko_banner_tween.kill()

	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.045, 0.125, 0.24, 0.94)
	st.border_color = Color("#facc15")
	st.set_border_width_all(3)
	st.set_corner_radius_all(14)
	st.shadow_color = Color(1.0, 0.78, 0.15, 0.45)
	st.shadow_size = 16
	_ko_banner.add_theme_stylebox_override("panel", st)
	_ko_banner_bar.color = Color("#22d3ee")

	var top_txt := "SMASH KO!  +1 KILL"
	if streak_count >= 4:
		top_txt = "UNSTOPPABLE!  %dX SMASH STREAK!" % streak_count
	elif streak_count == 3:
		top_txt = "TRIPLE SMASH!  ON FIRE!  +1 KILL"
	elif streak_count == 2:
		top_txt = "DOUBLE SMASH!  +1 KILL"
	_ko_banner_top.text = top_txt
	_ko_banner_top.add_theme_color_override("font_color", Color("#facc15"))

	var clean_v := victim_name.strip_edges().to_upper()
	if clean_v.is_empty():
		clean_v = "RIVAL"
	_ko_banner_main.text = "YOU SMASHED %s!" % clean_v
	_ko_banner_main.add_theme_color_override("font_color", Color("#ffffff"))

	_ko_banner_sub.text = "KILLS: %d   •   AWESOME SMASH!" % total_kills
	_ko_banner_sub.add_theme_color_override("font_color", Color("#67e8f9"))

	_ko_banner_fx.happy_mode = true
	_ko_banner_fx.anim_time = 0.0
	_ko_banner_fx.queue_redraw()

	_ko_banner.visible = true
	_ko_banner.pivot_offset = _ko_banner.size * 0.5
	_ko_banner.offset_top = -46
	_ko_banner.offset_bottom = 48
	_ko_banner.modulate.a = 0.0
	_ko_banner.scale = Vector2(0.52, 0.52)
	_ko_banner.rotation = -0.045
	_ko_banner_ttl = 2.4

	_ko_banner_tween = create_tween().set_parallel(true)
	_ko_banner_tween.tween_property(_ko_banner, "modulate:a", 1.0, 0.14)
	_ko_banner_tween.tween_property(_ko_banner, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_ko_banner_tween.tween_property(_ko_banner, "rotation", 0.0, 0.36).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func show_smashed_by_banner(killer_name: String, total_kills: int, is_survival: bool) -> void:
	if not is_instance_valid(_ko_banner):
		return
	if is_instance_valid(_callout_lbl):
		_callout_lbl.visible = false
		_callout_ttl = 0.0
	if _ko_banner_tween != null and _ko_banner_tween.is_running():
		_ko_banner_tween.kill()

	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.055, 0.085, 0.92)
	st.border_color = Color("#6e3b46")
	st.set_border_width_all(2)
	st.set_corner_radius_all(12)
	st.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	st.shadow_size = 10
	_ko_banner.add_theme_stylebox_override("panel", st)
	_ko_banner_bar.color = Color("#64748b")

	var clean_k := killer_name.strip_edges().to_upper()
	if clean_k.is_empty():
		_ko_banner_top.text = "FALLEN OUT..."
		_ko_banner_main.text = "YOU CRASHED OUT..."
	else:
		_ko_banner_top.text = "KNOCKED OUT..."
		_ko_banner_main.text = "%s SMASHED YOU..." % clean_k
	_ko_banner_top.add_theme_color_override("font_color", Color("#94a3b8"))
	_ko_banner_main.add_theme_color_override("font_color", Color("#d8b4bc"))

	var kill_txt := "KILLS: %d" % total_kills
	var state_txt := "SPECTATING OTHER CARS..." if is_survival else "RESPAWNING SHORTLY..."
	_ko_banner_sub.text = "%s   •   %s" % [kill_txt, state_txt]
	_ko_banner_sub.add_theme_color_override("font_color", Color("#94a3b8"))

	_ko_banner_fx.happy_mode = false
	_ko_banner_fx.anim_time = 0.0
	_ko_banner_fx.queue_redraw()

	_ko_banner.visible = true
	_ko_banner.pivot_offset = _ko_banner.size * 0.5
	_ko_banner.scale = Vector2.ONE
	_ko_banner.rotation = 0.0
	_ko_banner.offset_top = -62
	_ko_banner.offset_bottom = 32
	_ko_banner.modulate.a = 0.0
	_ko_banner_ttl = 2.4 if is_survival else 2.85

	_ko_banner_tween = create_tween().set_parallel(true)
	_ko_banner_tween.tween_property(_ko_banner, "modulate:a", 0.96, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_ko_banner_tween.tween_property(_ko_banner, "offset_top", -42.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_ko_banner_tween.tween_property(_ko_banner, "offset_bottom", 52.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func trigger_hit_feedback(is_outgoing: bool, is_mega: bool = false, is_blocked: bool = false) -> void:
	_hit_outgoing = is_outgoing
	_hit_is_mega = is_mega
	_hit_flash_alpha = 1.0
	if is_blocked:
		_hit_flash_color = Color("#38bdf8")
		show_callout("🛡️ BLOCKED!", Color("#38bdf8"), 0.85, 28)
	elif is_outgoing:
		_hit_flash_color = Color("#facc15") if is_mega else Color("#38bdf8")
	else:
		_hit_flash_color = Color("#ef4444")
		if is_mega:
			show_callout("⚠️ BIG HIT!", Color("#ef4444"), 0.75, 30)
	if is_instance_valid(_hit_overlay):
		_hit_overlay.queue_redraw()


func add_feed(msg: String) -> void:
	var l := Label.new()
	l.text = msg
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	SKIN.label_style(l, false)
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", Color("#f8fafc"))
	_feed_vbox.add_child(l)
	if _feed_vbox.get_child_count() > 3:
		_feed_vbox.get_child(0).queue_free()
	var tw := l.create_tween()
	tw.tween_interval(4.0)
	tw.tween_callback(l.queue_free)


func show_results(won: bool, rank: int, total: int, kos: int, names: Array[String], kills: Array[int], rewards: Dictionary = {}) -> void:
	_results_panel.visible = true
	if is_instance_valid(_again_btn):
		var is_client := LanManager.is_online() and not LanManager.is_host()
		_again_btn.disabled = is_client
		_again_btn.text = "WAIT FOR HOST" if is_client else "PLAY AGAIN"
	_results_text.text = "%s\nRank #%d / %d  •  KOs: %d" % ["VICTORY!" if won else "MATCH COMPLETE", rank, total, kos]
	if is_instance_valid(_rewards_lbl):
		var c_gain := int(rewards.get("coins_gained", 0))
		var b_coins := int(rewards.get("bonus_coins", 0))
		var x_gain := int(rewards.get("xp_gained", 0))
		var lv_gain := int(rewards.get("levels_gained", 0))
		var total_c := c_gain + b_coins
		var reward_str := "+%d COINS  •  +%d XP" % [total_c, x_gain]
		if lv_gain > 0:
			var unlocks: Array = rewards.get("unlocks", [])
			var unlock_str := "  (%s)" % ", ".join(unlocks) if not unlocks.is_empty() else ""
			reward_str += "\nLEVEL UP! LV %d -> LV %d (+%d Bonus Coins)%s" % [int(rewards.get("old_level", GameConfig.player_level - lv_gain)), int(rewards.get("new_level", GameConfig.player_level)), b_coins, unlock_str]
			_rewards_lbl.add_theme_color_override("font_color", Color("#facc15"))
		else:
			reward_str += "\nLV %d  •  %d / %d XP" % [GameConfig.player_level, GameConfig.player_xp, GameConfig.player_xp_max]
			_rewards_lbl.add_theme_color_override("font_color", Color("#34d399"))
		_rewards_lbl.text = reward_str
	var indices: Array[int] = []
	for i in names.size():
		indices.append(i)
	indices.sort_custom(func(a: int, b: int) -> bool: return kills[a] > kills[b] if kills[a] != kills[b] else a < b)
	var lines: Array[String] = ["KO LEADERBOARD"]
	for i in mini(6, indices.size()):
		var idx: int = indices[i]
		lines.append("%02d    %-18s   %d KOs" % [i + 1, names[idx], kills[idx]])
	_standings_lbl.text = "\n".join(lines)



func _build_ui() -> void:
	_radar = RadarView.new()
	_radar.name = "CombatRadar"
	_radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radar.position = Vector2(18, 18)
	_radar.size = Vector2(146, 146)
	add_child(_radar)

	var top_panel := Panel.new()
	top_panel.anchor_left = 0.5
	top_panel.anchor_right = 0.5
	top_panel.offset_left = -220
	top_panel.offset_right = 220
	top_panel.offset_top = 14
	top_panel.offset_bottom = 92
	top_panel.name = "MatchScoreboard"
	top_panel.add_theme_stylebox_override("panel", SKIN.panel(true))
	top_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_panel)

	_timer_lbl = Label.new()
	_timer_lbl.text = "03:00"
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_lbl.position = Vector2(0, 0)
	_timer_lbl.size = Vector2(440, 44)
	SKIN.label_style(_timer_lbl)
	_timer_lbl.add_theme_font_size_override("font_size", 36)
	_timer_lbl.add_theme_color_override("font_color", Color("#facc15"))
	top_panel.add_child(_timer_lbl)

	_stats_lbl = Label.new()
	_stats_lbl.text = "ALIVE: 12   |   KOs: 0"
	_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_lbl.position = Vector2(0, 46)
	_stats_lbl.size = Vector2(440, 26)
	SKIN.label_style(_stats_lbl)
	_stats_lbl.add_theme_font_size_override("font_size", 15)
	_stats_lbl.add_theme_color_override("font_color", SKIN.WHITE)
	top_panel.add_child(_stats_lbl)
	SKIN.caption(top_panel, "///", Rect2(14,8,68,34), SKIN.AMBER, 25)
	SKIN.caption(top_panel, "///", Rect2(358,8,68,34), SKIN.CYAN, 25)

	_power_bar = ProgressBar.new()
	_power_bar.anchor_left = 0.5
	_power_bar.anchor_right = 0.5
	_power_bar.offset_left = -165
	_power_bar.offset_right = 165
	_power_bar.offset_top = 100
	_power_bar.offset_bottom = 127
	_power_bar.max_value = 100.0
	_power_bar.show_percentage = false
	_power_bar.add_theme_stylebox_override("background", SKIN.panel())
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#126372")
	fill.set_corner_radius_all(6)
	fill.border_color = SKIN.CYAN
	fill.set_border_width_all(1)
	_power_bar.add_theme_stylebox_override("fill", fill)
	_power_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_power_bar.visible = false
	add_child(_power_bar)

	_power_bar_lbl = Label.new()
	_power_bar_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_power_bar_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SKIN.label_style(_power_bar_lbl)
	_power_bar_lbl.add_theme_font_size_override("font_size", 14)
	_power_bar.add_child(_power_bar_lbl)

	_debuff_lbl = Label.new()
	_debuff_lbl.anchor_left = 0.5
	_debuff_lbl.anchor_right = 0.5
	_debuff_lbl.offset_left = -220
	_debuff_lbl.offset_right = 220
	_debuff_lbl.offset_top = 134
	_debuff_lbl.offset_bottom = 158
	_debuff_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SKIN.label_style(_debuff_lbl)
	_debuff_lbl.add_theme_font_size_override("font_size", 14)
	_debuff_lbl.add_theme_color_override("font_color", Color("#b6dcf2"))
	_debuff_lbl.visible = false
	add_child(_debuff_lbl)

	# Top right buttons + leaderboard + kill feed
	var cam_btn := Button.new()
	_cam_btn = cam_btn
	cam_btn.text = "SMASH"
	cam_btn.anchor_left = 1.0
	cam_btn.anchor_right = 1.0
	cam_btn.offset_left = -270
	cam_btn.offset_right = -194
	cam_btn.offset_top = 16
	cam_btn.offset_bottom = 54
	cam_btn.pressed.connect(func(): camera_cycle_requested.emit())
	add_child(cam_btn)

	_snd_btn = Button.new()
	_snd_btn.text = "MUTE" if GameConfig.muted else "SND"
	_snd_btn.anchor_left = 1.0
	_snd_btn.anchor_right = 1.0
	_snd_btn.offset_left = -186
	_snd_btn.offset_right = -110
	_snd_btn.offset_top = 16
	_snd_btn.offset_bottom = 54
	_snd_btn.pressed.connect(func():
		GameConfig.muted = not GameConfig.muted
		GameConfig.save_progress()
		_snd_btn.text = "MUTE" if GameConfig.muted else "SND"
	)
	add_child(_snd_btn)

	var exit_btn := Button.new()
	exit_btn.text = "EXIT"
	exit_btn.anchor_left = 1.0
	exit_btn.anchor_right = 1.0
	exit_btn.offset_left = -102
	exit_btn.offset_right = -18
	exit_btn.offset_top = 16
	exit_btn.offset_bottom = 54
	exit_btn.pressed.connect(func(): exit_requested.emit())
	add_child(exit_btn)

	var standing_panel := Panel.new()
	standing_panel.name = "LeaderboardPanel"
	standing_panel.anchor_left = 1.0
	standing_panel.anchor_right = 1.0
	standing_panel.offset_left = -270
	standing_panel.offset_right = -18
	standing_panel.offset_top = 62
	standing_panel.offset_bottom = 194
	standing_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	standing_panel.add_theme_stylebox_override("panel", SKIN.panel())
	add_child(standing_panel)
	SKIN.caption(standing_panel, "///   LEADERBOARD", Rect2(0, 3, 252, 26), SKIN.AMBER, 15)
	_lb_vbox = VBoxContainer.new()
	_lb_vbox.anchor_left = 1.0
	_lb_vbox.anchor_right = 1.0
	_lb_vbox.offset_left = -258
	_lb_vbox.offset_right = -30
	_lb_vbox.offset_top = 94
	_lb_vbox.offset_bottom = 184
	_lb_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lb_vbox)

	_feed_vbox = VBoxContainer.new()
	_feed_vbox.anchor_left = 1.0
	_feed_vbox.anchor_right = 1.0
	_feed_vbox.offset_left = -310
	_feed_vbox.offset_right = -18
	_feed_vbox.offset_top = 202
	_feed_vbox.offset_bottom = 298
	_feed_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_feed_vbox)

	# Center Callout / Countdown
	_callout_lbl = Label.new()
	_callout_lbl.anchor_left = 0.5
	_callout_lbl.anchor_right = 0.5
	_callout_lbl.anchor_top = 0.32
	_callout_lbl.anchor_bottom = 0.32
	_callout_lbl.offset_left = -320
	_callout_lbl.offset_right = 320
	_callout_lbl.offset_top = -40
	_callout_lbl.offset_bottom = 40
	_callout_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_callout_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	SKIN.label_style(_callout_lbl)
	_callout_lbl.visible = false
	_callout_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_callout_lbl)

	# Mystery Cube Collected Power Name Toast
	_power_toast = Panel.new()
	_power_toast.name = "PowerPickupToast"
	_power_toast.anchor_left = 0.5
	_power_toast.anchor_right = 0.5
	_power_toast.offset_left = -180
	_power_toast.offset_right = 180
	_power_toast.offset_top = 104
	_power_toast.offset_bottom = 166
	_power_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_power_toast.visible = false
	add_child(_power_toast)

	_power_toast_bar = ColorRect.new()
	_power_toast_bar.position = Vector2(16, 2)
	_power_toast_bar.size = Vector2(328, 3)
	_power_toast_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_power_toast.add_child(_power_toast_bar)

	_power_toast_icon = TextureRect.new()
	_power_toast_icon.position = Vector2(12, 9)
	_power_toast_icon.size = Vector2(44, 44)
	_power_toast_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_power_toast_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_power_toast_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_power_toast.add_child(_power_toast_icon)

	_power_toast_tag = Label.new()
	_power_toast_tag.position = Vector2(64, 9)
	_power_toast_tag.size = Vector2(284, 16)
	SKIN.label_style(_power_toast_tag, false)
	_power_toast_tag.add_theme_font_size_override("font_size", 10)
	_power_toast_tag.add_theme_color_override("font_color", Color("#93c5fd"))
	_power_toast.add_child(_power_toast_tag)

	_power_toast_name = Label.new()
	_power_toast_name.position = Vector2(64, 24)
	_power_toast_name.size = Vector2(284, 30)
	SKIN.label_style(_power_toast_name)
	_power_toast_name.add_theme_font_size_override("font_size", 21)
	_power_toast.add_child(_power_toast_name)

	# Smash-Karts Kill / Smashed-By Banner
	_ko_banner = Panel.new()
	_ko_banner.name = "SmashKillBanner"
	_ko_banner.anchor_left = 0.5
	_ko_banner.anchor_right = 0.5
	_ko_banner.anchor_top = 0.23
	_ko_banner.anchor_bottom = 0.23
	_ko_banner.offset_left = -280
	_ko_banner.offset_right = 280
	_ko_banner.offset_top = -46
	_ko_banner.offset_bottom = 48
	_ko_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ko_banner.visible = false
	add_child(_ko_banner)

	_ko_banner_fx = SmashBannerFX.new()
	_ko_banner_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ko_banner_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ko_banner.add_child(_ko_banner_fx)

	_ko_banner_bar = ColorRect.new()
	_ko_banner_bar.color = Color("#22d3ee")
	_ko_banner_bar.position = Vector2(18, 4)
	_ko_banner_bar.size = Vector2(524, 3)
	_ko_banner_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ko_banner.add_child(_ko_banner_bar)

	_ko_banner_top = Label.new()
	_ko_banner_top.position = Vector2(16, 10)
	_ko_banner_top.size = Vector2(528, 22)
	_ko_banner_top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SKIN.label_style(_ko_banner_top)
	_ko_banner_top.add_theme_font_size_override("font_size", 15)
	_ko_banner.add_child(_ko_banner_top)

	_ko_banner_main = Label.new()
	_ko_banner_main.position = Vector2(14, 31)
	_ko_banner_main.size = Vector2(532, 34)
	_ko_banner_main.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ko_banner_main.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	SKIN.label_style(_ko_banner_main)
	_ko_banner_main.add_theme_font_size_override("font_size", 26)
	_ko_banner.add_child(_ko_banner_main)

	_ko_banner_sub = Label.new()
	_ko_banner_sub.position = Vector2(16, 66)
	_ko_banner_sub.size = Vector2(528, 20)
	_ko_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SKIN.label_style(_ko_banner_sub, false)
	_ko_banner_sub.add_theme_font_size_override("font_size", 13)
	_ko_banner.add_child(_ko_banner_sub)

	# Speedometer panel removed from screen; retained invisible so HP bar state stays testable
	_speed_panel = Panel.new()
	_speed_panel.anchor_left = 0.5
	_speed_panel.anchor_right = 0.5
	_speed_panel.anchor_top = 1.0
	_speed_panel.anchor_bottom = 1.0
	_speed_panel.offset_left = -125
	_speed_panel.offset_right = 125
	_speed_panel.offset_top = -114
	_speed_panel.offset_bottom = -14
	_speed_panel.add_theme_stylebox_override("panel", _hud_panel())
	_speed_panel.name = "Speedometer"
	_speed_panel.visible = false
	_speed_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_speed_panel)

	_speed_lbl = Label.new()
	_speed_lbl.text = "0 KM/H"
	_speed_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speed_lbl.position = Vector2(0, 3)
	_speed_lbl.size = Vector2(250, 36)
	SKIN.label_style(_speed_lbl)
	_speed_lbl.add_theme_font_size_override("font_size", 29)
	_speed_panel.add_child(_speed_lbl)

	_bridge_lbl = Label.new()
	_bridge_lbl.text = "ARENA FLOOR"
	_bridge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bridge_lbl.position = Vector2(0, 40)
	_bridge_lbl.size = Vector2(250, 18)
	SKIN.label_style(_bridge_lbl)
	_bridge_lbl.add_theme_font_size_override("font_size", 13)
	_bridge_lbl.add_theme_color_override("font_color", Color("#38bdf8"))
	_speed_panel.add_child(_bridge_lbl)

	_health_bar = ProgressBar.new()
	_health_bar.name = "PlayerHealth"
	_health_bar.position = Vector2(11, 64)
	_health_bar.size = Vector2(228, 26)
	_health_bar.max_value = 100
	_health_bar.value = 100
	_health_bar.show_percentage = false
	_health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var health_bg := StyleBoxFlat.new()
	health_bg.bg_color = Color("#081320")
	health_bg.border_color = Color("#38bdf8")
	health_bg.set_border_width_all(2)
	health_bg.set_corner_radius_all(6)
	_health_bar.add_theme_stylebox_override("background", health_bg)
	var health_fill := StyleBoxFlat.new()
	health_fill.bg_color = Color("#22c55e")
	health_fill.set_corner_radius_all(4)
	_health_bar.add_theme_stylebox_override("fill", health_fill)
	_speed_panel.add_child(_health_bar)
	_health_lbl = SKIN.caption(_health_bar, "100%", Rect2(0, 0, 228, 26), Color.WHITE, 15)

	# Semi-transparent Touch Controls Overlay
	_controls_layer = TouchOverlay.new()
	_controls_layer.hud = self
	_controls_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_controls_layer.name = "CombatTouchControls"
	_controls_layer.modulate = Color(1.0, 1.0, 1.0, 0.92)
	_controls_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_controls_layer)

	_player_marker = PlayerMarker.new()
	_player_marker.hud = self
	_player_marker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_player_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_player_marker)

	_hit_overlay = HitFeedbackOverlay.new()
	_hit_overlay.hud = self
	_hit_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hit_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hit_overlay)

	for b in [cam_btn, _snd_btn, exit_btn]:
		_style_button(b)

	# Spectator Controls Bar (shown only when eliminated while match continues)
	_spectator_bar = Panel.new()
	_spectator_bar.name = "SpectatorBar"
	_spectator_bar.anchor_left = 0.5
	_spectator_bar.anchor_right = 0.5
	_spectator_bar.anchor_top = 1.0
	_spectator_bar.anchor_bottom = 1.0
	_spectator_bar.offset_left = -260
	_spectator_bar.offset_right = 260
	_spectator_bar.offset_top = -212
	_spectator_bar.offset_bottom = -124
	_spectator_bar.add_theme_stylebox_override("panel", SKIN.panel(true))
	_spectator_bar.visible = false
	add_child(_spectator_bar)

	_spec_title_lbl = Label.new()
	_spec_title_lbl.text = "YOU ARE OUT • SPECTATING"
	_spec_title_lbl.position = Vector2(12, 5)
	_spec_title_lbl.size = Vector2(496, 20)
	_spec_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SKIN.label_style(_spec_title_lbl)
	_spec_title_lbl.add_theme_font_size_override("font_size", 13)
	_spec_title_lbl.add_theme_color_override("font_color", Color("#fb923c"))
	_spectator_bar.add_child(_spec_title_lbl)

	_spec_target_lbl = Label.new()
	_spec_target_lbl.text = "FOLLOWING: CAR"
	_spec_target_lbl.position = Vector2(12, 24)
	_spec_target_lbl.size = Vector2(496, 22)
	_spec_target_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SKIN.label_style(_spec_target_lbl)
	_spec_target_lbl.add_theme_font_size_override("font_size", 15)
	_spec_target_lbl.add_theme_color_override("font_color", Color("#22d3ee"))
	_spectator_bar.add_child(_spec_target_lbl)

	_spec_prev_btn = Button.new()
	_spec_prev_btn.text = "< PREV CAR"
	_spec_prev_btn.position = Vector2(14, 49)
	_spec_prev_btn.size = Vector2(148, 32)
	_spec_prev_btn.pressed.connect(func(): spectate_prev_requested.emit())
	_spectator_bar.add_child(_spec_prev_btn)
	_style_button(_spec_prev_btn)

	_spec_next_btn = Button.new()
	_spec_next_btn.text = "NEXT CAR >"
	_spec_next_btn.position = Vector2(172, 49)
	_spec_next_btn.size = Vector2(148, 32)
	_spec_next_btn.pressed.connect(func(): spectate_next_requested.emit())
	_spectator_bar.add_child(_spec_next_btn)
	_style_button(_spec_next_btn)

	_spec_exit_btn = Button.new()
	_spec_exit_btn.text = "EXIT MATCH"
	_spec_exit_btn.position = Vector2(334, 49)
	_spec_exit_btn.size = Vector2(172, 32)
	_spec_exit_btn.pressed.connect(func(): exit_requested.emit())
	_spectator_bar.add_child(_spec_exit_btn)
	SKIN.button(_spec_exit_btn, true)

	# Results Overlay
	_results_panel = ColorRect.new()
	_results_panel.color = Color(0.03, 0.05, 0.09, 0.88)
	_results_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_results_panel.visible = false
	add_child(_results_panel)
	var result_card := Panel.new()
	result_card.anchor_left = 0.5
	result_card.anchor_right = 0.5
	result_card.anchor_top = 0.5
	result_card.anchor_bottom = 0.5
	result_card.offset_left = -300
	result_card.offset_right = 300
	result_card.offset_top = -275
	result_card.offset_bottom = 205
	result_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result_card.add_theme_stylebox_override("panel", SKIN.panel(true))
	_results_panel.add_child(result_card)

	_results_text = Label.new()
	_results_text.anchor_left = 0.5
	_results_text.anchor_right = 0.5
	_results_text.anchor_top = 0.5
	_results_text.anchor_bottom = 0.5
	_results_text.offset_left = -280
	_results_text.offset_right = 280
	_results_text.offset_top = -260
	_results_text.offset_bottom = -184
	_results_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SKIN.label_style(_results_text)
	_results_text.add_theme_font_size_override("font_size", 30)
	_results_text.add_theme_color_override("font_color", SKIN.CYAN)
	_results_panel.add_child(_results_text)

	_rewards_lbl = Label.new()
	_rewards_lbl.anchor_left = 0.5
	_rewards_lbl.anchor_right = 0.5
	_rewards_lbl.anchor_top = 0.5
	_rewards_lbl.anchor_bottom = 0.5
	_rewards_lbl.offset_left = -280
	_rewards_lbl.offset_right = 280
	_rewards_lbl.offset_top = -180
	_rewards_lbl.offset_bottom = -126
	_rewards_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SKIN.label_style(_rewards_lbl, false)
	_rewards_lbl.add_theme_font_size_override("font_size", 16)
	_rewards_lbl.add_theme_color_override("font_color", Color("#34d399"))
	_results_panel.add_child(_rewards_lbl)

	_standings_lbl = Label.new()
	_standings_lbl.anchor_left = 0.5
	_standings_lbl.anchor_right = 0.5
	_standings_lbl.anchor_top = 0.5
	_standings_lbl.anchor_bottom = 0.5
	_standings_lbl.offset_left = -220
	_standings_lbl.offset_right = 220
	_standings_lbl.offset_top = -120
	_standings_lbl.offset_bottom = 100
	_standings_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SKIN.label_style(_standings_lbl, false)
	_standings_lbl.add_theme_font_size_override("font_size", 19)
	_standings_lbl.add_theme_color_override("font_color", Color("#b8dfef"))
	_results_panel.add_child(_standings_lbl)

	var again_btn := Button.new()
	_again_btn = again_btn
	again_btn.text = "PLAY AGAIN"
	again_btn.anchor_left = 0.5
	again_btn.anchor_right = 0.5
	again_btn.anchor_top = 0.5
	again_btn.anchor_bottom = 0.5
	again_btn.offset_left = -210
	again_btn.offset_right = -10
	again_btn.offset_top = 115
	again_btn.offset_bottom = 173
	again_btn.pressed.connect(func():
		_results_panel.visible = false
		replay_requested.emit()
	)
	_results_panel.add_child(again_btn)

	var back_btn := Button.new()
	back_btn.text = "BACK TO GARAGE"
	back_btn.anchor_left = 0.5
	back_btn.anchor_right = 0.5
	back_btn.anchor_top = 0.5
	back_btn.anchor_bottom = 0.5
	back_btn.offset_left = 10
	back_btn.offset_right = 210
	back_btn.offset_top = 115
	back_btn.offset_bottom = 173
	back_btn.pressed.connect(func(): exit_requested.emit())
	_results_panel.add_child(back_btn)
	SKIN.button(again_btn, true)
	_style_button(back_btn)


func _hud_panel() -> StyleBoxFlat:
	return SKIN.panel()


static func _hp_tier(ratio: float) -> int:
	if ratio > 0.55:
		return 2
	if ratio > 0.28:
		return 1
	return 0


static func _hp_tier_color(ratio: float) -> Color:
	match _hp_tier(ratio):
		2:
			return Color("#22c55e")
		1:
			return Color("#f59e0b")
		_:
			return Color("#ef4444")


func _style_button(btn: Button) -> void:
	SKIN.button(btn)


class PlayerMarker extends Control:
	const ART := preload("res://scripts/gameplay_hud_skin.gd")
	var hud

	func _draw() -> void:
		if is_instance_valid(hud._results_panel) and hud._results_panel.visible:
			return
		var camera := get_viewport().get_camera_3d()
		if camera == null:
			return

		var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.011)
		# Draw crisp rival overhead health badges farthest-first, with low-HP targets on top
		if is_instance_valid(hud.arena):
			var karts_n: Node = hud.arena.get_parent().get_node_or_null("Karts")
			if karts_n != null:
				var rivals: Array[Dictionary] = []
				var view_bounds := Rect2(Vector2(-75.0, -60.0), size + Vector2(150.0, 120.0))
				for rk in karts_n.get_children():
					var k := rk as Kart3D
					if k == null or k == hud.player or not k.is_alive or k.is_falling or k.kart_name.is_empty():
						continue
					var marker_h: float = k.hud_marker_height()
					var wpos: Vector3 = k.global_position + Vector3(0.0, marker_h, 0.0)
					if camera.is_position_behind(wpos):
						continue
					var dist: float = camera.global_position.distance_to(wpos)
					if dist > 185.0:
						continue
					var scr: Vector2 = camera.unproject_position(wpos)
					if not view_bounds.has_point(scr):
						continue
					var r_ratio := clampf(k.hp / maxf(1.0, k.max_hp), 0.0, 1.0)
					var tier: int = hud._hp_tier(r_ratio)
					rivals.append({
						"scr": scr,
						"name": k.kart_name,
						"ratio": r_ratio,
						"dist": dist,
						"tier": tier,
					})
				rivals.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
					var ca := 1 if int(a["tier"]) == 0 else 0
					var cb := 1 if int(b["tier"]) == 0 else 0
					if ca != cb:
						return ca < cb
					return float(a["dist"]) > float(b["dist"])
				)
				for rv in rivals:
					var r_ratio: float = float(rv["ratio"])
					var d_k := float(rv["dist"])
					var sc := clampf(lerpf(0.95, 0.68, (d_k - 22.0) / 145.0), 0.68, 0.95)
					if int(rv["tier"]) == 0:
						sc = maxf(sc, 0.86)
					_draw_kart_badge(rv["scr"], String(rv["name"]), r_ratio, sc, false, pulse)

		if not is_instance_valid(hud.player) or hud.player.is_falling or not hud.player.is_alive:
			return
		var marker_y: float = hud.player.hud_marker_height() if hud.player.has_method("hud_marker_height") else 3.5
		var pos: Vector3 = hud.player.global_position + Vector3(0.0, marker_y, 0.0)
		var screen := camera.unproject_position(pos)
		if camera.is_position_behind(pos):
			screen = size - screen
		var safe := Vector2(clampf(screen.x, 75, size.x - 75), clampf(screen.y, 170, size.y - 155))
		var hp_ratio := clampf(hud.player.hp / maxf(1.0, hud.player.max_hp), 0.0, 1.0)
		_draw_kart_badge(safe, "YOU", hp_ratio, 1.0, true, pulse)
		if safe.distance_to(screen) > 10.0:
			var direction := (screen - safe).normalized()
			draw_line(safe + direction * 16, safe + direction * 35, Color("#00e5ff"), 4.0)
		if hud.player.has_power(GameConfig.PowerType.SPIN_360) and not camera.is_position_behind(hud.player.global_position):
			var car_pos: Vector3 = hud.player.global_position + Vector3(0.0, 1.15, 0.0)
			var car_sc := camera.unproject_position(car_pos)
			var ext_d: float = 5.4 + hud.player._glove_ext * 0.65
			var basis: Basis = hud.player.global_transform.basis
			var dirs: Array[Vector3] = [-basis.z, basis.z, -basis.x, basis.x]
			draw_arc(car_sc, 64.0 + hud.player._glove_ext * 4.0, 0.0, TAU, 48, Color(0.98, 0.80, 0.08, 0.32), 6.0, true)
			draw_arc(car_sc, 64.0 + hud.player._glove_ext * 4.0, 0.0, TAU, 48, Color(1.0, 0.96, 0.72, 0.65), 1.8, true)
			for d_w in dirs:
				var tip_w: Vector3 = car_pos + d_w * ext_d
				if camera.is_position_behind(tip_w):
					continue
				var tip_sc := camera.unproject_position(tip_w)
				var s_dir := (tip_sc - car_sc).normalized() if tip_sc.distance_to(car_sc) > 2.0 else Vector2.UP
				var perp := Vector2(-s_dir.y, s_dir.x)
				for idx_c in 2:
					var c_pt := tip_sc + s_dir * (float(idx_c) * 14.0)
					var w_c := 15.0 - float(idx_c) * 2.0
					var h_c := 11.0
					var poly_outer := PackedVector2Array([
						c_pt + s_dir * h_c,
						c_pt - s_dir * 4.0 + perp * w_c,
						c_pt + perp * (w_c * 0.55),
						c_pt + s_dir * 3.0,
						c_pt - perp * (w_c * 0.55),
						c_pt - s_dir * 4.0 - perp * w_c,
					])
					draw_colored_polygon(poly_outer, Color("#fb923c") if idx_c == 0 else Color("#ef4444"))
					var poly_inner := PackedVector2Array([
						c_pt + s_dir * (h_c - 2.0),
						c_pt - s_dir * 2.0 + perp * (w_c - 3.0),
						c_pt + s_dir * 4.5,
						c_pt - s_dir * 2.0 - perp * (w_c - 3.0),
					])
					draw_colored_polygon(poly_inner, Color("#fde047"))


	func _draw_kart_badge(anchor: Vector2, title: String, hp_ratio: float, sc: float, is_local: bool, pulse: float) -> void:
		var hp_pct := maxi(1, int(hp_ratio * 100.0)) if hp_ratio > 0.0 else 0
		var hp_col: Color = hud._hp_tier_color(hp_ratio)
		var tier: int = hud._hp_tier(hp_ratio)
		var is_crit := (not is_local) and tier == 0
		var bw := roundf((124.0 if is_local else 110.0) * sc)
		var bh := roundf((21.0 if is_local else 18.0) * sc)
		var bar_rect := Rect2(anchor - Vector2(bw * 0.5, bh + 2.0 * sc), Vector2(bw, bh))
		var rim_col := Color("#8cffff")
		if not is_local:
			if is_crit:
				rim_col = Color("#ff4d4f").lerp(Color("#fde047"), pulse)
				draw_rect(bar_rect.grow(5.0 * sc), Color(1.0, 0.16, 0.16, 0.24 + 0.28 * pulse))
			elif tier == 1:
				rim_col = Color("#fbbf24")
			else:
				rim_col = Color("#64748b")
		draw_rect(bar_rect.grow(2.0), Color(0.01, 0.04, 0.09, 0.95))
		draw_rect(bar_rect.grow(1.5), rim_col, false, 1.8 if (is_local or is_crit) else 1.4)
		draw_rect(bar_rect, Color(0.06, 0.09, 0.15, 0.97))
		var pad := 2.0
		var fill_w := maxf(0.0, (bar_rect.size.x - pad * 2.0) * hp_ratio)
		if fill_w > 1.0:
			var fill_rect := Rect2(bar_rect.position + Vector2(pad, pad), Vector2(fill_w, bar_rect.size.y - pad * 2.0))
			draw_rect(fill_rect, hp_col)
			draw_rect(Rect2(fill_rect.position, Vector2(fill_w, maxf(2.0, 4.0 * sc))), Color(1.0, 1.0, 1.0, 0.26))
		var bar_pt := maxi(11, int(roundf((14.0 if is_local else 13.0) * sc)))
		var hp_txt := ("LOW %d%%" % hp_pct) if is_crit else ("%d%%" % hp_pct)
		var txt_y := bar_rect.position.y + bar_rect.size.y * 0.5 + float(bar_pt) * 0.36
		ART.centered(self, hp_txt, Vector2(anchor.x + 1.0, txt_y + 1.0), bar_pt, Color("#040911"))
		ART.centered(self, hp_txt, Vector2(anchor.x, txt_y), bar_pt, Color("#fef08a") if is_crit else Color.WHITE)

		var name_pt := maxi(10, int(roundf((14.0 if is_local else 12.0) * sc)))
		var disp_title := ("! " + title) if is_crit else title
		var nw := ART.HEADING.get_string_size(disp_title, HORIZONTAL_ALIGNMENT_LEFT, -1, name_pt).x
		var pill_w := maxf(roundf((56.0 if is_local else 64.0) * sc), nw + roundf(14.0 * sc))
		var pill_h := roundf((18.0 if is_local else 16.0) * sc)
		var pill_rect := Rect2(Vector2(anchor.x - pill_w * 0.5, bar_rect.position.y - pill_h - 2.0 * sc), Vector2(pill_w, pill_h))
		var pill_bg := Color("#00e5ff") if is_local else (Color("#7f1d1d") if is_crit else Color(0.03, 0.07, 0.13, 0.90))
		var pill_txt_col := Color("#001723") if is_local else (Color("#fef08a") if is_crit else Color("#f1f5f9"))
		draw_rect(pill_rect.grow(1.5), Color(0.01, 0.05, 0.10, 0.92))
		draw_rect(pill_rect.grow(1.2), rim_col, false, 1.3)
		draw_rect(pill_rect, pill_bg)
		var name_y := pill_rect.position.y + pill_rect.size.y * 0.5 + float(name_pt) * 0.36
		ART.centered(self, disp_title, Vector2(anchor.x, name_y), name_pt, pill_txt_col)

		var arrow_col := Color("#00e5ff") if is_local else (Color("#ef4444") if is_crit else (Color("#f59e0b") if tier == 1 else Color("#94a3b8")))
		var aw := roundf((8.0 if is_local else 6.0) * sc)
		var ah := roundf((11.0 if is_local else 8.0) * sc)
		var arrow := PackedVector2Array([anchor + Vector2(-aw, 0.0), anchor + Vector2(aw, 0.0), anchor + Vector2(0.0, ah)])
		draw_colored_polygon(arrow, arrow_col)


class TouchOverlay extends Control:
	const ART := preload("res://scripts/gameplay_hud_skin.gd")
	var hud
	var _punch_id := -1
	var _rev_id := -1
	var _steer_touches := {}

	func reset_touches() -> void:
		_punch_id = -1
		_rev_id = -1
		_steer_touches.clear()

	func _sync_auto_steer() -> void:
		if _steer_touches.is_empty():
			hud.steer_vector = Vector2.ZERO
			return
		var keys := _steer_touches.keys()
		var dir_x := float(_steer_touches[keys[keys.size() - 1]])
		hud.steer_vector = Vector2(dir_x, 0.0)

	func _in_rev_hit(pos: Vector2) -> bool:
		if GameConfig.auto_accelerate:
			return absf(pos.x - hud._rev_center.x) <= 62.0 and absf(pos.y - hud._rev_center.y) <= 38.0
		return pos.distance_to(hud._rev_center) <= 58.0

	func _in_auto_steer_hit(pos: Vector2) -> bool:
		if pos.x >= size.x * 0.48:
			return false
		var in_left: bool = absf(pos.x - hud._left_center.x) <= 62.0 and absf(pos.y - hud._left_center.y) <= 64.0
		var in_right: bool = absf(pos.x - hud._right_center.x) <= 62.0 and absf(pos.y - hud._right_center.y) <= 64.0
		var in_bridge: bool = pos.x >= hud._left_center.x - 62.0 and pos.x <= hud._right_center.x + 62.0 and absf(pos.y - hud._left_center.y) <= 64.0
		return in_left or in_right or in_bridge

	func _input(event: InputEvent) -> void:
		if event is InputEventScreenTouch and not event.pressed:
			_on_up(event.index)
			return
		if not visible or hud._is_spectating or hud._is_respawning:
			return
		if is_instance_valid(hud._results_panel) and hud._results_panel.visible:
			return
		if event is InputEventScreenTouch:
			var ev := event as InputEventScreenTouch
			if ev.pressed:
				if ev.position.y >= 180.0:
					_on_down(ev.index, ev.position)
			else:
				_on_up(ev.index)
		elif event is InputEventScreenDrag:
			var ev := event as InputEventScreenDrag
			if _steer_touches.has(ev.index):
				var mid_x: float = (hud._left_center.x + hud._right_center.x) * 0.5
				_steer_touches[ev.index] = -1.0 if ev.position.x < mid_x else 1.0
				_sync_auto_steer()
			elif ev.index == hud._joy_touch_id:
				_update_joy(ev.position)

	func _on_down(idx: int, pos: Vector2) -> void:
		if pos.distance_to(hud._punch_center) <= 144.0 and _punch_id == -1:
			_punch_id = idx
			hud.punch_held = true
		elif pos.distance_to(hud._power_center) <= 74.0:
			if is_instance_valid(hud.player) and hud.player.input_enabled:
				if hud.player.remote_controlled:
					hud.use_power_requested.emit()
				else:
					hud.player.use_power_3d()
		elif _in_rev_hit(pos) and _rev_id == -1:
			_rev_id = idx
			hud.reverse_held = true
		elif GameConfig.auto_accelerate:
			if _in_auto_steer_hit(pos) and not _steer_touches.has(idx):
				var mid_x: float = (hud._left_center.x + hud._right_center.x) * 0.5
				_steer_touches[idx] = -1.0 if pos.x < mid_x else 1.0
				_sync_auto_steer()
		elif pos.x < size.x * 0.48 and hud._joy_touch_id == -1:
			hud._joy_touch_id = idx
			if pos.distance_to(hud._joy_rest_center) > 112.0:
				hud._joy_center = Vector2(
					clampf(pos.x, 110.0, size.x * 0.45),
					clampf(pos.y, 120.0, size.y - 110.0)
				)
			else:
				hud._joy_center = hud._joy_rest_center
			_update_joy(pos)

	func _on_up(idx: int) -> void:
		if _steer_touches.has(idx):
			_steer_touches.erase(idx)
			_sync_auto_steer()
		if idx == hud._joy_touch_id:
			hud._joy_touch_id = -1
			hud._joy_center = hud._joy_rest_center
			hud._joy_knob = hud._joy_center
			hud.steer_vector = Vector2.ZERO
		elif idx == _punch_id:
			_punch_id = -1
			hud.punch_held = false
		elif idx == _rev_id:
			_rev_id = -1
			hud.reverse_held = false

	func _update_joy(pos: Vector2) -> void:
		const DEADZONE := 8.0
		const MAX_RAD := 106.0
		var d: Vector2 = pos - hud._joy_center
		var dist := d.length()
		if dist <= DEADZONE:
			hud._joy_knob = hud._joy_center + d
			hud.steer_vector = Vector2.ZERO
			return
		var clamped_dist := minf(dist, MAX_RAD)
		var dir := d / dist
		hud._joy_knob = hud._joy_center + dir * clamped_dist
		var mag := (clamped_dist - DEADZONE) / (MAX_RAD - DEADZONE)
		hud.steer_vector = dir * mag

	func _draw_glass_button(rect: Rect2, radius: int, tone: Color, active: bool) -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.09, 0.25, 0.36, 0.86) if active else Color(0.035, 0.085, 0.145, 0.78)
		sb.border_color = tone.lightened(0.28) if active else Color(tone.r, tone.g, tone.b, 0.88)
		sb.set_border_width_all(3 if active else 2)
		sb.set_corner_radius_all(radius)
		sb.shadow_color = Color(tone.r, tone.g, tone.b, 0.42 if active else 0.22)
		sb.shadow_size = 10 if active else 6
		draw_style_box(sb, rect)
		var inner := rect.grow(-5.0)
		var sb_in := StyleBoxFlat.new()
		sb_in.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		sb_in.border_color = Color(tone.r, tone.g, tone.b, 0.32 if active else 0.20)
		sb_in.set_border_width_all(1)
		sb_in.set_corner_radius_all(maxi(4, radius - 4))
		draw_style_box(sb_in, inner)

	func _draw() -> void:
		if not hud._controls_layer.visible:
			return
		if is_instance_valid(hud._results_panel) and hud._results_panel.visible:
			return
		var sc := 1.06
		if GameConfig.auto_accelerate:
			var lc: Vector2 = hud._left_center
			var rc: Vector2 = hud._right_center
			var revc: Vector2 = hud._rev_center
			var left_active: bool = hud.steer_vector.x < -0.25 or (is_instance_valid(hud.player) and hud.player.turn_axis > 0.25)
			var right_active: bool = hud.steer_vector.x > 0.25 or (is_instance_valid(hud.player) and hud.player.turn_axis < -0.25)
			var rev_active: bool = hud.reverse_held or (is_instance_valid(hud.player) and hud.player.reverse_held)

			draw_set_transform(Vector2.ZERO)
			var l_rect := Rect2(lc - Vector2(52.0, 52.0), Vector2(104.0, 104.0))
			var r_rect := Rect2(rc - Vector2(52.0, 52.0), Vector2(104.0, 104.0))
			_draw_glass_button(l_rect, 16, ART.CYAN, left_active)
			_draw_glass_button(r_rect, 16, ART.CYAN, right_active)

			var tri_col_l := Color.WHITE if left_active else Color("#9cf5ff")
			var tri_col_r := Color.WHITE if right_active else Color("#9cf5ff")
			var tri_l := PackedVector2Array([lc + Vector2(-24.0, 0.0), lc + Vector2(16.0, -24.0), lc + Vector2(16.0, 24.0)])
			var tri_r := PackedVector2Array([rc + Vector2(24.0, 0.0), rc + Vector2(-16.0, -24.0), rc + Vector2(-16.0, 24.0)])
			draw_colored_polygon(tri_l, tri_col_l)
			draw_colored_polygon(tri_r, tri_col_r)
			var mid_x: float = (lc.x + rc.x) * 0.5
			var steer_lbl_pos := Vector2(mid_x, lc.y + 74.0)
			for off in [Vector2(-1.5, 0.0), Vector2(1.5, 0.0), Vector2(0.0, -1.5), Vector2(0.0, 1.5)]:
				ART.centered(self, "STEER", steer_lbl_pos + off, 17, Color(0.02, 0.06, 0.11, 0.92))
			ART.centered(self, "STEER", steer_lbl_pos, 17, Color("#e2f8ff"))

			var rev_rect := Rect2(revc - Vector2(48.0, 26.0), Vector2(96.0, 52.0))
			var rev_tone := ART.AMBER if rev_active else Color("#7dd3fc")
			_draw_glass_button(rev_rect, 13, rev_tone, rev_active)
			ART.centered(self, "REV", revc + Vector2(0.0, 7.0), 19, Color("#fff3d6") if rev_active else Color("#e2f8ff"))
		else:
			var joy: Vector2 = hud._joy_center
			draw_set_transform(joy*(1.0-sc),0,Vector2.ONE*sc)
			ART.action_rim(self, joy, 105, ART.CYAN)
			for i in 4:
				var direction := Vector2.RIGHT.rotated(i*PI/2)
				draw_line(joy+direction*83,joy+direction*98,ART.CYAN,3,false)
			draw_circle(joy, 54, Color("#071521"))
			draw_arc(joy,54,0,TAU,32,Color("#27687b"),1.3,false)
			draw_line(joy,hud._joy_knob,Color(0.24,0.9,1,0.34),6,false)
			ART.action_rim(self,hud._joy_knob,37,ART.CYAN,hud._joy_touch_id!=-1)
			ART.centered(self,"STEER",joy+Vector2(0,130),18)

			var rev: Vector2 = hud._rev_center
			draw_set_transform(rev*(1.0-sc),0,Vector2.ONE*sc)
			ART.action_rim(self,rev,43,ART.AMBER,hud.reverse_held)
			ART.icon(self,ART.REVERSE,rev-Vector2(0,6),46)
			ART.centered(self,"REV",rev+Vector2(0,29),13)

		var punch: Vector2 = hud._punch_center
		draw_set_transform(punch*(1.0-sc),0,Vector2.ONE*sc)
		var has_gun: bool = is_instance_valid(hud.player) and hud.player.has_power(GameConfig.PowerType.MACHINE_GUN)
		var has_spin: bool = is_instance_valid(hud.player) and hud.player.has_power(GameConfig.PowerType.SPIN_360)
		var charge: float = hud.player._punch_charge if is_instance_valid(hud.player) else 0.0
		var tone := Color("#34d399") if has_gun else (Color("#fde047") if has_spin else (Color("#ff6b55") if hud.punch_held else Color("#ff4858")))
		if has_spin and not has_gun:
			draw_arc(punch, 116.0, 0.0, TAU, 36, Color(0.99, 0.88, 0.28, 0.35), 9.0, false)
		ART.action_rim(self,punch,108,tone,hud.punch_held)
		draw_circle(punch,96,Color(0.03,0.22,0.16,0.75) if has_gun else (Color(0.28,0.19,0.02,0.86) if has_spin else Color(0.28,0.035,0.055,0.8)))
		if has_spin and not has_gun:
			draw_arc(punch, 97.0, 0.0, TAU, 36, Color("#fef08a"), 2.6, false)
			for i in 4:
				var d4 := Vector2.RIGHT.rotated(float(i) * PI * 0.5)
				var p4 := Vector2(-d4.y, d4.x)
				var s_base := punch + d4 * 102.0
				var s_mid := punch + d4 * 119.0
				var tip4 := punch + d4 * 136.0
				var arrow_pts := PackedVector2Array([
					s_base + p4 * 6.0,
					s_mid + p4 * 6.0,
					s_mid + p4 * 14.0,
					tip4,
					s_mid - p4 * 14.0,
					s_mid - p4 * 6.0,
					s_base - p4 * 6.0,
				])
				draw_colored_polygon(arrow_pts, Color("#fde047"))
				draw_polyline(arrow_pts + PackedVector2Array([arrow_pts[0]]), Color("#fffbeb"), 1.8, false)
		if charge > 0.02 and not has_gun:
			draw_arc(punch, 102.0, -PI * 0.5, -PI * 0.5 + TAU * charge, 32, Color("#facc15"), 5.0, false)
		ART.icon(self,ART.MACHINE_GUN if has_gun else ART.PUNCH,punch-Vector2(0,18),144 if not hud.punch_held else 132)
		var p_label := "FIRE GUN" if has_gun else ("CHARGING..." if charge > 0.15 else ("360° PUNCH" if has_spin else "PUNCH"))
		var p_sub := "HOLD TO FIRE" if has_gun else ("RELEASE TO HIT" if charge > 0.15 else ("4-WAY HIT!" if has_spin else "SPACE"))
		ART.centered(self,p_label,punch+Vector2(0,65),21 if (charge > 0.15 or has_gun or has_spin) else 25, Color("#6ee7b7") if has_gun else (Color("#facc15") if (charge > 0.55 or has_spin) else ART.WHITE))
		ART.centered(self,p_sub,punch+Vector2(0,85),12,Color("#a7f3d0") if has_gun else (Color("#fef08a") if has_spin else Color("#ffbec4")))

		var held: int = hud.player.held_power if is_instance_valid(hud.player) else 0
		var p_col := GameConfig.get_power_color(held) if held != 0 else Color("#427080")
		var pc: Vector2 = hud._power_center
		draw_set_transform(pc*(1.0-sc),0,Vector2.ONE*sc)
		ART.action_rim(self,pc,57,p_col,held!=0)
		ART.icon(self,ART.POWER,pc-Vector2(0,12),53,Color.WHITE if held!=0 else Color(0.65,0.78,0.82,0.55))
		ART.centered(self,"POWER" if held!=0 else "POWER [E]",pc+Vector2(0,36),13)
		if held != 0:
			var held_name := String(GameConfig.POWERS.get(held, {}).get("name", GameConfig.get_power_name(held))).to_upper()
			var pill_w := maxf(118.0, ART.HEADING.get_string_size(held_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 22.0)
			var pill_r := Rect2(pc.x - pill_w * 0.5, pc.y - 90.0, pill_w, 26.0)
			draw_rect(pill_r, Color(0.028, 0.082, 0.16, 0.92))
			draw_rect(pill_r, p_col, false, 1.8)
			ART.centered(self, held_name, pc + Vector2(0.0, -72.0), 13, p_col.lightened(0.25))

		draw_set_transform(Vector2.ZERO)


class RadarView extends Control:
	var arena: Arena3D
	var player: Kart3D
	var spectate_target: Kart3D

	func _draw() -> void:
		var c := size * 0.5
		var r := size.x * 0.48
		draw_circle(c, r, Color(0.04, 0.08, 0.14, 0.88))
		draw_arc(c, r, 0, TAU, 28, Color("#61f4ff"), 2.2, false)
		draw_arc(c, r-5, 0, TAU, 28, Color("#28536b"), 1.3, false)
		for i in 4:
			var d := Vector2.RIGHT.rotated(i*PI/2)
			draw_line(c+d*(r-13),c+d*(r-3),Color("#61f4ff"),2,false)
		draw_arc(c,r*0.50,0,TAU,24,Color(0.2,0.55,0.7,0.34),1,false)
		draw_line(c-Vector2(r*0.69,0),c+Vector2(r*0.69,0),Color(0.2,0.55,0.7,0.3),1,false)
		draw_line(c-Vector2(0,r*0.69),c+Vector2(0,r*0.69),Color(0.2,0.55,0.7,0.3),1,false)
		if arena == null:
			return
		var sx := r * 0.69 / Arena3D.PILOT.half_w()
		var sz := r * 0.69 / Arena3D.PILOT.half_h()
		# Pits & Trap Circles
		for p in arena.pits:
			var pp: Vector3 = p["pos"]
			var pcol := Color("#c084fc") if p.get("is_trap", false) else Color("#f43f5e")
			draw_circle(c + Vector2(pp.x * sx, pp.z * sz), 5.0, pcol)
		# Active Mystery Boxes
		for m in arena.mystery_boxes:
			if m["active"]:
				var mp: Vector3 = m["pos"]
				draw_circle(c + Vector2(mp.x * sx, mp.z * sz), 3.0, Color("#22d3ee"))
		# Karts
		var karts_node := arena.get_parent().get_node_or_null("Karts")
		if karts_node != null:
			for k in karts_node.get_children():
				if k is Kart3D and k.is_alive:
					var kp: Vector3 = k.global_position
					var is_spec: bool = (not is_instance_valid(player) or not player.is_alive or player.is_falling) and is_instance_valid(spectate_target) and k == spectate_target
					var col := Color("#00e5ff") if (k.is_player or is_spec) else Color("#fb923c")
					draw_circle(c + Vector2(kp.x * sx, kp.z * sz), 5.5 if (k.is_player or is_spec) else 3.0, col)
					if k.is_player or is_spec:
						draw_arc(c + Vector2(kp.x * sx, kp.z * sz), 7.5, 0, TAU, 24, Color.WHITE, 1.4)


class HitFeedbackOverlay extends Control:
	var hud

	func _draw() -> void:
		var a: float = hud._hit_flash_alpha
		if a <= 0.01:
			return
		var col: Color = hud._hit_flash_color
		var edge_w := 28.0 if hud._hit_is_mega else 18.0
		var edge_col := Color(col.r, col.g, col.b, 0.34 * a)
		draw_rect(Rect2(0.0, 0.0, size.x, edge_w), edge_col)
		draw_rect(Rect2(0.0, size.y - edge_w, size.x, edge_w), edge_col)
		draw_rect(Rect2(0.0, edge_w, edge_w, size.y - edge_w * 2.0), edge_col)
		draw_rect(Rect2(size.x - edge_w, edge_w, edge_w, size.y - edge_w * 2.0), edge_col)
		if hud._hit_outgoing:
			var center := size * 0.5
			var ray_col := Color(col.r, col.g, col.b, 0.45 * a)
			var rays := 14 if hud._hit_is_mega else 8
			for i in rays:
				var ang := TAU * float(i) / float(rays) + 0.15
				var dir := Vector2(cos(ang), sin(ang))
				var r0 := size.length() * (0.34 if hud._hit_is_mega else 0.40)
				var r1 := size.length() * 0.56
				draw_line(center + dir * r0, center + dir * r1, ray_col, 4.0 if hud._hit_is_mega else 2.5, false)
		else:
			draw_rect(Rect2(Vector2.ZERO, size), Color(col.r, col.g, col.b, 0.18 * a))


class SmashBannerFX extends Control:
	var happy_mode := true
	var anim_time := 0.0

	func _draw() -> void:
		var c := size * 0.5
		if happy_mode:
			for i in 12:
				var ang := TAU * float(i) / 12.0 + anim_time * 0.9
				var r0 := 28.0
				var r1 := size.x * 0.48
				var ray_col := Color(0.99, 0.85, 0.18, 0.10) if i % 2 == 0 else Color(0.14, 0.86, 0.98, 0.08)
				draw_line(c + Vector2(cos(ang), sin(ang) * 0.28) * r0, c + Vector2(cos(ang), sin(ang) * 0.28) * r1, ray_col, 3.0, false)
			var sparks := [Vector2(34, 24), Vector2(size.x - 34, 26), Vector2(56, size.y - 22), Vector2(size.x - 56, size.y - 22)]
			for si in sparks.size():
				var sp: Vector2 = sparks[si]
				var pulse := 6.0 + sin(anim_time * 9.0 + float(si) * 1.4) * 2.5
				var col := Color("#facc15") if si % 2 == 0 else Color("#22d3ee")
				draw_line(sp - Vector2(pulse, 0), sp + Vector2(pulse, 0), col, 2.2, false)
				draw_line(sp - Vector2(0, pulse), sp + Vector2(0, pulse), col, 2.2, false)
		else:
			for i in 9:
				var x := 44.0 + float(i) * ((size.x - 88.0) / 8.0)
				var y := fmod(anim_time * 38.0 + float(i) * 19.0, maxf(24.0, size.y - 16.0))
				draw_line(Vector2(x, y), Vector2(x - 2.0, minf(size.y - 6.0, y + 12.0)), Color(0.55, 0.62, 0.72, 0.20), 1.5, false)
