extends CanvasLayer
class_name VictoryUI
## Top-center animated metallic Victory Banner, celebration SKIP button,
## and frosted Results card keeping the 3D winner visible behind/beside it.

const UI := preload("res://scripts/menu_style.gd")
const BUTTONS := preload("res://scripts/punchcar_buttons.gd")
const SKIN := preload("res://scripts/gameplay_hud_skin.gd")
const BANNER_SHADER := preload("res://assets/victory/shaders/victory_banner_glow.gdshader")
const CROWN_ICON_PATH := "res://assets/victory/ui/crown_trophy.png"

signal skip_requested
signal replay_requested
signal lobby_requested

var _root: Control
var _banner: Panel
var _banner_title: Label
var _banner_sub: Label
var _banner_player: Label
var _crown_left: TextureRect
var _crown_right: TextureRect
var _skip_btn: Button

var _results_card: Panel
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
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.085, 0.165, 0.90)
	style.border_color = Color("#facc15")
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	style.shadow_size = 12
	_banner.add_theme_stylebox_override("panel", style)
	_root.add_child(_banner)

	var top_bar := ColorRect.new()
	top_bar.color = Color("#22d3ee")
	top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 18
	top_bar.offset_right = -18
	top_bar.offset_top = 4
	top_bar.offset_bottom = 7
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_child(top_bar)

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
	_banner_sub.add_theme_font_size_override("font_size", 19)
	_banner.add_child(_banner_sub)

	_banner_player = Label.new()
	_banner_player.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SKIN.label_style(_banner_player, false)
	_banner_player.add_theme_font_size_override("font_size", 15)
	_banner_player.add_theme_color_override("font_color", Color("#f8fafc"))
	_banner.add_child(_banner_player)


func _build_skip_button() -> void:
	_skip_btn = BUTTONS.slate_button(_root, "SkipCelebrationButton", "SKIP  >>", Rect2(0, 0, 140, 46), func():
		skip_requested.emit()
	, 16)
	_skip_btn.visible = false


func _build_results_card() -> void:
	_results_card = Panel.new()
	_results_card.name = "VictoryResultsCard"
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.032, 0.082, 0.16, 0.88)
	st.border_color = Color("#22d3ee")
	st.set_border_width_all(2)
	st.set_corner_radius_all(14)
	st.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	st.shadow_size = 14
	_results_card.add_theme_stylebox_override("panel", st)
	_results_card.visible = false
	_root.add_child(_results_card)

	var hdr := Label.new()
	hdr.text = "MATCH RESULTS"
	hdr.position = Vector2(20, 14)
	hdr.size = Vector2(440, 30)
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	SKIN.label_style(hdr)
	hdr.add_theme_font_size_override("font_size", 22)
	hdr.add_theme_color_override("font_color", Color("#22d3ee"))
	_results_card.add_child(hdr)

	var rule := ColorRect.new()
	rule.color = Color("#f97316")
	rule.position = Vector2(24, 48)
	rule.size = Vector2(432, 2)
	_results_card.add_child(rule)

	_stats_rows = VBoxContainer.new()
	_stats_rows.position = Vector2(24, 58)
	_stats_rows.size = Vector2(432, 168)
	_stats_rows.add_theme_constant_override("separation", 4)
	_results_card.add_child(_stats_rows)

	_level_note = Label.new()
	_level_note.position = Vector2(20, 230)
	_level_note.size = Vector2(440, 38)
	_level_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	SKIN.label_style(_level_note, false)
	_level_note.add_theme_font_size_override("font_size", 14)
	_level_note.add_theme_color_override("font_color", Color("#facc15"))
	_results_card.add_child(_level_note)

	var lb_hdr := Label.new()
	lb_hdr.text = "FINAL STANDINGS"
	lb_hdr.position = Vector2(24, 272)
	lb_hdr.size = Vector2(432, 22)
	SKIN.label_style(lb_hdr)
	lb_hdr.add_theme_font_size_override("font_size", 14)
	lb_hdr.add_theme_color_override("font_color", Color("#fb923c"))
	_results_card.add_child(lb_hdr)

	_standings_rows = VBoxContainer.new()
	_standings_rows.position = Vector2(24, 296)
	_standings_rows.size = Vector2(432, 118)
	_standings_rows.add_theme_constant_override("separation", 2)
	_results_card.add_child(_standings_rows)

	_again_btn = BUTTONS.orange_button(_results_card, "VictoryPlayAgain", "PLAY AGAIN", Rect2(20, 426, 140, 48), func():
		replay_requested.emit()
	, 15)
	_lobby_btn = BUTTONS.slate_button(_results_card, "VictoryBackToLobby", "BACK TO LOBBY", Rect2(170, 426, 145, 48), func():
		lobby_requested.emit()
	, 14)
	_toggle_results_btn = BUTTONS.slate_button(_results_card, "VictoryHideResults", "HIDE RESULTS", Rect2(325, 426, 135, 48), func():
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
	for c in _stats_rows.get_children():
		c.queue_free()
	for c in _standings_rows.get_children():
		c.queue_free()

	var rank := int(summary.get("rank", 1))
	var total := int(summary.get("total", 1))
	var p_name := String(summary.get("player_name", GameConfig.player_name))
	var p_kos := int(summary.get("player_kos", 0))
	var score_txt := String(summary.get("final_score_text", "%d KOs" % p_kos))
	var rewards: Dictionary = summary.get("rewards", {})
	var coins_earned := int(rewards.get("coins_gained", 0)) + int(rewards.get("bonus_coins", 0))
	var xp_earned := int(rewards.get("xp_gained", 0))

	var rows := [
		["PLAYER NAME", p_name, Color.WHITE],
		["PLAYER RANK", "#%d / %d" % [rank, total], Color("#facc15") if rank == 1 else Color("#38bdf8")],
		["KNOCKOUTS", "%d" % p_kos, Color("#fb923c")],
		["FINAL SCORE", score_txt, Color("#22d3ee")],
		["COINS EARNED", "+%d COINS" % coins_earned, Color("#facc15")],
		["XP EARNED", "+%d XP  (LV %d)" % [xp_earned, GameConfig.player_level], Color("#34d399")],
	]
	for row in rows:
		var line := Control.new()
		line.custom_minimum_size = Vector2(432, 24)
		var kl: Label = UI.label(line, String(row[0]), Rect2(0, 0, 190, 24), 14, Color("#94a3b8"), true)
		kl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var vl: Label = UI.label(line, String(row[1]), Rect2(190, 0, 242, 24), 15, Color(row[2]), true, HORIZONTAL_ALIGNMENT_RIGHT)
		vl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_stats_rows.add_child(line)

	var lv_gain := int(rewards.get("levels_gained", 0))
	if lv_gain > 0:
		var unlocks: Array = rewards.get("unlocks", [])
		var u_txt := " — Unlocked: " + ", ".join(unlocks) if not unlocks.is_empty() else ""
		_level_note.text = "LEVEL UP! LV %d -> LV %d (+%d Bonus Coins)%s" % [int(rewards.get("old_level", GameConfig.player_level - lv_gain)), GameConfig.player_level, int(rewards.get("bonus_coins", 0)), u_txt]
		_level_note.add_theme_color_override("font_color", Color("#facc15"))
	else:
		_level_note.text = "XP Progress: %d / %d XP  (%s)" % [GameConfig.player_xp, GameConfig.player_xp_max, GameConfig.get_rank_title()]
		_level_note.add_theme_color_override("font_color", Color("#38bdf8"))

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
	for r in mini(5, order.size()):
		var idx: int = order[r]
		var disp_name: String = p_name if idx == local_idx else String(names[idx])
		var row_c := Color("#facc15") if idx == winner_idx else (Color("#22d3ee") if idx == local_idx else Color("#cbd5e1"))
		var entry_lbl := Label.new()
		entry_lbl.text = "%02d   %-16s   %d KOs" % [r + 1, disp_name, int(kills[idx])]
		SKIN.label_style(entry_lbl, false)
		entry_lbl.add_theme_font_size_override("font_size", 14)
		entry_lbl.add_theme_color_override("font_color", row_c)
		_standings_rows.add_child(entry_lbl)

	var is_client := LanManager.is_online() and not LanManager.is_host()
	for ab in [_again_btn, _float_again_btn]:
		if is_instance_valid(ab):
			ab.disabled = is_client
			ab.text = "WAIT FOR HOST" if is_client else "PLAY AGAIN"


func _relayout() -> void:
	if get_viewport() == null:
		return
	var vp := get_viewport().get_visible_rect().size
	var w := maxf(320.0, vp.x)
	var h := maxf(240.0, vp.y)

	var bw := clampf(w * 0.56, minf(340.0, w - 16.0), 660.0)
	var bh := 112.0
	_banner.position = Vector2((w - bw) * 0.5, 14.0)
	_banner.size = Vector2(bw, bh)
	_banner.pivot_offset = Vector2(bw * 0.5, bh * 0.5)
	_crown_left.position = Vector2(18.0, 22.0)
	_crown_left.size = Vector2(68.0, 68.0)
	_crown_right.position = Vector2(bw - 86.0, 22.0)
	_crown_right.size = Vector2(68.0, 68.0)
	_banner_title.position = Vector2(92.0, 12.0)
	_banner_title.size = Vector2(bw - 184.0, 40.0)
	_banner_sub.position = Vector2(92.0, 52.0)
	_banner_sub.size = Vector2(bw - 184.0, 28.0)
	_banner_player.position = Vector2(92.0, 80.0)
	_banner_player.size = Vector2(bw - 184.0, 24.0)

	_skip_btn.position = Vector2(w - 160.0, h - 66.0)
	_skip_btn.size = Vector2(140.0, 46.0)

	var cw := minf(480.0, w - 24.0)
	var ch := 488.0
	var card_sc := clampf((h - 146.0) / ch, 0.62, 1.0)
	_results_card.size = Vector2(cw, ch)
	_results_card.scale = Vector2.ONE * card_sc
	var vis_w := cw * card_sc
	var vis_h := ch * card_sc
	if w >= 980.0:
		_results_card.position = Vector2(w - vis_w - 24.0, maxf(132.0, (h - vis_h) * 0.5 + 32.0))
	else:
		_results_card.position = Vector2((w - vis_w) * 0.5, maxf(132.0, h - vis_h - 18.0))
	var btn_gap := 10.0
	var bw3 := (cw - 40.0 - btn_gap * 2.0) / 3.0
	_again_btn.position = Vector2(20.0, 426.0)
	_again_btn.size = Vector2(bw3, 48.0)
	_lobby_btn.position = Vector2(20.0 + bw3 + btn_gap, 426.0)
	_lobby_btn.size = Vector2(bw3, 48.0)
	_toggle_results_btn.position = Vector2(20.0 + (bw3 + btn_gap) * 2.0, 426.0)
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
