extends Node
## Global configuration, customization presets, and 9 tactical power definitions for Punch Arena 3D.

enum GameMode { BLITZ_3MIN, KILL_RACE_10, LAST_CAR_STANDING }
enum CameraStyle { SMASH_3D, ACTION, ISO_25D }
enum BotDifficulty { EASY, MEDIUM, HARD }

const DIFFICULTIES := [
	{"id": BotDifficulty.EASY, "title": "EASY", "tag": "(Default)", "desc": "Relaxed bots with lower HP and slower punches", "max_hp": 65.0, "speed_mult": 0.78, "turn_mult": 0.80, "dmg_mult": 0.55, "kb_mult": 0.75, "punch_cd": 0.90, "power_chance": 0.020, "decision_cd": 0.14, "aggro_bonus": 22.0, "bot_spd": 0, "bot_pnc": 0, "bot_trn": 0},
	{"id": BotDifficulty.MEDIUM, "title": "MEDIUM", "tag": "(Balanced)", "desc": "Competitive arena bots with steady reactions", "max_hp": 90.0, "speed_mult": 0.94, "turn_mult": 0.95, "dmg_mult": 0.88, "kb_mult": 0.92, "punch_cd": 0.35, "power_chance": 0.055, "decision_cd": 0.08, "aggro_bonus": 0.0, "bot_spd": 1, "bot_pnc": 0, "bot_trn": 1},
	{"id": BotDifficulty.HARD, "title": "HARD", "tag": "(Pro)", "desc": "Full-speed aggressive bots with rapid strikes", "max_hp": 115.0, "speed_mult": 1.06, "turn_mult": 1.08, "dmg_mult": 1.12, "kb_mult": 1.06, "punch_cd": 0.04, "power_chance": 0.095, "decision_cd": 0.05, "aggro_bonus": -12.0, "bot_spd": 2, "bot_pnc": 1, "bot_trn": 2},
]

enum PowerType {
	NONE,
	TRAP_CIRCLE,
	TYRE_JAM,
	PIT_HOVER,
	PUNCH_LOCK,
	GIANT_GLOVE,
	SPIN_360,
	IRON_SHIELD,
	BULLDOZER,
	DRONE_PUNCH,
	MACHINE_GUN,
}

const EXIT_MODAL := preload("res://scripts/exit_confirm_modal.gd")
const UI_STYLE := preload("res://scripts/menu_style.gd")
const SAVE_PATH := "user://save.cfg"
const POWER_DURATION := 5.0
const UPGRADE_POOL := 6
const UPGRADE_MAX := 5
const UPGRADE_TOTAL_CAP := 15

const MODES := [
	{"id": GameMode.BLITZ_3MIN, "title": "3-Min Blitz", "desc": "180s • Unlimited revives • Most KOs wins", "duration": 180.0, "target_kills": 999},
	{"id": GameMode.KILL_RACE_10, "title": "10-Kill Race", "desc": "Unlimited revives • First to 10 KOs wins", "duration": 420.0, "target_kills": 10},
	{"id": GameMode.LAST_CAR_STANDING, "title": "Last Car Standing", "desc": "1 Life • Shrinking Ring • Last wins", "duration": 240.0, "target_kills": 999},
]

const CHASSIS := [
	{"id": "sports", "name": "Plasma GT", "hull_width": 3.1, "hull_len": 4.7, "model_idx": 0, "kit": ""},
	{"id": "bulky", "name": "Cyber Raptor", "hull_width": 3.45, "hull_len": 4.8, "model_idx": 1, "kit": ""},
	{"id": "buggy", "name": "Volt Buggy", "hull_width": 2.75, "hull_len": 4.4, "model_idx": 2, "kit": ""},
	{"id": "tank", "name": "Iron Titan", "hull_width": 3.55, "hull_len": 5.0, "model_idx": 3, "kit": ""},
	{"id": "aero_gt", "name": "Phantom GT", "hull_width": 3.15, "hull_len": 4.9, "model_idx": 0, "kit": "aero"},
	{"id": "baja_striker", "name": "Solar Striker", "hull_width": 2.85, "hull_len": 4.55, "model_idx": 2, "kit": "baja"},
	{"id": "apex_horizon", "name": "Apex Horizon", "hull_width": 3.65, "hull_len": 5.1, "model_idx": 3, "kit": "horizon"},
	{"id": "punch_muscle", "name": "Punch Muscle", "hull_width": 3.70, "hull_len": 6.10, "model_idx": 9, "kit": "muscle"},
]

const PAINTS := [
	{
		"name": "Crimson Fury",
		"primary": Color("#ef4444"),
		"secondary": Color("#991b1b"),
		"stripe": Color("#fef08a"),
		"visor": Color("#38bdf8"),
		"glow": Color("#fb7185"),
	},
	{
		"name": "Cyber Cobalt",
		"primary": Color("#0bc9e6"),
		"secondary": Color("#075070"),
		"stripe": Color("#e0f2fe"),
		"visor": Color("#fbbf24"),
		"glow": Color("#19e5ff"),
	},
	{
		"name": "Volt Toxic",
		"primary": Color("#84cc16"),
		"secondary": Color("#3f6212"),
		"stripe": Color("#f8fafc"),
		"visor": Color("#22d3ee"),
		"glow": Color("#a3e635"),
	},
	{
		"name": "Solar Blaze",
		"primary": Color("#f97316"),
		"secondary": Color("#9a3412"),
		"stripe": Color("#fef08a"),
		"visor": Color("#38bdf8"),
		"glow": Color("#fb923c"),
	},
	{
		"name": "Plasma Violet",
		"primary": Color("#891fe5"),
		"secondary": Color("#4c117e"),
		"stripe": Color("#f0abfc"),
		"visor": Color("#22d3ee"),
		"glow": Color("#c084fc"),
	},
	{
		"name": "Emerald Strike",
		"primary": Color("#10b981"),
		"secondary": Color("#065f46"),
		"stripe": Color("#d1fae5"),
		"visor": Color("#facc15"),
		"glow": Color("#34d399"),
	},
	{"name": "Brute Gold", "primary": Color("#ffb51a"), "secondary": Color("#734105"), "stripe": Color("#fff2ae"), "visor": Color("#ffc331"), "glow": Color("#ffc331")},
	{"name": "Iron Titan", "primary": Color("#717f98"), "secondary": Color("#27334c"), "stripe": Color("#efa322"), "visor": Color("#fbbf24"), "glow": Color("#fbbf24")},
	{"name": "Chrome Phantom", "primary": Color("#1f2937"), "secondary": Color("#cbd5e1"), "stripe": Color("#38bdf8"), "visor": Color("#7dd3fc"), "glow": Color("#38bdf8")},
	{"name": "Gold Horizon", "primary": Color("#991b1b"), "secondary": Color("#fbbf24"), "stripe": Color("#fef08a"), "visor": Color("#fde047"), "glow": Color("#fb923c")},
]

const FLEET := [
	{"name":"Cyber Raptor", "body":1, "paint":1, "wheel":1, "glove":0, "trail":0},
	{"name":"Brute Gold", "body":1, "paint":6, "wheel":3, "glove":0, "trail":1},
	{"name":"Volt Buggy", "body":2, "paint":2, "wheel":0, "glove":0, "trail":0},
	{"name":"Iron Titan", "body":3, "paint":7, "wheel":0, "glove":0, "trail":1},
	{"name":"Plasma Viper", "body":0, "paint":4, "wheel":1, "glove":0, "trail":2},
	{"name":"Crimson Fury", "body":0, "paint":0, "wheel":0, "glove":0, "trail":1},
	{"name":"Phantom GT", "body":4, "paint":4, "wheel":6, "glove":0, "trail":2},
	{"name":"Solar Striker", "body":5, "paint":6, "wheel":5, "glove":0, "trail":1},
	{"name":"Apex Horizon", "body":6, "paint":1, "wheel":4, "glove":0, "trail":0},
	{"name":"Punch Muscle", "body":7, "paint":0, "wheel":0, "glove":0, "trail":1},
]

const WHEELS := [
	{"id": "knobby", "name": "Off-Road", "rim": Color("#cbd5e1"), "neon": false, "rear_scale": 1.05, "base": "offroad", "addon": ""},
	{"id": "neon", "name": "Cyber Neon", "rim": Color("#22d3ee"), "neon": true, "rear_scale": 1.0, "base": "offroad", "addon": ""},
	{"id": "slick", "name": "Racing Slick", "rim": Color("#dce5f0"), "neon": false, "rear_scale": 1.0, "base": "slick", "addon": ""},
	{"id": "gold", "name": "Gold Dish", "rim": Color("#f3b21b"), "neon": false, "rear_scale": 1.06, "base": "slick", "addon": ""},
	{"id": "volt", "name": "Toxic Volt", "rim": Color("#84cc16"), "neon": true, "rear_scale": 1.04, "base": "offroad", "addon": "volt"},
	{"id": "inferno", "name": "Inferno Magma", "rim": Color("#f97316"), "neon": true, "rear_scale": 1.04, "base": "slick", "addon": "inferno"},
	{"id": "plasma", "name": "Plasma Orbit", "rim": Color("#c084fc"), "neon": true, "rear_scale": 1.02, "base": "slick", "addon": "plasma"},
	{"id": "spike", "name": "Titanium Spike", "rim": Color("#e2e8f0"), "neon": false, "rear_scale": 1.08, "base": "offroad", "addon": "spike"},
]

const CELEBRATIONS := [
	{"id": "punch", "name": "Victory Punch", "short": "VICTORY PUNCH", "desc": "Signature hop, twin sky uppercuts & celebratory wheelie", "accent": Color("#facc15"), "badge": "BOXING"},
	{"id": "donut", "name": "Tornado Donut", "short": "TORNADO DONUT", "desc": "720 deg burnout spin with blazing twin nitro jets", "accent": Color("#22d3ee"), "badge": "DRIFT"},
	{"id": "stunt", "name": "Rocket Stunt", "short": "ROCKET STUNT", "desc": "Sky-high 360 deg airborne spin flip & slam shockwave", "accent": Color("#fb923c"), "badge": "STUNT"},
	{"id": "barrage", "name": "360° Barrage", "short": "360° BARRAGE", "desc": "Deploys all 4 gloves at once in a spinning punch storm", "accent": Color("#c084fc"), "badge": "360°"},
	{"id": "inferno", "name": "Nitro Inferno", "short": "NITRO INFERNO", "desc": "Fierce drift fishtails, double flare nitro & champ salute", "accent": Color("#f43f5e"), "badge": "TURBO"},
]

const GLOVES := [
	{
		"id": "red", "name": "Classic Red",
		"color": Color("#d61620"), "cuff": Color("#b8111a"), "seam": Color("#141820"),
		"rim": Color("#1c222b"), "metal": 0.08, "rough": 0.22, "cuff_metal": 0.12, "glow": Color.BLACK,
	},
	{
		"id": "cyber", "name": "Cyber Cyan",
		"color": Color("#1a222d"), "cuff": Color("#2a3545"), "seam": Color("#00f0ff"),
		"rim": Color("#00f0ff"), "metal": 0.38, "rough": 0.26, "cuff_metal": 0.58, "glow": Color("#00f0ff"),
	},
	{
		"id": "spiked", "name": "Iron Spike",
		"color": Color("#262d36"), "cuff": Color("#1b2129"), "seam": Color("#10141a"),
		"rim": Color("#e8eff8"), "metal": 0.36, "rough": 0.28, "cuff_metal": 0.56, "glow": Color.BLACK,
	},
	{
		"id": "gold", "name": "Champ Gold",
		"color": Color("#f5bc16"), "cuff": Color("#dc9a08"), "seam": Color("#7c4e04"),
		"rim": Color("#fde047"), "metal": 0.68, "rough": 0.20, "cuff_metal": 0.65, "glow": Color.BLACK,
	},
]

const TRAILS := [
	{"id": "blue", "name": "Cyber Blue", "color": Color("#38bdf8"), "celebration": "fireworks"},
	{"id": "flame", "name": "Solar Flame", "color": Color("#fb923c"), "celebration": "confetti"},
	{"id": "plasma", "name": "Plasma Burst", "color": Color("#c084fc"), "celebration": "crown"},
]

const POWERS := {
	PowerType.TYRE_JAM: {"name": "Tire Jam", "short": "TIRE JAM", "icon": "🧊", "color": Color("#38bdf8"), "duration": POWER_DURATION, "desc": "Throws spike elements that jam rivals' tires for 5s"},
	PowerType.PUNCH_LOCK: {"name": "Punch Block", "short": "PUNCH BLOCK", "icon": "🔒", "color": Color("#f43f5e"), "duration": POWER_DURATION, "desc": "Blocks opponents from punching you for 5s while you punch freely"},
	PowerType.GIANT_GLOVE: {"name": "Power Gloves", "short": "POWER GLOVES", "icon": "🥊", "color": Color("#fb923c"), "duration": POWER_DURATION, "desc": "Increases glove size and punching power for 5s"},
	PowerType.SPIN_360: {"name": "360° Punch", "short": "360° PUNCH", "icon": "💫", "color": Color("#facc15"), "duration": POWER_DURATION, "desc": "Delivers powerful punches in all directions for 5s"},
	PowerType.IRON_SHIELD: {"name": "Immunity Shield", "short": "IMMUNITY", "icon": "🛡️", "color": Color("#38bdf8"), "duration": POWER_DURATION, "desc": "Hex energy dome blocks punches, gunfire, drone bombs & debuffs (except pits & black holes)"},
	PowerType.TRAP_CIRCLE: {"name": "Black Hole", "short": "BLACK HOLE", "icon": "🌀", "color": Color("#c084fc"), "duration": POWER_DURATION, "desc": "Creates a black hole circle behind your car for 5s"},
	PowerType.BULLDOZER: {"name": "Bulldozer Blade", "short": "BULLDOZER", "icon": "🚜", "color": Color("#eab308"), "duration": POWER_DURATION, "desc": "Attaches a bulldozer blade to push rivals away with power for 5s"},
	PowerType.DRONE_PUNCH: {"name": "Drone Punch", "short": "DRONE BOMB", "icon": "🚁", "color": Color("#ec4899"), "duration": POWER_DURATION, "desc": "Drone flies to rival cars and blasts everyone nearby for 5s"},
	PowerType.MACHINE_GUN: {"name": "Machine Gun", "short": "MACHINE GUN", "icon": "🔫", "color": Color("#10b981"), "duration": POWER_DURATION, "desc": "Mounts a rapid-fire machine gun on your car for 5s"},
	PowerType.PIT_HOVER: {"name": "Pit Safe Hover", "short": "PIT HOVER", "icon": "🛸", "color": Color("#34d399"), "duration": POWER_DURATION, "desc": "Hover over pits for 5s"},
}

const POWER_ORDER := [
	PowerType.TYRE_JAM,
	PowerType.PUNCH_LOCK,
	PowerType.GIANT_GLOVE,
	PowerType.SPIN_360,
	PowerType.IRON_SHIELD,
	PowerType.TRAP_CIRCLE,
	PowerType.BULLDOZER,
	PowerType.DRONE_PUNCH,
	PowerType.MACHINE_GUN,
]

const ARENAS := [
	{"id": "cyber", "name": "Cyber Colosseum", "sky_top": Color("#09162e"), "sky_hor": Color("#1e3a5f"), "floor": Color("#1f2e47"), "accent": Color("#22d3ee"), "pit": Color("#f97316")},
	{"id": "snes_battle", "name": "Battle Course 1", "sky_top": Color("#1d74e8"), "sky_hor": Color("#bce9ff"), "floor": Color("#5c4433"), "accent": Color("#facc15"), "pit": Color("#ef4444")},
	{"id": "glacier", "name": "Antarctica", "sky_top": Color("#14528d"), "sky_hor": Color("#bae6fd"), "floor": Color("#cfe8f8"), "accent": Color("#38bdf8"), "pit": Color("#0284c7")},
	{"id": "volcano", "name": "Volcano", "sky_top": Color("#110608"), "sky_hor": Color("#631f0e"), "floor": Color("#221b1d"), "accent": Color("#fb923c"), "pit": Color("#ef4444")},
	{"id": "skydeck", "name": "Sky Deck", "sky_top": Color("#087aff"), "sky_hor": Color("#a3e4ff"), "floor": Color("#6f7782"), "accent": Color("#f43f9e"), "pit": Color("#facc15")},
	{"id":"skatepark","name":"Skate Park","sky_top":Color("#2889ed"),"sky_hor":Color("#cdefff"),"floor":Color("#bbbfc4"),"accent":Color("#13d4ff"),"pit":Color("#ff7628")},
	{"id":"desert","name":"Desert","sky_top":Color("#3e92e4"),"sky_hor":Color("#f0d3aa"),"floor":Color("#dfaa70"),"accent":Color("#f59e0b"),"pit":Color("#9333ea")},
	{"id":"graveyard","name":"Graveyard","sky_top":Color("#1d1638"),"sky_hor":Color("#6c6e96"),"floor":Color("#245266"),"accent":Color("#f59e0b"),"pit":Color("#a855f7")},
]
const DEFAULT_ARENA_INDEX := 5
const ARENA_DISPLAY_ORDER := [5, 0, 1, 2, 3, 4, 6, 7]


static func cycle_arena_index(cur_idx: int, step: int) -> int:
	var pos := ARENA_DISPLAY_ORDER.find(cur_idx)
	if pos < 0:
		return DEFAULT_ARENA_INDEX
	return int(ARENA_DISPLAY_ORDER[posmod(pos + step, ARENA_DISPLAY_ORDER.size())])

var loading_target: String = "res://scenes/Lobby3D.tscn"

const PAINT_UNLOCK_RULES := {
	3: {"cost": 90, "req_level": 13},
	5: {"cost": 110, "req_level": 14},
	8: {"cost": 180, "req_level": 15},
	9: {"cost": 240, "req_level": 17},
}

const GLOVE_UNLOCK_RULES := {
	1: {"cost": 140, "req_level": 13},
	2: {"cost": 190, "req_level": 14},
}

const PERK_DEFS := {
	"armor": {
		"title": "Reinforced Bumper",
		"summary": "Raises Max HP each match",
		"tier_labels": ["100 HP", "115 HP", "130 HP", "150 HP"],
		"costs": [140, 240, 360],
		"req_levels": [12, 14, 16],
		"color": Color("#22c55e"),
	},
	"power": {
		"title": "Overclock Core",
		"summary": "Extends tactical power duration",
		"tier_labels": ["5.0s", "6.0s", "7.0s"],
		"costs": [160, 280],
		"req_levels": [12, 14],
		"color": Color("#38bdf8"),
	},
	"nitro": {
		"title": "Turbo Nitro",
		"summary": "Stronger speed boost & pad duration",
		"tier_labels": ["Base", "+15% Boost", "+30% Boost"],
		"costs": [150, 270],
		"req_levels": [12, 15],
		"color": Color("#fb923c"),
	},
	"tuning": {
		"title": "Extra Tuning Slot",
		"summary": "+1 permanent Garage Tuning Point",
		"tier_labels": ["+0 Pts", "+1 Pt", "+2 Pts", "+3 Pts"],
		"costs": [120, 200, 300],
		"req_levels": [12, 13, 14],
		"color": Color("#facc15"),
	},
	"bounty": {
		"title": "Trophy Bounty",
		"summary": "Boosts post-match Coins & XP earned",
		"tier_labels": ["1.0x", "1.25x", "1.50x"],
		"costs": [180, 320],
		"req_levels": [12, 15],
		"color": Color("#c084fc"),
	},
}

const PERK_ORDER := ["armor", "power", "nitro", "tuning", "bounty"]

var mode_index: int = 0
var arena_index: int = DEFAULT_ARENA_INDEX
var fleet_index: int = 0
var bot_count: int = 11
var bot_difficulty: int = BotDifficulty.EASY
var camera_style: int = CameraStyle.SMASH_3D
var auto_accelerate: bool = true
var muted: bool = false

var player_name: String = "DavidDrift"
var avatar_index: int = 0
var player_level: int = 12
var player_xp: int = 1240
var player_xp_max: int = 2000
var coins: int = 230
var daily_claimed: bool = false
var last_daily_date: String = ""
var total_matches: int = 0
var total_wins: int = 0
var total_kos: int = 0
var total_damage_dealt: int = 0
var best_win_streak: int = 0
var current_win_streak: int = 0
var fleet_match_counts: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
var _global_exit_layer: CanvasLayer = null
var _global_exit_opened_ms: int = 0

var body_index: int = 1
var paint_index: int = 1
var wheel_index: int = 1
var glove_index: int = 0
var trail_index: int = 0
var celebration_index: int = 0

var upg_speed: int = 2
var upg_punch: int = 2
var upg_turn: int = 2

var perk_armor: int = 0
var perk_power: int = 0
var perk_nitro: int = 0
var shop_tuning_bonus: int = 0
var perk_bounty: int = 0
var purchased_paints: Array[int] = []
var purchased_gloves: Array[int] = []


func _ready() -> void:
	var tree := get_tree()
	if tree != null:
		tree.set_quit_on_go_back(false)
		tree.set_auto_accept_quit(false)
	load_progress()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		prompt_exit_confirmation()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		var tree := get_tree()
		var cs := tree.current_scene if tree != null else null
		if cs == null or not cs.has_method("_handle_back_press"):
			prompt_exit_confirmation()


func _input(event: InputEvent) -> void:
	if not is_instance_valid(_global_exit_layer):
		return
	if EXIT_MODAL.is_back_input(event):
		if Time.get_ticks_msec() - _global_exit_opened_ms >= 350:
			dismiss_exit_confirmation()
		get_viewport().set_input_as_handled()


func prompt_exit_confirmation() -> void:
	var tree := get_tree()
	var cs := tree.current_scene if tree != null else null
	if cs != null and cs.has_method("open_exit_confirmation"):
		cs.call("open_exit_confirmation")
		return
	if is_instance_valid(_global_exit_layer):
		return
	_global_exit_opened_ms = Time.get_ticks_msec()
	_global_exit_layer = CanvasLayer.new()
	_global_exit_layer.layer = 120
	_global_exit_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_global_exit_layer)
	var vp_size := get_viewport().get_visible_rect().size
	if vp_size.x < 10.0 or vp_size.y < 10.0:
		vp_size = Vector2(1280.0, 720.0)
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.015, 0.025, 0.05, 0.84)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_global_exit_layer.add_child(backdrop)
	var canvas := Control.new()
	canvas.size = Vector2(1280.0, 720.0)
	canvas.mouse_filter = Control.MOUSE_FILTER_PASS
	_global_exit_layer.add_child(canvas)
	UI_STYLE.fit_canvas(canvas, vp_size)
	EXIT_MODAL.build_into(canvas, 1280.0, 720.0, dismiss_exit_confirmation, confirm_exit_game, "GlobalExitStayButton")


func dismiss_exit_confirmation() -> void:
	if is_instance_valid(_global_exit_layer):
		_global_exit_layer.queue_free()
		_global_exit_layer = null


func confirm_exit_game() -> void:
	save_progress()
	if LanManager.is_online():
		LanManager.leave_room()
	dismiss_exit_confirmation()
	var tree := get_tree()
	if tree != null:
		tree.quit()


func _is_automated_test() -> bool:
	for arg in OS.get_cmdline_args():
		if "tests/" in arg or "SmokeTest" in arg or "VisualTest" in arg or "repro_" in arg or "scratch" in arg or arg == "--script":
			return true
	return false


func get_rank_title(lvl: int = -1) -> String:
	var lv := player_level if lvl < 0 else lvl
	if lv >= 20:
		return "APEX CHAMPION"
	if lv >= 15:
		return "TURBO WARLORD"
	if lv >= 10:
		return "CYBER KNIGHT"
	if lv >= 5:
		return "ARENA STRIKER"
	return "ROOKIE BRAWLER"


func get_level_tuning_bonus() -> int:
	return maxi(0, player_level - 12)


func get_upgrade_pool() -> int:
	var base := mini(6, 2 + int(floor(float(player_level) / 3.0))) if player_level < 12 else (6 + get_level_tuning_bonus())
	return clampi(base + shop_tuning_bonus, 3, UPGRADE_TOTAL_CAP)


func get_power_color(p_type: int) -> Color:
	if POWERS.has(p_type):
		return POWERS[p_type]["color"]
	return Color("#38bdf8")


func get_power_name(p_type: int) -> String:
	if POWERS.has(p_type):
		return POWERS[p_type]["short"]
	return "NO POWER"


func get_power_icon(p_type: int) -> String:
	if POWERS.has(p_type):
		return POWERS[p_type]["icon"]
	return "⚡"


func get_used_upgrade_points() -> int:
	return upg_speed + upg_punch + upg_turn


func get_remaining_upgrade_points() -> int:
	return maxi(0, get_upgrade_pool() - get_used_upgrade_points())


func adjust_upgrade(stat: String, delta: int) -> bool:
	var cur := 0
	match stat:
		"speed":
			cur = upg_speed
		"punch":
			cur = upg_punch
		"turn":
			cur = upg_turn
		_:
			return false
	var nxt := cur + delta
	if nxt < 0 or nxt > UPGRADE_MAX:
		return false
	if delta > 0 and get_remaining_upgrade_points() < delta:
		return false
	match stat:
		"speed":
			upg_speed = nxt
		"punch":
			upg_punch = nxt
		"turn":
			upg_turn = nxt
	save_progress()
	return true


func is_paint_unlocked(idx: int) -> bool:
	if not PAINT_UNLOCK_RULES.has(idx):
		return true
	var req := int(PAINT_UNLOCK_RULES[idx]["req_level"])
	return player_level >= req or purchased_paints.has(idx)


func is_glove_unlocked(idx: int) -> bool:
	if not GLOVE_UNLOCK_RULES.has(idx):
		return true
	var req := int(GLOVE_UNLOCK_RULES[idx]["req_level"])
	return player_level >= req or purchased_gloves.has(idx)


func get_paint_unlock_info(idx: int) -> Dictionary:
	return PAINT_UNLOCK_RULES.get(idx, {})


func get_glove_unlock_info(idx: int) -> Dictionary:
	return GLOVE_UNLOCK_RULES.get(idx, {})


func buy_paint(idx: int) -> String:
	if idx < 0 or idx >= PAINTS.size():
		return "Invalid paint."
	if is_paint_unlocked(idx):
		paint_index = idx
		save_progress()
		return ""
	var rule: Dictionary = PAINT_UNLOCK_RULES.get(idx, {})
	var cost := int(rule.get("cost", 0))
	if coins < cost:
		return "Need %d Coins (you have %d)." % [cost, coins]
	coins -= cost
	if not purchased_paints.has(idx):
		purchased_paints.append(idx)
	paint_index = idx
	save_progress()
	return ""


func buy_glove(idx: int) -> String:
	if idx < 0 or idx >= GLOVES.size():
		return "Invalid glove."
	if is_glove_unlocked(idx):
		glove_index = idx
		save_progress()
		return ""
	var rule: Dictionary = GLOVE_UNLOCK_RULES.get(idx, {})
	var cost := int(rule.get("cost", 0))
	if coins < cost:
		return "Need %d Coins (you have %d)." % [cost, coins]
	coins -= cost
	if not purchased_gloves.has(idx):
		purchased_gloves.append(idx)
	glove_index = idx
	save_progress()
	return ""


func get_perk_tier(perk_id: String) -> int:
	match perk_id:
		"armor":
			return perk_armor
		"power":
			return perk_power
		"nitro":
			return perk_nitro
		"tuning":
			return shop_tuning_bonus
		"bounty":
			return perk_bounty
	return 0


func buy_perk(perk_id: String) -> String:
	if not PERK_DEFS.has(perk_id):
		return "Unknown upgrade."
	var def: Dictionary = PERK_DEFS[perk_id]
	var costs: Array = def["costs"]
	var reqs: Array = def["req_levels"]
	var cur := get_perk_tier(perk_id)
	if cur >= costs.size():
		return "Already at max tier!"
	var req_lvl := int(reqs[cur])
	if player_level < req_lvl:
		return "Requires Level %d." % req_lvl
	var cost := int(costs[cur])
	if coins < cost:
		return "Need %d Coins (you have %d)." % [cost, coins]
	coins -= cost
	match perk_id:
		"armor":
			perk_armor += 1
		"power":
			perk_power += 1
		"nitro":
			perk_nitro += 1
		"tuning":
			shop_tuning_bonus += 1
		"bounty":
			perk_bounty += 1
	save_progress()
	return ""


func get_player_max_hp() -> float:
	var table := [100.0, 115.0, 130.0, 150.0]
	return float(table[clampi(perk_armor, 0, table.size() - 1)])


func get_player_power_duration(base_dur: float = POWER_DURATION) -> float:
	var table := [0.0, 1.0, 2.0]
	return base_dur + float(table[clampi(perk_power, 0, table.size() - 1)])


func get_boost_duration_mult() -> float:
	var table := [1.0, 1.25, 1.5]
	return float(table[clampi(perk_nitro, 0, table.size() - 1)])


func get_boost_speed_bonus() -> float:
	var table := [0.0, 0.08, 0.16]
	return float(table[clampi(perk_nitro, 0, table.size() - 1)])


func get_reward_mult() -> float:
	var table := [1.0, 1.25, 1.5]
	return float(table[clampi(perk_bounty, 0, table.size() - 1)])


func select_fleet(idx: int) -> void:
	fleet_index = clampi(idx, 0, FLEET.size() - 1)
	var preset: Dictionary = FLEET[fleet_index]
	body_index = preset["body"]
	if is_paint_unlocked(int(preset["paint"])):
		paint_index = preset["paint"]
	wheel_index = preset["wheel"]
	if is_glove_unlocked(int(preset["glove"])):
		glove_index = preset["glove"]
	trail_index = preset["trail"]
	save_progress()


func claim_daily_reward() -> int:
	var today := Time.get_date_string_from_system()
	if daily_claimed and last_daily_date == today:
		return 0
	daily_claimed = true
	last_daily_date = today
	coins += 100
	save_progress()
	return 100


func get_win_rate_pct() -> int:
	if total_matches <= 0:
		return 0
	return int(round(100.0 * float(total_wins) / float(total_matches)))


func get_favorite_car_name() -> String:
	var best_idx := clampi(fleet_index, 0, FLEET.size() - 1)
	var best_cnt := 0
	for i in mini(FLEET.size(), fleet_match_counts.size()):
		if fleet_match_counts[i] > best_cnt:
			best_cnt = fleet_match_counts[i]
			best_idx = i
	return String(FLEET[best_idx]["name"])


func get_difficulty_spec() -> Dictionary:
	return DIFFICULTIES[clampi(bot_difficulty, 0, DIFFICULTIES.size() - 1)]


func get_celebration_name(idx: int = -1) -> String:
	var c_i := clampi(celebration_index if idx < 0 else idx, 0, CELEBRATIONS.size() - 1)
	return String(CELEBRATIONS[c_i]["name"])


func get_collection_summary() -> Dictionary:
	var chassis_u := FLEET.size()
	var wheel_u := WHEELS.size()
	var glove_u := 0
	for gi in GLOVES.size():
		if is_glove_unlocked(gi):
			glove_u += 1
	var trail_u := TRAILS.size()
	var paint_u := 0
	for pi in PAINTS.size():
		if is_paint_unlocked(pi):
			paint_u += 1
	var total := FLEET.size() + WHEELS.size() + GLOVES.size() + TRAILS.size()
	var unlocked := chassis_u + wheel_u + glove_u + trail_u
	var pct := int(round(100.0 * float(unlocked) / maxf(1.0, float(total))))
	return {
		"unlocked": unlocked,
		"total": total,
		"percent": pct,
		"chassis": chassis_u,
		"wheels": wheel_u,
		"gloves": glove_u,
		"trails": trail_u,
		"paints": paint_u,
	}


func get_next_level_unlock_text(lvl: int = -1) -> String:
	var nxt := (player_level if lvl < 0 else lvl) + 1
	var parts: Array[String] = ["+50 COINS"]
	if nxt > 12 and nxt <= 18:
		parts.append("+1 TUNING PT")
	for pi in PAINT_UNLOCK_RULES.keys():
		if int(PAINT_UNLOCK_RULES[pi]["req_level"]) == nxt:
			parts.append(String(PAINTS[int(pi)]["name"]).to_upper())
	for gi in GLOVE_UNLOCK_RULES.keys():
		if int(GLOVE_UNLOCK_RULES[gi]["req_level"]) == nxt:
			parts.append(String(GLOVES[int(gi)]["name"]).to_upper())
	return " • ".join(parts)


func award_match_rewards(rank: int, total: int, kos: int, damage_dealt: int = 0) -> Dictionary:
	var old_level := player_level
	var old_pool := get_upgrade_pool()
	var rank_coins := 40 if rank == 1 else (30 if rank == 2 else (25 if rank == 3 else 20))
	var rank_xp := 220 if rank == 1 else (160 if rank == 2 else (130 if rank == 3 else 100))
	var mult := get_reward_mult()
	var earned_coins := int(round(float(rank_coins + kos * 15) * mult))
	var earned_xp := int(round(float(rank_xp + kos * 45) * mult))
	coins += earned_coins
	player_xp += earned_xp
	total_matches += 1
	total_kos += kos
	total_damage_dealt += maxi(0, damage_dealt)
	if rank == 1:
		total_wins += 1
		current_win_streak += 1
		best_win_streak = maxi(best_win_streak, current_win_streak)
	else:
		current_win_streak = 0
	var f_idx := clampi(fleet_index, 0, FLEET.size() - 1)
	if fleet_match_counts.size() < FLEET.size():
		fleet_match_counts.resize(FLEET.size())
	fleet_match_counts[f_idx] += 1

	var levels_gained := 0
	var levelup_bonus_coins := 0
	var unlocks: Array[String] = []
	while player_xp >= player_xp_max:
		player_xp -= player_xp_max
		player_level += 1
		player_xp_max += 250
		levels_gained += 1
		levelup_bonus_coins += 50
		coins += 50
		for pi in PAINT_UNLOCK_RULES.keys():
			if int(PAINT_UNLOCK_RULES[pi]["req_level"]) == player_level:
				unlocks.append("%s Paint" % String(PAINTS[int(pi)]["name"]))
		for gi in GLOVE_UNLOCK_RULES.keys():
			if int(GLOVE_UNLOCK_RULES[gi]["req_level"]) == player_level:
				unlocks.append("%s Glove" % String(GLOVES[int(gi)]["name"]))
	var pool_gain := get_upgrade_pool() - old_pool
	if pool_gain > 0:
		unlocks.append("+%d Tuning Pt%s" % [pool_gain, "s" if pool_gain > 1 else ""])

	save_progress()
	return {
		"rank": rank,
		"total": total,
		"coins_gained": earned_coins,
		"bonus_coins": levelup_bonus_coins,
		"xp_gained": earned_xp,
		"old_level": old_level,
		"new_level": player_level,
		"levels_gained": levels_gained,
		"unlocks": unlocks,
	}


func _sanitize_loadout_and_upgrades() -> void:
	avatar_index = clampi(avatar_index, 0, 3)
	fleet_index = clampi(fleet_index, 0, FLEET.size() - 1)
	body_index = clampi(body_index, 0, CHASSIS.size() - 1)
	paint_index = clampi(paint_index, 0, PAINTS.size() - 1)
	if not is_paint_unlocked(paint_index):
		paint_index = 1
	wheel_index = clampi(wheel_index, 0, WHEELS.size() - 1)
	glove_index = clampi(glove_index, 0, GLOVES.size() - 1)
	if not is_glove_unlocked(glove_index):
		glove_index = 0
	trail_index = clampi(trail_index, 0, TRAILS.size() - 1)
	celebration_index = clampi(celebration_index, 0, CELEBRATIONS.size() - 1)
	mode_index = clampi(mode_index, 0, MODES.size() - 1)
	arena_index = clampi(arena_index, 0, ARENAS.size() - 1)
	camera_style = clampi(camera_style, 0, 2)
	upg_speed = clampi(upg_speed, 0, UPGRADE_MAX)
	upg_punch = clampi(upg_punch, 0, UPGRADE_MAX)
	upg_turn = clampi(upg_turn, 0, UPGRADE_MAX)
	var pool := get_upgrade_pool()
	while get_used_upgrade_points() > pool:
		if upg_turn >= upg_speed and upg_turn >= upg_punch and upg_turn > 0:
			upg_turn -= 1
		elif upg_punch >= upg_speed and upg_punch > 0:
			upg_punch -= 1
		elif upg_speed > 0:
			upg_speed -= 1
		else:
			break


func save_progress() -> void:
	if _is_automated_test():
		return
	var cfg := ConfigFile.new()
	cfg.set_value("profile", "player_name", player_name)
	cfg.set_value("profile", "avatar_index", avatar_index)
	cfg.set_value("profile", "player_level", player_level)
	cfg.set_value("profile", "player_xp", player_xp)
	cfg.set_value("profile", "player_xp_max", player_xp_max)
	cfg.set_value("profile", "coins", coins)
	cfg.set_value("profile", "last_daily_date", last_daily_date)
	cfg.set_value("profile", "total_matches", total_matches)
	cfg.set_value("profile", "total_wins", total_wins)
	cfg.set_value("profile", "total_kos", total_kos)
	cfg.set_value("profile", "total_damage_dealt", total_damage_dealt)
	cfg.set_value("profile", "best_win_streak", best_win_streak)
	cfg.set_value("profile", "current_win_streak", current_win_streak)
	cfg.set_value("profile", "fleet_match_counts", fleet_match_counts)

	cfg.set_value("loadout", "fleet_index", fleet_index)
	cfg.set_value("loadout", "body_index", body_index)
	cfg.set_value("loadout", "paint_index", paint_index)
	cfg.set_value("loadout", "wheel_index", wheel_index)
	cfg.set_value("loadout", "glove_index", glove_index)
	cfg.set_value("loadout", "trail_index", trail_index)
	cfg.set_value("loadout", "celebration_index", celebration_index)

	cfg.set_value("upgrades", "upg_speed", upg_speed)
	cfg.set_value("upgrades", "upg_punch", upg_punch)
	cfg.set_value("upgrades", "upg_turn", upg_turn)

	cfg.set_value("shop", "perk_armor", perk_armor)
	cfg.set_value("shop", "perk_power", perk_power)
	cfg.set_value("shop", "perk_nitro", perk_nitro)
	cfg.set_value("shop", "shop_tuning_bonus", shop_tuning_bonus)
	cfg.set_value("shop", "perk_bounty", perk_bounty)
	cfg.set_value("shop", "purchased_paints", purchased_paints)
	cfg.set_value("shop", "purchased_gloves", purchased_gloves)

	cfg.set_value("settings", "settings_version", 3)
	cfg.set_value("settings", "mode_index", mode_index)
	cfg.set_value("settings", "arena_index", arena_index)
	cfg.set_value("settings", "bot_count", bot_count)
	cfg.set_value("settings", "bot_difficulty", bot_difficulty)
	cfg.set_value("settings", "camera_style", camera_style)
	cfg.set_value("settings", "auto_accelerate", auto_accelerate)
	cfg.set_value("settings", "muted", muted)
	cfg.save(SAVE_PATH)


func load_progress() -> void:
	if _is_automated_test():
		return
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	player_name = String(cfg.get_value("profile", "player_name", player_name))
	if player_name.strip_edges().is_empty():
		player_name = "DavidDrift"
	avatar_index = clampi(int(cfg.get_value("profile", "avatar_index", 0)), 0, 3)
	player_level = maxi(1, int(cfg.get_value("profile", "player_level", player_level)))
	player_xp = maxi(0, int(cfg.get_value("profile", "player_xp", player_xp)))
	player_xp_max = maxi(250, int(cfg.get_value("profile", "player_xp_max", player_xp_max)))
	coins = maxi(0, int(cfg.get_value("profile", "coins", coins)))
	last_daily_date = String(cfg.get_value("profile", "last_daily_date", ""))
	daily_claimed = (last_daily_date == Time.get_date_string_from_system()) and not last_daily_date.is_empty()
	total_matches = maxi(0, int(cfg.get_value("profile", "total_matches", 0)))
	total_wins = maxi(0, int(cfg.get_value("profile", "total_wins", 0)))
	total_kos = maxi(0, int(cfg.get_value("profile", "total_kos", 0)))
	total_damage_dealt = maxi(0, int(cfg.get_value("profile", "total_damage_dealt", 0)))
	best_win_streak = maxi(0, int(cfg.get_value("profile", "best_win_streak", 0)))
	current_win_streak = maxi(0, int(cfg.get_value("profile", "current_win_streak", 0)))
	fleet_match_counts = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	var saved_fcounts = cfg.get_value("profile", "fleet_match_counts", [])
	if saved_fcounts is Array:
		for fi in mini(FLEET.size(), saved_fcounts.size()):
			fleet_match_counts[fi] = maxi(0, int(saved_fcounts[fi]))

	fleet_index = int(cfg.get_value("loadout", "fleet_index", fleet_index))
	body_index = int(cfg.get_value("loadout", "body_index", body_index))
	paint_index = int(cfg.get_value("loadout", "paint_index", paint_index))
	wheel_index = int(cfg.get_value("loadout", "wheel_index", wheel_index))
	glove_index = int(cfg.get_value("loadout", "glove_index", glove_index))
	trail_index = int(cfg.get_value("loadout", "trail_index", trail_index))
	celebration_index = int(cfg.get_value("loadout", "celebration_index", celebration_index))

	upg_speed = int(cfg.get_value("upgrades", "upg_speed", upg_speed))
	upg_punch = int(cfg.get_value("upgrades", "upg_punch", upg_punch))
	upg_turn = int(cfg.get_value("upgrades", "upg_turn", upg_turn))

	perk_armor = clampi(int(cfg.get_value("shop", "perk_armor", 0)), 0, 3)
	perk_power = clampi(int(cfg.get_value("shop", "perk_power", 0)), 0, 2)
	perk_nitro = clampi(int(cfg.get_value("shop", "perk_nitro", 0)), 0, 2)
	shop_tuning_bonus = clampi(int(cfg.get_value("shop", "shop_tuning_bonus", 0)), 0, 3)
	perk_bounty = clampi(int(cfg.get_value("shop", "perk_bounty", 0)), 0, 2)

	purchased_paints.clear()
	var saved_paints = cfg.get_value("shop", "purchased_paints", [])
	if saved_paints is Array:
		for p in saved_paints:
			purchased_paints.append(int(p))
	purchased_gloves.clear()
	var saved_gloves = cfg.get_value("shop", "purchased_gloves", [])
	if saved_gloves is Array:
		for g in saved_gloves:
			purchased_gloves.append(int(g))

	mode_index = int(cfg.get_value("settings", "mode_index", mode_index))
	var settings_ver := int(cfg.get_value("settings", "settings_version", 0))
	if settings_ver < 2:
		arena_index = DEFAULT_ARENA_INDEX
	else:
		arena_index = int(cfg.get_value("settings", "arena_index", DEFAULT_ARENA_INDEX))
	bot_count = int(cfg.get_value("settings", "bot_count", bot_count))
	if settings_ver < 3:
		bot_difficulty = BotDifficulty.EASY
	else:
		bot_difficulty = clampi(int(cfg.get_value("settings", "bot_difficulty", BotDifficulty.EASY)), 0, DIFFICULTIES.size() - 1)
	camera_style = int(cfg.get_value("settings", "camera_style", camera_style))
	if settings_ver < 1:
		auto_accelerate = true
	else:
		auto_accelerate = bool(cfg.get_value("settings", "auto_accelerate", auto_accelerate))
	muted = bool(cfg.get_value("settings", "muted", muted))
	_sanitize_loadout_and_upgrades()


func reset_progress(fresh_level_1: bool = false) -> void:
	purchased_paints.clear()
	purchased_gloves.clear()
	perk_armor = 0
	perk_power = 0
	perk_nitro = 0
	shop_tuning_bonus = 0
	perk_bounty = 0
	total_matches = 0
	total_wins = 0
	total_kos = 0
	total_damage_dealt = 0
	best_win_streak = 0
	current_win_streak = 0
	fleet_match_counts = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	celebration_index = 0
	daily_claimed = false
	last_daily_date = ""
	if fresh_level_1:
		player_level = 1
		player_xp = 0
		player_xp_max = 500
		coins = 50
		upg_speed = 1
		upg_punch = 1
		upg_turn = 1
	else:
		player_level = 12
		player_xp = 1240
		player_xp_max = 2000
		coins = 230
		upg_speed = 2
		upg_punch = 2
		upg_turn = 2
	select_fleet(0)
	_sanitize_loadout_and_upgrades()
	save_progress()

# Skate Park integration
