extends Control
## Threaded scene loading with real progress, punch-glove loader element, and retry state.
const UI := preload("res://scripts/menu_style.gd")
const ART := preload("res://assets/ui/loading_art.png")
const PUNCH_TEX := preload("res://assets/gameplay/hud/icon_punch.png")
const LOBBY := "res://scenes/Lobby3D.tscn"
const MATCH := "res://scenes/Match3D.tscn"
const TIPS := [
	"Tip: Time your punches and watch out for the plasma pits.",
	"Tip: Hold Punch to charge up a giant Super Punch!",
	"Tip: Use your held power before picking up another gift box.",
	"Tip: Drop Black Holes behind your car to trap chasing rivals!",
]

var _canvas: Control
var _bar: ProgressBar
var _punch_fx: PunchLoaderOverlay
var _status: Label
var _percent: Label
var _tip_lbl: Label
var _target: String
var _elapsed := 0.0
var _display_pct := 0.0
var _failed := false
var _transitioning := false
var _retry: Button

func _ready() -> void:
	_target = GameConfig.loading_target
	# Reset to lobby for future fresh launches; match loader is explicitly requested.
	GameConfig.loading_target = LOBBY
	var bg_tex := TextureRect.new()
	bg_tex.texture = ART
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg_tex)
	_canvas = Control.new()
	_canvas.size = Vector2(1280, 720)
	add_child(_canvas)
	_status = UI.label(_canvas, "PREPARING GARAGE" if _target == LOBBY else "PREPARING ARENA", Rect2(195, 558, 380, 34), 20, UI.WHITE, true)
	_percent = UI.label(_canvas, "0%", Rect2(540, 548, 200, 42), 28, UI.CYAN, true, HORIZONTAL_ALIGNMENT_CENTER)
	_bar = ProgressBar.new()
	_bar.position = Vector2(195, 598)
	_bar.size = Vector2(890, 16)
	_bar.show_percentage = false
	_bar.max_value = 100.0
	var bg_st := UI.style(Color(0.03, 0.08, 0.16, 0.72), Color("#2688a8"), 6, 2)
	_bar.add_theme_stylebox_override("background", bg_st)
	var fill_st := StyleBoxFlat.new()
	fill_st.bg_color = Color.TRANSPARENT
	_bar.add_theme_stylebox_override("fill", fill_st)
	_canvas.add_child(_bar)
	_punch_fx = PunchLoaderOverlay.new()
	_punch_fx.position = Vector2.ZERO
	_punch_fx.size = Vector2(1280, 720)
	_punch_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_punch_fx)
	var tip_txt: String = String(TIPS[0] if _target == LOBBY else TIPS[randi() % TIPS.size()])
	_tip_lbl = UI.label(_canvas, tip_txt, Rect2(120, 636, 1040, 36), 16, Color("#e2e8f0"), false, HORIZONTAL_ALIGNMENT_CENTER)
	for lbl: Label in [_status, _percent, _tip_lbl]:
		lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.90))
		lbl.add_theme_constant_override("shadow_offset_x", 2)
		lbl.add_theme_constant_override("shadow_offset_y", 2)
	_retry = UI.button(_canvas, "RetryButton", "RETRY LOADING", Rect2(500, 654, 280, 44), _request, false, 18, true)
	_retry.hide()
	get_viewport().size_changed.connect(_resize)
	_resize()
	_request()

func _resize() -> void:
	UI.fit_canvas(_canvas, get_viewport_rect().size)

func _request() -> void:
	_failed = false
	_elapsed = 0.0
	_display_pct = 0.0
	_retry.hide()
	if is_instance_valid(_tip_lbl):
		_tip_lbl.show()
	_status.text = "PREPARING GARAGE" if _target == LOBBY else "PREPARING ARENA"
	_bar.value = 0.0
	_percent.text = "0%"
	if is_instance_valid(_punch_fx):
		_punch_fx.progress = 0.0
		_punch_fx.queue_redraw()
	var err := ResourceLoader.load_threaded_request(_target)
	if err != OK and err != ERR_BUSY:
		_fail()

func _process(delta: float) -> void:
	if _failed or _transitioning:
		return
	_elapsed += delta
	var progress: Array = []
	var state := ResourceLoader.load_threaded_get_status(_target, progress)
	if state == ResourceLoader.THREAD_LOAD_FAILED or state == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		_fail()
		return
	var loaded_now := state == ResourceLoader.THREAD_LOAD_LOADED
	var real_val := 100.0 if loaded_now else (float(progress[0]) * 100.0 if not progress.is_empty() else 0.0)
	var paced_cap := clampf(_elapsed / 1.25, 0.0, 1.0) * 100.0
	var target_pct := minf(real_val, paced_cap) if loaded_now else minf(real_val, maxf(paced_cap * 0.85, real_val))
	_display_pct = move_toward(_display_pct, target_pct, delta * 140.0)
	_bar.value = _display_pct
	_percent.text = "%d%%" % int(round(_display_pct))
	if is_instance_valid(_punch_fx):
		_punch_fx.progress = _display_pct / 100.0
		_punch_fx.time = _elapsed
		_punch_fx.queue_redraw()
	if loaded_now and _elapsed >= 1.35 and _display_pct >= 99.5:
		var scene := ResourceLoader.load_threaded_get(_target) as PackedScene
		if scene == null:
			_fail()
			return
		_transitioning = true
		get_tree().change_scene_to_packed(scene)

func _fail() -> void:
	_failed = true
	_status.text = "COULD NOT LOAD — PLEASE RETRY"
	if is_instance_valid(_tip_lbl):
		_tip_lbl.hide()
	_retry.show()


class PunchLoaderOverlay extends Control:
	const GLOVE := preload("res://assets/gameplay/hud/icon_punch.png")
	var progress := 0.0
	var time := 0.0

	func _draw() -> void:
		var bx := 197.0
		var by := 600.0
		var bw := 886.0
		var bh := 12.0
		var cy := by + bh * 0.5
		var p := clampf(progress, 0.0, 1.0)
		var fill_w := bw * p
		var tip_x := bx + fill_w
		if fill_w > 2.0:
			draw_rect(Rect2(bx, by - 4.0, fill_w, bh + 8.0), Color(0.05, 0.82, 1.0, 0.24))
			draw_rect(Rect2(bx, by, fill_w, bh), Color("#0cc5e3"))
			draw_rect(Rect2(bx, by + 3.0, fill_w, bh - 6.0), Color("#b8f7ff"))
		# Spring coils + boxing glove punching forward along the loading bar
		var jab := sin(time * 12.0) * 2.5 if p > 0.02 and p < 0.99 else 0.0
		var gx := clampf(tip_x + jab, bx + 12.0, bx + bw)
		if fill_w > 18.0:
			for c in 4:
				var cx := gx - 28.0 - float(c) * 7.5
				if cx > bx + 4.0:
					draw_rect(Rect2(cx, cy - 9.0, 4.0, 18.0), Color("#94a3b8"))
					draw_rect(Rect2(cx + 1.0, cy - 7.0, 1.5, 14.0), Color("#f8fafc"))
		var gsize := Vector2(62.0, 62.0)
		draw_texture_rect(GLOVE, Rect2(Vector2(gx - gsize.x * 0.45, cy - gsize.y * 0.5), gsize), false)
		# Glowing cyan/white impact spark flare at the glove tip
		var flare_c := Vector2(gx + 22.0, cy)
		var pulse := 0.75 + 0.25 * sin(time * 16.0)
		draw_circle(flare_c, 15.0 * pulse, Color(0.35, 0.92, 1.0, 0.28))
		draw_circle(flare_c, 6.0 * pulse, Color(0.92, 0.99, 1.0, 0.85))
		for i in 6:
			var ang := float(i) * PI / 3.0 + time * 1.8
			var dir := Vector2(cos(ang), sin(ang))
			draw_line(flare_c + dir * 4.0, flare_c + dir * (18.0 * pulse), Color(0.75, 0.97, 1.0, 0.85), 2.0, true)
