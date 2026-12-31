class_name ExitConfirmModal
extends RefCounted
## Shared Cyber-Garage themed "Exit Game?" confirmation popup.

const UI := preload("res://scripts/menu_style.gd")
const BUTTONS := preload("res://scripts/punchcar_buttons.gd")


static func is_back_input(event: InputEvent) -> bool:
	if event.is_action_pressed("ui_cancel"):
		return true
	if event is InputEventKey:
		var kev := event as InputEventKey
		if kev.pressed and not kev.echo and (kev.keycode == KEY_BACK or kev.keycode == KEY_ESCAPE):
			return true
	return false


static func build_into(parent: Control, w: float, h: float, stay_cb: Callable, exit_cb: Callable, stay_btn_name: String = "CloseHomeModal") -> Button:
	var mw := 520.0
	var mh := 264.0
	var mx := (w - mw) * 0.5
	var my := (h - mh) * 0.5

	UI.panel(parent, Rect2(mx, my, mw, mh), Color("#0d1b2c"), Color("#38bdf8"), 12, 2)
	UI.rect(parent, Rect2(mx + 26.0, my, 160.0, 3.0), UI.AMBER)
	UI.rect(parent, Rect2(mx + 24.0, my + 27.0, 4.0, 20.0), UI.AMBER)
	UI.label(parent, "EXIT GAME?", Rect2(mx + 38.0, my + 20.0, mw - 62.0, 32.0), 21, UI.CYAN, true)
	UI.rect(parent, Rect2(mx + 24.0, my + 60.0, mw - 48.0, 2.0), Color("#1b8eb0", 0.55))

	var msg := UI.label(parent, "Are you sure you want to exit the game?", Rect2(mx + 28.0, my + 82.0, mw - 56.0, 42.0), 19, UI.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var sub := UI.label(parent, "Your cars, coins, and match progress are saved.", Rect2(mx + 28.0, my + 124.0, mw - 56.0, 28.0), 14, Color("#93c5fd"), false, HORIZONTAL_ALIGNMENT_CENTER)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var stay_btn := BUTTONS.slate_button(parent, stay_btn_name, "STAY", Rect2(mx + 56.0, my + mh - 74.0, 186.0, 48.0), stay_cb, 17)
	BUTTONS.orange_button(parent, "ExitConfirmButton", "EXIT GAME", Rect2(mx + mw - 242.0, my + mh - 74.0, 186.0, 48.0), exit_cb, 17)
	stay_btn.grab_focus()
	return stay_btn
