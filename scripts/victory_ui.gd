extends CanvasLayer
class_name VictoryUI
## Top-center animated metallic Victory Banner, celebration SKIP button,
## and frosted Results card keeping the 3D winner visible behind/beside it.

const UI := preload("res://scripts/menu_style.gd")
const BUTTONS := preload("res://scripts/punchcar_buttons.gd")
const SKIN := preload("res://scripts/gameplay_hud_skin.gd")
const PROFILE := preload("res://scripts/profile_skin.gd")
const VSKIN := preload("res://scripts/victory_skin.gd")
const BANNER_SHADER := preload("res://assets/victory/shaders/victory_banner_glow.gdshader")
const CROWN_ICON_PATH := "res://assets/victory/ui/crown_trophy.png"

signal skip_requested
signal replay_requested
signal lobby_requested

var _root: Control
var _banner: Panel
var _banner_bg: VSKIN.BannerTrapezoid
var _banner_title: Label
var _banner_sub: Label
var _banner_player: Label
var _crown_left: TextureRect
var _crown_right: TextureRect
var _skip_btn: Button

var _results_card: Panel
var _card_chrome: VSKIN.CardChrome
var _card_close_btn: Button
var _player_box: Panel
var _tiles_row: Control
var _xp_track: Panel
var _xp_fill: TextureRect
var _rank_tier_note: Label
var _stats_rows: VBoxContainer
var _standings_rows: VBoxContainer
var _level_note: Label
var _again_btn: Button
var _lobby_btn: Button
var _toggle_results_btn: Button
var _floating_bar: Control
var _view_results_btn: Button
var _float_again_btn: Button
var _float_lobby_btn: Button

var _results_shown := false
var _results_collapsed := false
var _last_payload: Dictionary = {}
var _banner_tween: Tween = null


func _ready() -> void:
	layer = 14
	visible = false
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build_banner()
	_build_skip_button()
	_build_results_card()
	_build_floating_bar()
	if get_viewport() != null:
		get_viewport().size_changed.connect(_relayout)


func show_banner(summary: Dictionary) -> void:
	_last_payload = summary.duplicate(true)
	_results_shown = false
	_results_collapsed = false
	visible = true
	_results_card.visible = false
	_floating_bar.visible = false
	_skip_btn.visible = true
	_banner.visible = true

	var is_draw := bool(summary.get("is_draw", false))
	var is_local_winner := bool(summary.get("is_local_winner", false))
	var winner_name := String(summary.get("winner_name", "Player"))
	var winner_kos := int(summary.get("winner_kos", 0))
	var player_name := String(summary.get("player_name", GameConfig.player_name))
	var rank := int(summary.get("rank", 1))
	var total := int(summary.get("total", 1))

	if is_draw:
		_banner_title.text = "DRAW MATCH!"
		_banner_title.add_theme_color_override("font_color", Color("#38bdf8"))
		_banner_sub.text = "TIED FOR #1"
		_banner_sub.add_theme_color_override("font_color", Color("#facc15"))
		var tie_str := String(summary.get("tie_summary", "%s • %d KOs" % [winner_name, winner_kos]))
		_banner_player.text = tie_str
	elif is_local_winner:
		_banner_title.text = "VICTORY!"
		_banner_title.add_theme_color_override("font_color", Color("#facc15"))
		_banner_sub.text = "#1 CHAMPION"
		_banner_sub.add_theme_color_override("font_color", Color("#22d3ee"))
		_banner_player.text = player_name
	else:
		_banner_title.text = "MATCH COMPLETE"
		_banner_title.add_theme_color_override("font_color", Color("#e2e8f0"))
		_banner_sub.text = "%s WINS!" % winner_name.to_upper()
		_banner_sub.add_theme_color_override("font_color", Color("#fb923c"))
		_banner_player.text = "%s  •  Rank #%d / %d" % [player_name, rank, total]

	var show_crowns := not is_draw
	_crown_left.visible = show_crowns
	_crown_right.visible = show_crowns
	_relayout()
	_animate_banner_in()


func show_results(summary: Dictionary) -> void:
	_last_payload = summary.duplicate(true)
	_results_shown = true
	_results_collapsed = false
	visible = true
	_skip_btn.visible = false
	_floating_bar.visible = false
	_populate_results(summary)
	_relayout()
	_results_card.visible = true
	_results_card.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_results_card, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func hide_all() -> void:
	if _banner_tween != null and _banner_tween.is_running():
		_banner_tween.kill()
	_results_shown = false
	_results_collapsed = false
	visible = false
	_banner.visible = false
	_skip_btn.visible = false
	_results_card.visible = false
	_floating_bar.visible = false


func _animate_banner_in() -> void:
	if _banner_tween != null and _banner_tween.is_running():
		_banner_tween.kill()
	_banner.modulate.a = 0.0
	_banner.pivot_offset = _banner.size * 0.5
	_banner.scale = Vector2(0.86, 0.86)
	_banner_tween = create_tween().set_parallel(true)
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_banner_tween.tween_property(_banner, "scale", Vector2.ONE, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _build_banner() -> void:
	_banner = Panel.new()
	_banner.name = "VictoryBanner"
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_root.add_child(_banner)

	_banner_bg = VSKIN.BannerTrapezoid.new()
	_banner_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_child(_banner_bg)

	var crown_tex := _load_crown_texture()
	var sheen := ShaderMaterial.new()
	sheen.shader = BANNER_SHADER

	_crown_left = TextureRect.new()
	_crown_left.texture = crown_tex
	_crown_left.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_crown_left.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_crown_left.material = sheen
	_crown_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_child(_crown_left)

	_crown_right = TextureRect.new()
	_crown_right.texture = crown_tex
	_crown_right.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_crown_right.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_crown_right.material = sheen
	_crown_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_child(_crown_right)

	_banner_title = Label.new()
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SKIN.label_style(_banner_title)
	_banner_title.add_theme_font_size_override("font_size", 32)
	_banner.add_child(_banner_title)

	_banner_sub = Label.new()
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SKIN.label_style(_banner_sub)
	_banner_sub.add_theme_font_size_override("font_size", 18)
	_banner.add_child(_banner_sub)

	_banner_player = Label.new()
	_banner_player.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SKIN.label_style(_banner_player, false)
	_banner_player.add_theme_font_size_override("font_size", 14)
	_banner_player.add_theme_color_override("font_color", Color("#dbeafe"))
	_banner.add_child(_banner_player)


func _build_skip_button() -> void:
	_skip_btn = BUTTONS.slate_button(_root, "SkipCelebrationButton", "SKIP  >>", Rect2(0, 0, 140, 46), func():
		skip_requested.emit()
	, 16)
	_skip_btn.visible = false


func _build_results_card() -> void:
	var cw := 500.0
	var ch := 498.0
	_results_card = Panel.new()
	_results_card.name = "VictoryResultsCard"
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.025, 0.064, 0.118, 0.91)
	st.border_color = Color("#2f7194")
	st.set_border_width_all(2)
	st.set_corner_radius_all(10)
	st.shadow_color = Color(0.0, 0.0, 0.0, 0.72)
	st.shadow_size = 16
	_results_card.add_theme_stylebox_override("panel", st)
	_results_card.visible = false
	_root.add_child(_results_card)

	_card_chrome = VSKIN.CardChrome.new()
	_card_chrome.size = Vector2(cw, ch)
	_card_chrome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_results_card.add_child(_card_chrome)

	var hdr := UI.label(_results_card, "MATCH RESULTS", Rect2(56, 7, cw - 112.0, 34), 21, Color("#f4f9ff"), true, HORIZONTAL_ALIGNMENT_CENTER)
	SKIN.label_style(hdr)

	_card_close_btn = Button.new()
	_card_close_btn.name = "VictoryCloseCardButton"
	_card_close_btn.position = Vector2(cw - 42.0, 6.0)
	_card_close_btn.size = Vector2(34.0, 34.0)
	_card_close_btn.text = ""
	_card_close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_card_close_btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	_card_close_btn.add_theme_stylebox_override("hover", UI.style(Color(1, 1, 1, 0.10), Color("#38bdf8"), 6, 1))
	_card_close_btn.add_theme_stylebox_override("pressed", UI.style(Color(1, 1, 1, 0.18), Color("#38bdf8"), 6, 1))
	_card_close_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_card_close_btn.pressed.connect(func(): _set_results_collapsed(true))
	_results_card.add_child(_card_close_btn)
	VSKIN.icon_rect(_card_close_btn, VSKIN.svg_icon("close_x"), Rect2(7.0, 7.0, 20.0, 20.0))

	_player_box = UI.panel(_results_card, Rect2(18.0, 56.0, cw - 36.0, 74.0), Color(0.042, 0.108, 0.192, 0.94), Color("#2c6282"), 8, 1)
	_tiles_row = Control.new()
	_tiles_row.position = Vector2(18.0, 138.0)
	_tiles_row.size = Vector2(cw - 36.0, 66.0)
	_tiles_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_results_card.add_child(_tiles_row)

	# Compatibility container kept empty/hidden if any external helper queries it cleanly.
	_stats_rows = VBoxContainer.new()
	_stats_rows.visible = false
	_results_card.add_child(_stats_rows)

	_level_note = UI.label(_results_card, "", Rect2(18.0, 212.0, cw - 196.0, 22.0), 12, Color("#cde2f6"), true)
	SKIN.label_style(_level_note, false)
	_rank_tier_note = UI.label(_results_card, "", Rect2(cw - 178.0, 212.0, 160.0, 22.0), 11, Color("#8ab0ce"), true, HORIZONTAL_ALIGNMENT_RIGHT)
	SKIN.label_style(_rank_tier_note, false)

	_xp_track = UI.panel(_results_card, Rect2(18.0, 237.0, cw - 36.0, 13.0), Color(0.032, 0.088, 0.155, 0.96), Color("#2d678b"), 6, 1)
	_xp_fill = TextureRect.new()
	_xp_fill.position = Vector2(2.0, 2.0)
	_xp_fill.size = Vector2(24.0, 9.0)
	_xp_fill.texture = VSKIN.xp_gradient_tex()
	_xp_fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_xp_fill.stretch_mode = TextureRect.STRETCH_SCALE
	_xp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_xp_track.add_child(_xp_fill)

	var lb_hdr := UI.label(_results_card, "FINAL STANDINGS", Rect2(18.0, 260.0, cw - 36.0, 22.0), 14, Color("#f4f9ff"), true)
	SKIN.label_style(lb_hdr)
	UI.rect(_results_card, Rect2(18.0, 284.0, cw - 36.0, 1.0), Color("#265270"))

	_standings_rows = VBoxContainer.new()
	_standings_rows.position = Vector2(18.0, 290.0)
	_standings_rows.size = Vector2(cw - 36.0, 136.0)
	_standings_rows.add_theme_constant_override("separation", 5)
	_results_card.add_child(_standings_rows)

	_again_btn = BUTTONS.orange_button(_results_card, "VictoryPlayAgain", "PLAY AGAIN", Rect2(18.0, 434.0, 148.0, 48.0), func():
		replay_requested.emit()
	, 14)
	_lobby_btn = BUTTONS.slate_button(_results_card, "VictoryBackToLobby", "BACK TO LOBBY", Rect2(176.0, 434.0, 148.0, 48.0), func():
		lobby_requested.emit()
	, 13)
	_toggle_results_btn = BUTTONS.slate_button(_results_card, "VictoryHideResults", "HIDE RESULTS", Rect2(334.0, 434.0, 148.0, 48.0), func():
		_set_results_collapsed(true)
	, 13)


func _build_floating_bar() -> void:
	_floating_bar = Control.new()
	_floating_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floating_bar.visible = false
	_root.add_child(_floating_bar)

	_float_again_btn = BUTTONS.orange_button(_floating_bar, "FloatPlayAgain", "PLAY AGAIN", Rect2(0, 0, 152, 46), func():
		replay_requested.emit()
	, 15)
	_float_lobby_btn = BUTTONS.slate_button(_floating_bar, "FloatBackToLobby", "BACK TO LOBBY", Rect2(164, 0, 162, 46), func():
		lobby_requested.emit()
	, 14)
	_view_results_btn = BUTTONS.slate_button(_floating_bar, "ViewResultsButton", "VIEW RESULTS", Rect2(338, 0, 152, 46), func():
		_set_results_collapsed(false)
	, 14)


func _set_results_collapsed(collapsed: bool) -> void:
	_results_collapsed = collapsed
	_results_card.visible = not collapsed
	_floating_bar.visible = collapsed


func _populate_results(summary: Dictionary) -> void:
	for c in _player_box.get_children():
		c.queue_free()
	for c in _tiles_row.get_children():
		c.queue_free()
	for c in _standings_rows.get_children():
		c.queue_free()

	var rank := int(summary.get("rank", 1))
	var total := int(summary.get("total", 1))
	var p_name := String(summary.get("player_name", GameConfig.player_name))
	var p_kos := int(summary.get("player_kos", 0))
	var rewards: Dictionary = summary.get("rewards", {})
	var coins_earned := int(rewards.get("coins_gained", 0)) + int(rewards.get("bonus_coins", 0))
	var xp_earned := int(rewards.get("xp_gained", 0))
	var pw := _player_box.size.x

	# 1. Player Identity + Rank Crest Shield Box
	PROFILE.hex_avatar(_player_box, Rect2(12.0, 9.0, 56.0, 56.0), GameConfig.avatar_index)
	var p_lbl := UI.label(_player_box, p_name, Rect2(78.0, 11.0, pw - 230.0, 28.0), 19, UI.WHITE, true)
	SKIN.label_style(p_lbl)
	VSKIN.icon_rect(_player_box, VSKIN.svg_icon("shield_sm"), Rect2(78.0, 42.0, 18.0, 18.0))
	var tier_lbl := UI.label(_player_box, GameConfig.get_rank_title(), Rect2(100.0, 40.0, pw - 252.0, 22.0), 13, Color("#b6cee2"), false)
	SKIN.label_style(tier_lbl, false)

	var r_cap := UI.label(_player_box, "RANK", Rect2(pw - 178.0, 12.0, 92.0, 18.0), 11, Color("#9bb8d2"), true, HORIZONTAL_ALIGNMENT_RIGHT)
	SKIN.label_style(r_cap, false)
	var r_num := UI.label(_player_box, "#%d / %d" % [rank, total], Rect2(pw - 178.0, 30.0, 92.0, 28.0), 21, Color("#facc15") if rank == 1 else UI.WHITE, true, HORIZONTAL_ALIGNMENT_RIGHT)
	SKIN.label_style(r_num)

	var crest := VSKIN.icon_rect(_player_box, VSKIN.rank_crest_texture(rank), Rect2(pw - 76.0, 7.0, 62.0, 60.0))
	var crest_txt := UI.label(crest, str(rank), Rect2(0.0, 13.0, 62.0, 30.0), 22, Color("#fffbeb"), true, HORIZONTAL_ALIGNMENT_CENTER)
	SKIN.label_style(crest_txt)

	# 2. Three Stat Tiles (Knockouts, Coins Earned, XP Earned)
	var tw := (_tiles_row.size.x - 16.0) / 3.0
	var tile_specs := [
		["fist", "KNOCKOUTS:", "%d KO%s" % [p_kos, "" if p_kos == 1 else "s"], UI.WHITE],
		["coin", "COINS EARNED:", "+%d COINS" % coins_earned, Color("#ffd54f")],
		["xp", "XP EARNED:", "+%d XP" % xp_earned, Color("#e8f8ff")],
	]
	for ti in tile_specs.size():
		var sp: Array = tile_specs[ti]
		var tx := float(ti) * (tw + 8.0)
		var tile := UI.panel(_tiles_row, Rect2(tx, 0.0, tw, 64.0), Color(0.045, 0.115, 0.20, 0.94), Color("#2b5e7e"), 8, 1)
		VSKIN.icon_rect(tile, VSKIN.svg_icon(String(sp[0])), Rect2(8.0, 14.0, 36.0, 36.0))
		var tk := UI.label(tile, String(sp[1]), Rect2(48.0, 11.0, tw - 54.0, 18.0), 10, Color("#9bb8d2"), true)
		SKIN.label_style(tk, false)
		var tv := UI.label(tile, String(sp[2]), Rect2(48.0, 29.0, tw - 54.0, 24.0), 14, sp[3], true)
		SKIN.label_style(tv)

	# 3. XP Progress Bar & Level Note
	var lv_gain := int(rewards.get("levels_gained", 0))
	if lv_gain > 0:
		var unlocks: Array = rewards.get("unlocks", [])
		var u_txt := " — " + ", ".join(unlocks) if not unlocks.is_empty() else ""
		_level_note.text = "LEVEL UP! LV %d -> LV %d (+%d Coins)%s" % [int(rewards.get("old_level", GameConfig.player_level - lv_gain)), GameConfig.player_level, int(rewards.get("bonus_coins", 0)), u_txt]
		_level_note.add_theme_color_override("font_color", Color("#facc15"))
	else:
		_level_note.text = "XP PROGRESS: %s / %s XP" % [PROFILE.fmt_num(GameConfig.player_xp), PROFILE.fmt_num(GameConfig.player_xp_max)]
		_level_note.add_theme_color_override("font_color", Color("#d2e6fa"))
	_rank_tier_note.text = "(%s)" % GameConfig.get_rank_title().to_upper()
	var xp_frac := clampf(float(GameConfig.player_xp) / maxf(1.0, float(GameConfig.player_xp_max)), 0.04, 1.0)
	_xp_fill.size = Vector2(maxf(12.0, (_xp_track.size.x - 4.0) * xp_frac), 9.0)

	# 4. Final Standings (up to 4 rows, always highlighting the local player)
	var names: Array = summary.get("roster_names", [])
	var kills: Array = summary.get("roster_kills", [])
	var local_idx := int(summary.get("local_roster_idx", 0))
	var winner_idx := int(summary.get("winner_idx", 0))
	var order: Array[int] = []
	for i in names.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		if int(kills[a]) != int(kills[b]):
			return int(kills[a]) > int(kills[b])
		if a == winner_idx:
			return true
		if b == winner_idx:
			return false
		return a < b
	)
	var pick_positions: Array[int] = []
	var player_pos := order.find(local_idx)
	for pos_i in mini(4, order.size()):
		pick_positions.append(pos_i)
	if player_pos >= 4 and not pick_positions.is_empty():
		pick_positions[3] = player_pos

	var sw := _standings_rows.size.x
	for pos_i in pick_positions:
		var idx: int = order[pos_i]
		var is_local := idx == local_idx
		var is_win := idx == winner_idx
		var disp_name: String = p_name if is_local else String(names[idx])
		var row := Control.new()
		row.custom_minimum_size = Vector2(sw, 29.0)
		if is_local:
			UI.panel(row, Rect2(0.0, 0.0, sw, 29.0), Color(0.075, 0.23, 0.34, 0.92), Color("#22e6f5"), 6, 2)
		var badge_col := Color("#c9982b") if pos_i == 0 else (Color("#94a3b8") if pos_i == 1 else (Color("#a86238") if pos_i == 2 else Color("#334c66")))
		var badge := UI.panel(row, Rect2(8.0, 4.0, 22.0, 21.0), badge_col, Color("#f8fafc", 0.35), 11, 1)
		UI.label(badge, "%02d" % (pos_i + 1), Rect2(0.0, 0.0, 22.0, 21.0), 10, Color("#0a1420") if pos_i < 2 else UI.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
		var nm_lbl := UI.label(row, disp_name, Rect2(38.0, 2.0, sw - 164.0, 25.0), 14, Color("#e2f5ff") if is_local else (Color("#fde68a") if is_win else Color("#cbd5e1")), is_local or is_win)
		SKIN.label_style(nm_lbl, false)
		if is_win:
			VSKIN.icon_rect(row, VSKIN.svg_icon("crown"), Rect2(sw - 102.0, 5.0, 18.0, 18.0))
		var ko_lbl := UI.label(row, "%d KO%s" % [int(kills[idx]), "" if int(kills[idx]) == 1 else "s"], Rect2(sw - 80.0, 2.0, 70.0, 25.0), 14, Color("#facc15") if is_win else Color("#e2f5ff"), true, HORIZONTAL_ALIGNMENT_RIGHT)
		SKIN.label_style(ko_lbl, false)
		_standings_rows.add_child(row)

	var is_client := LanManager.is_online() and not LanManager.is_host()
	var play_label := "WAIT FOR HOST" if is_client else "PLAY AGAIN"
	for ab in [_again_btn, _float_again_btn]:
		if is_instance_valid(ab):
			ab.disabled = is_client
			ab.text = ""
			for ch in ab.get_children():
				if ch is Label:
					(ch as Label).text = play_label


func _relayout() -> void:
	if get_viewport() == null:
		return
	var vp := get_viewport().get_visible_rect().size
	var w := maxf(320.0, vp.x)
	var h := maxf(240.0, vp.y)

	var bw := clampf(w * 0.56, minf(360.0, w - 16.0), 660.0)
	var bh := 106.0
	_banner.position = Vector2((w - bw) * 0.5, 10.0)
	_banner.size = Vector2(bw, bh)
	_banner.pivot_offset = Vector2(bw * 0.5, bh * 0.5)
	_banner_bg.position = Vector2.ZERO
	_banner_bg.size = Vector2(bw, bh)
	_banner_bg.queue_redraw()
	_crown_left.position = Vector2(36.0, 24.0)
	_crown_left.size = Vector2(56.0, 56.0)
	_crown_right.position = Vector2(bw - 92.0, 24.0)
	_crown_right.size = Vector2(56.0, 56.0)
	_banner_title.position = Vector2(96.0, 10.0)
	_banner_title.size = Vector2(bw - 192.0, 38.0)
	_banner_sub.position = Vector2(96.0, 48.0)
	_banner_sub.size = Vector2(bw - 192.0, 26.0)
	_banner_player.position = Vector2(96.0, 74.0)
	_banner_player.size = Vector2(bw - 192.0, 24.0)

	_skip_btn.position = Vector2(w - 160.0, h - 66.0)
	_skip_btn.size = Vector2(140.0, 46.0)

	var cw := 500.0
	var ch := 498.0
	var card_sc := clampf(minf((w - 24.0) / cw, (h - 144.0) / ch), 0.58, 1.0)
	_results_card.size = Vector2(cw, ch)
	_results_card.scale = Vector2.ONE * card_sc
	var vis_w := cw * card_sc
	var vis_h := ch * card_sc
	if w >= 980.0:
		_results_card.position = Vector2(w - vis_w - 24.0, maxf(124.0, (h - vis_h) * 0.5 + 32.0))
	else:
		_results_card.position = Vector2((w - vis_w) * 0.5, maxf(124.0, h - vis_h - 18.0))
	var btn_gap := 10.0
	var bw3 := (cw - 36.0 - btn_gap * 2.0) / 3.0
	_again_btn.position = Vector2(18.0, 434.0)
	_again_btn.size = Vector2(bw3, 48.0)
	_lobby_btn.position = Vector2(18.0 + bw3 + btn_gap, 434.0)
	_lobby_btn.size = Vector2(bw3, 48.0)
	_toggle_results_btn.position = Vector2(18.0 + (bw3 + btn_gap) * 2.0, 434.0)
	_toggle_results_btn.size = Vector2(bw3, 48.0)

	var bar_w := minf(490.0, w - 20.0)
	var fb_gap := 10.0
	var fb_w := (bar_w - fb_gap * 2.0) / 3.0
	_floating_bar.position = Vector2((w - bar_w) * 0.5, h - 64.0)
	_floating_bar.size = Vector2(bar_w, 48.0)
	_float_again_btn.position = Vector2(0.0, 0.0)
	_float_again_btn.size = Vector2(fb_w, 46.0)
	_float_lobby_btn.position = Vector2(fb_w + fb_gap, 0.0)
	_float_lobby_btn.size = Vector2(fb_w, 46.0)
	_view_results_btn.position = Vector2((fb_w + fb_gap) * 2.0, 0.0)
	_view_results_btn.size = Vector2(fb_w, 46.0)


func _load_crown_texture() -> Texture2D:
	if ResourceLoader.exists(CROWN_ICON_PATH, "Texture2D"):
		var t := load(CROWN_ICON_PATH) as Texture2D
		if t != null:
			return t
	var abs_p := ProjectSettings.globalize_path(CROWN_ICON_PATH)
	if FileAccess.file_exists(abs_p):
		var img := Image.load_from_file(abs_p)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	var fb := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	fb.fill(Color("#facc15"))
	return ImageTexture.create_from_image(fb)
