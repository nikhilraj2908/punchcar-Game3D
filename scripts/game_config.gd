extends Node
## Global configuration, customization presets, and 9 tactical power definitions for Punch Arena 3D.

enum GameMode { BLITZ_3MIN, KILL_RACE_10, LAST_CAR_STANDING }
enum CameraStyle { SMASH_3D, ACTION, ISO_25D }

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

const POWER_DURATION := 5.0
const UPGRADE_POOL := 6
const UPGRADE_MAX := 5

const MODES := [
	{"id": GameMode.BLITZ_3MIN, "title": "3-Min Blitz", "desc": "180s • Unlimited revives • Most KOs wins", "duration": 180.0, "target_kills": 999},
	{"id": GameMode.KILL_RACE_10, "title": "10-Kill Race", "desc": "Unlimited revives • First to 10 KOs wins", "duration": 420.0, "target_kills": 10},
	{"id": GameMode.LAST_CAR_STANDING, "title": "Last Car Standing", "desc": "1 Life • Shrinking Ring • Last wins", "duration": 240.0, "target_kills": 999},
]

const CHASSIS := [
	{"id": "sports", "name": "Plasma GT", "hull_width": 3.1, "hull_len": 4.7},
	{"id": "bulky", "name": "Cyber Raptor", "hull_width": 3.45, "hull_len": 4.8},
	{"id": "buggy", "name": "Volt Buggy", "hull_width": 2.75, "hull_len": 4.4},
	{"id": "tank", "name": "Iron Titan", "hull_width": 3.55, "hull_len": 5.0},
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
]

const FLEET := [
	{"name":"Cyber Raptor", "body":1, "paint":1, "wheel":1, "glove":0, "trail":0},
	{"name":"Brute Gold", "body":1, "paint":6, "wheel":3, "glove":0, "trail":1},
	{"name":"Volt Buggy", "body":2, "paint":2, "wheel":0, "glove":0, "trail":0},
	{"name":"Iron Titan", "body":3, "paint":7, "wheel":0, "glove":0, "trail":1},
	{"name":"Plasma Viper", "body":0, "paint":4, "wheel":1, "glove":0, "trail":2},
	{"name":"Crimson Fury", "body":0, "paint":0, "wheel":0, "glove":0, "trail":1},
]

const WHEELS := [
	{"id": "knobby", "name": "Off-Road", "rim": Color("#cbd5e1"), "neon": false, "rear_scale": 1.05},
	{"id": "neon", "name": "Cyber Neon", "rim": Color("#22d3ee"), "neon": true, "rear_scale": 1.0},
	{"id": "slick", "name": "Racing Slick", "rim": Color("#f97316"), "neon": false, "rear_scale": 1.0},
	{"id": "gold", "name": "Gold Dish", "rim": Color("#facc15"), "neon": true, "rear_scale": 1.06},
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
	PowerType.IRON_SHIELD: {"name": "Punch Immunity", "short": "IMMUNITY", "icon": "🛡️", "color": Color("#38bdf8"), "duration": POWER_DURATION, "desc": "Sky-blue shield cover makes you immune to punches for 5s"},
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
	{"id": "rooftop", "name": "Rooftop", "sky_top": Color("#1a1033"), "sky_hor": Color("#3b1d5e"), "floor": Color("#262238"), "accent": Color("#ec4899"), "pit": Color("#f43f5e")},
	{"id": "glacier", "name": "Ice Glacier", "sky_top": Color("#0c2b48"), "sky_hor": Color("#7dd3fc"), "floor": Color("#335370"), "accent": Color("#67e8f9"), "pit": Color("#38bdf8")},
	{"id": "volcano", "name": "Volcano", "sky_top": Color("#2a0a0a"), "sky_hor": Color("#7c2d12"), "floor": Color("#291c1a"), "accent": Color("#fb923c"), "pit": Color("#ef4444")},
	{"id": "skydeck", "name": "Sky Deck", "sky_top": Color("#087aff"), "sky_hor": Color("#a3e4ff"), "floor": Color("#c2cdd6"), "accent": Color("#0087ec"), "pit": Color("#ff750e")},
]

var loading_target: String = "res://scenes/Lobby3D.tscn"

var mode_index: int = 0
var arena_index: int = 0
var fleet_index: int = 0
var bot_count: int = 11
var camera_style: int = CameraStyle.SMASH_3D
var auto_accelerate: bool = true
var muted: bool = false

var player_name: String = "DavidDrift"
var player_level: int = 12
var player_xp: int = 1240
var player_xp_max: int = 2000
var coins: int = 230
var daily_claimed: bool = false

var body_index: int = 1
var paint_index: int = 1
var wheel_index: int = 1
var glove_index: int = 0
var trail_index: int = 0

var upg_speed: int = 2
var upg_punch: int = 2
var upg_turn: int = 2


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
	return maxi(0, UPGRADE_POOL - get_used_upgrade_points())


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
	return true


func select_fleet(idx: int) -> void:
	fleet_index = clampi(idx, 0, FLEET.size() - 1)
	var preset: Dictionary = FLEET[fleet_index]
	body_index = preset["body"]
	paint_index = preset["paint"]
	wheel_index = preset["wheel"]
	glove_index = preset["glove"]
	trail_index = preset["trail"]
