extends Control
## Threaded scene loading with real progress and an error/retry state.
const UI := preload("res://scripts/menu_style.gd")
const ART := preload("res://assets/ui/loading_art.png")
const LOBBY := "res://scenes/Lobby3D.tscn"
const MATCH := "res://scenes/Match3D.tscn"

var _canvas: Control
var _bar: ProgressBar
var _status: Label
var _percent: Label
var _target: String
var _elapsed := 0.0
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
	var title_lbl := UI.label(_canvas, "PUNCH CAR", Rect2(0, 24, 1280, 74), 62, UI.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	var sub_lbl := UI.label(_canvas, "R O Y A L E", Rect2(0, 89, 1280, 45), 30, UI.CYAN, true, HORIZONTAL_ALIGNMENT_CENTER)
	_status = UI.label(_canvas, "PREPARING GARAGE" if _target == LOBBY else "PREPARING ARENA", Rect2(195, 565, 760, 34), 19, UI.WHITE, true)
	_percent = UI.label(_canvas, "0%", Rect2(975, 565, 110, 34), 19, UI.CYAN, true, HORIZONTAL_ALIGNMENT_RIGHT)
	_bar = ProgressBar.new()
	_bar.position = Vector2(195, 607)
	_bar.size = Vector2(890, 15)
	_bar.show_percentage = false
	_bar.max_value = 100.0
	_bar.add_theme_stylebox_override("background", UI.style(Color(0.05, 0.09, 0.16, 0.65), UI.CYAN, 5, 1))
	_bar.add_theme_stylebox_override("fill", UI.style(Color("#09bdd7"), UI.CYAN, 5, 1))
	_canvas.add_child(_bar)
	var tip_lbl := UI.label(_canvas, "Tip: Time your punches and watch out for the plasma pits.", Rect2(120, 641, 1040, 38), 16, Color("#e2e8f0"), false, HORIZONTAL_ALIGNMENT_CENTER)
	for lbl: Label in [title_lbl, sub_lbl, _status, _percent, tip_lbl]:
		lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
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
	_retry.hide()
	_status.text = "PREPARING GARAGE" if _target == LOBBY else "PREPARING ARENA"
	_bar.value = 0.0
	_percent.text = "0%"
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
	var value := 100.0 if state == ResourceLoader.THREAD_LOAD_LOADED else (float(progress[0]) * 100.0 if not progress.is_empty() else 0.0)
	_bar.value = value
	_percent.text = "%d%%" % int(value)
	if state == ResourceLoader.THREAD_LOAD_LOADED and _elapsed >= 1.35:
		var scene := ResourceLoader.load_threaded_get(_target) as PackedScene
		if scene == null:
			_fail()
			return
		_transitioning = true
		get_tree().change_scene_to_packed(scene)

func _fail() -> void:
	_failed = true
	_status.text = "COULD NOT LOAD — PLEASE RETRY"
	_retry.show()
