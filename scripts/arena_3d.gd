extends Node3D
class_name Arena3D
## 3D Cyber Colosseum Arena: sky dome, stadium bleachers, floodlights, cyber floor,
## 12 blast gates, diagonal overpass bridge, 5 plasma pits, trap vortices,
## L-barriers, bouncy tire stacks, breakable boost crates, speed pads, and 12 mystery boxes.

signal pit_entered(kart: Node3D, pit_pos: Vector3, owner_id: int)
signal mystery_collected(kart: Node3D, power_type: int)
signal mystery_blocked(kart: Node3D)
signal boost_pad_hit(kart: Node3D)
signal tire_bounced(kart: Node3D, away_dir: Vector3)
signal crate_smashed(kart: Node3D, crate_pos: Vector3)
signal tire_jam_triggered(kart: Node3D, trap_pos: Vector3)
signal mystery_state_changed(idx: int, active: bool, power_type: int)
signal crate_state_changed(idx: int, active: bool)

const VISUALS := preload("res://scripts/arena_visuals.gd")
const PILOT := preload("res://scripts/cyber_pilot.gd")
const UPGRADE := preload("res://scripts/arena_upgrade.gd")

const HALF_W := 175.0
const HALF_H := 120.0
const WALL_H := 9.0
const BRIDGE_Y := 7.4
const BRIDGE_ANGLE := PI / 5.0
const BRIDGE_HALF_W := 11.5
const BRIDGE_DECK_HALF_L := 38.0
const BRIDGE_RAMP_LEN := 24.0

# Cyber Colosseum visual contrast/tone modulation controls:
const CYBER_CONTRAST := 0.88
const CYBER_BRIGHTNESS := 1.04
const CYBER_SATURATION := 1.00
const CYBER_EXPOSURE := 0.96
const CYBER_AMBIENT_ENERGY := 0.92
const CYBER_SUN_ENERGY := 1.08
const CYBER_GLOW_INTENSITY := 0.22

var pits: Array[Dictionary] = []
var tire_jam_hazards: Array[Dictionary] = []
var mystery_boxes: Array[Dictionary] = []
var breakable_crates: Array[Dictionary] = []
var gate_positions: Array[Vector3] = []
var gate_yaws: Array[float] = []
var gate_shutters: Array[Dictionary] = []
var open_spawn_points: Array[Vector3] = []
var frenzy_mode: bool = false
var match_active := false
var network_authoritative := true

var _rng := RandomNumberGenerator.new()
var _time := 0.0
var _last_random_power := -1
var _cloud_group: Node3D
var _survival_ring: MeshInstance3D

@onready var geometry_root: Node3D = $Geometry
@onready var pits_root: Node3D = $Pits
@onready var crates_root: Node3D = $Crates


var skate_entry = null
var antarctica_entry = null
var volcano_entry = null
var snes_entry = null
var desert_entry = null
var graveyard_entry = null
static var active_instance: Arena3D = null

func _ready() -> void:
	active_instance = self
	_rng.randomize()
	_build_environment()
	var active_id: String = String(GameConfig.ARENAS[clampi(GameConfig.arena_index, 0, GameConfig.ARENAS.size() - 1)]["id"])
	if active_id == "snes_battle":
		snes_entry = preload("res://addons/snes_battle_entry/snes_battle.gd").new()
		add_child(snes_entry)
		snes_entry.build(self)
		_build_mystery_boxes()
		_build_survival_ring()
		return
	if active_id == "glacier":
		antarctica_entry = preload("res://addons/antarctica_entry/antarctica.gd").new()
		add_child(antarctica_entry)
		antarctica_entry.build(self)
		UPGRADE.scenery(self,2)
		_build_mystery_boxes()
		_build_survival_ring()
		return
	if active_id == "volcano":
		volcano_entry = preload("res://addons/volcano_entry/volcano.gd").new()
		add_child(volcano_entry)
		volcano_entry.build(self)
		UPGRADE.scenery(self,3)
		_build_mystery_boxes()
		_build_survival_ring()
		return
	if active_id == "skatepark":
		skate_entry = preload("res://addons/skate_entry/park.gd").new()
		add_child(skate_entry)
		skate_entry.build(self)
		UPGRADE.scenery(self,5)
		_build_mystery_boxes()
		_build_survival_ring()
		return
	if active_id == "desert":
		desert_entry = preload("res://addons/desert_entry/desert.gd").new()
		add_child(desert_entry)
		desert_entry.build(self)
		_build_mystery_boxes()
		_build_survival_ring()
		return
	if active_id == "graveyard":
		graveyard_entry = preload("res://addons/graveyard_entry/graveyard.gd").new()
		add_child(graveyard_entry)
		graveyard_entry.build(self)
		_build_mystery_boxes()
		_build_survival_ring()
		return
	_build_stadium_and_clouds()
	_build_floor_and_walls()
	_build_diagonal_bridge()
	if GameConfig.arena_index == 4:
		for side in [-1,1]:
			var crossing := preload("res://scripts/sky_crossing.gd").new()
			crossing.name = "WestCrossing" if side < 0 else "EastCrossing"
			crossing.position.x = side * 143
			geometry_root.add_child(crossing)
	_build_l_barriers()
	_build_tire_stacks()
	_build_boost_pads()
	if GameConfig.arena_index == 4:
		for x in [-68,68]:
			for z in [-81,81]:
				_add_sky_jump(Vector3(x,0,z),0.0 if z>0 else PI)
	_build_initial_pits()
	_build_breakable_crates()
	_build_mystery_boxes()
	_build_survival_ring()


func _process(delta: float) -> void:
	_time += delta
	if is_instance_valid(_cloud_group):
		_cloud_group.rotation.y += delta * 0.012

	# Animate & respawn floating Neon Turbo Cubes (2.2s hover + 4.5s tilted spin + pulsing floor shadow)
	var shadow_space := get_world_3d().direct_space_state if not mystery_boxes.is_empty() else null
	for mi in mystery_boxes.size():
		var m: Dictionary = mystery_boxes[mi]
		var node: Node3D = m["node"]
		if m["active"]:
			if is_instance_valid(node):
				node.visible = true
				var float_t := 0.5 + 0.5 * sin(_time * (TAU / 2.2) + float(m["phase"]))
				var visual: Node3D = m["visual"]
				visual.position.y = 0.52 + float_t * 0.78
				var cube: MeshInstance3D = m["cube"]
				if is_instance_valid(cube):
					cube.rotation.y += delta * (TAU / 4.5)
				var ring: Node3D = m["ring"]
				if is_instance_valid(ring):
					if not m.get("shadow_snapped", false) and shadow_space != null:
						m["shadow_snapped"] = true
						var ray := PhysicsRayQueryParameters3D.create(node.global_position + Vector3(0.0, 1.5, 0.0), node.global_position - Vector3(0.0, 6.0, 0.0), 1)
						var hit := shadow_space.intersect_ray(ray)
						if not hit.is_empty():
							ring.global_position.y = float(hit["position"].y) + 0.05
					var ring_sc := lerpf(1.0, 0.72, float_t)
					ring.scale = Vector3(ring_sc, 1.0, ring_sc)
		else:
			if is_instance_valid(node):
				node.visible = false
			if network_authoritative:
				m["respawn"] = float(m["respawn"]) - delta
				if float(m["respawn"]) <= 0.0:
					m["active"] = true
					m["power"] = _roll_random_power()
					_style_mystery(m)
					mystery_state_changed.emit(mi, true, -1)

	# Respawn Breakable Crates
	if network_authoritative:
		for ci in breakable_crates.size():
			var c: Dictionary = breakable_crates[ci]
			if not c["active"]:
				c["respawn"] = float(c["respawn"]) - delta
				if float(c["respawn"]) <= 0.0:
					c["active"] = true
					var node: Node3D = c["node"]
					if is_instance_valid(node):
						node.visible = true
						var col: CollisionShape3D = c["col"]
						if is_instance_valid(col):
							col.set_deferred("disabled", false)
					crate_state_changed.emit(ci, true)

	# Animate Pits & Trap Circles
	for i in range(pits.size() - 1, -1, -1):
		var p: Dictionary = pits[i]
		var ttl: float = p["ttl"]
		if ttl > 0.0:
			ttl -= delta
			p["ttl"] = ttl
			var node: Node3D = p["node"]
			if ttl <= 0.0:
				if is_instance_valid(node):
					node.queue_free()
				pits.remove_at(i)
				continue
			elif ttl < 0.7 and is_instance_valid(node):
				var s := maxf(0.05, ttl / 0.7)
				node.scale = Vector3(s, 1.0, s)
		var disc: MeshInstance3D = p.get("disc")
		if is_instance_valid(disc):
			disc.rotation.y += delta * (2.6 if p["is_trap"] else 0.9)
		var ring: MeshInstance3D = p.get("ring")
		if is_instance_valid(ring):
			ring.rotation.y -= delta * 1.4

	# Animate & expire thrown Tire Jam elements
	for i in range(tire_jam_hazards.size() - 1, -1, -1):
		var h: Dictionary = tire_jam_hazards[i]
		var node: Node3D = h["node"]
		h["ttl"] = float(h["ttl"]) - delta
		if not is_instance_valid(node) or float(h["ttl"]) <= 0.0:
			if is_instance_valid(node):
				node.queue_free()
			tire_jam_hazards.remove_at(i)
			continue
		var fly_t: float = float(h["fly_t"])
		if fly_t < 1.0:
			fly_t = minf(1.0, fly_t + delta / 0.36)
			h["fly_t"] = fly_t
			var start_p: Vector3 = h["start"]
			var end_p: Vector3 = h["pos"]
			var arc_p := start_p.lerp(end_p, fly_t)
			arc_p.y += sin(fly_t * PI) * 4.5
			node.position = arc_p
		else:
			node.position = h["pos"]
		node.rotation.y += delta * 4.2
		if float(h["ttl"]) < 0.6:
			node.scale = Vector3.ONE * maxf(0.05, float(h["ttl"]) / 0.6)


func set_survival_ring(radius: float, active: bool) -> void:
	if not is_instance_valid(_survival_ring):
		return
	_survival_ring.visible = active
	if active:
		var s := radius / 100.0
		_survival_ring.scale = Vector3(s, 1.0, s)


func open_gate(_gate_idx: int, _hold_secs: float = 1.6, _fast: bool = false, _delay_secs: float = 0.0) -> void:
	pass


func get_random_spawn_transform(used_positions: Array[Vector3] = []) -> Dictionary:
	if not open_spawn_points.is_empty():
		var indices: Array[int] = []
		for i in open_spawn_points.size():
			indices.append(i)
		for i in range(indices.size() - 1, 0, -1):
			var j := _rng.randi_range(0, i)
			var tmp := indices[i]
			indices[i] = indices[j]
			indices[j] = tmp
		for min_sep: float in [22.0, 14.0, 8.0, 0.0]:
			for idx in indices:
				var cand: Vector3 = open_spawn_points[idx]
				if _is_spawn_spaced_from(cand, used_positions, min_sep):
					return {"pos": cand, "yaw": _random_inward_yaw(cand)}
		var pick: Vector3 = open_spawn_points[indices[0]]
		return {"pos": pick, "yaw": _random_inward_yaw(pick)}

	var best := Vector3(0.0, 0.35, 48.0)
	var min_sep := 18.0
	for sep_pass in 2:
		if sep_pass == 1:
			min_sep = 9.0
		for _attempt in 96:
			var cand := Vector3(_rng.randf_range(-PILOT.half_w() + 20.0, PILOT.half_w() - 20.0), 0.35, _rng.randf_range(-PILOT.half_h() + 18.0, PILOT.half_h() - 18.0))
			if _is_classic_spawn_clear(cand, used_positions, min_sep):
				return {"pos": cand, "yaw": _random_inward_yaw(cand)}
		var grid_pts := [
			Vector3(-120, 0.35, 65), Vector3(120, 0.35, -65), Vector3(-120, 0.35, -65), Vector3(120, 0.35, 65),
			Vector3(0, 0.35, -82), Vector3(0, 0.35, 82), Vector3(-110, 0.35, 0), Vector3(110, 0.35, 0),
			Vector3(-64, 0.35, 76), Vector3(64, 0.35, -76), Vector3(-72, 0.35, -18), Vector3(72, 0.35, 18),
			Vector3(-48, 0.35, 62), Vector3(48, 0.35, -62), Vector3(-115, 0.35, 32), Vector3(115, 0.35, -32),
		]
		var start_idx := _rng.randi_range(0, grid_pts.size() - 1)
		for k in grid_pts.size():
			var gp: Vector3 = PILOT.layout(grid_pts[(start_idx + k) % grid_pts.size()])
			if _is_classic_spawn_clear(gp, used_positions, min_sep):
				return {"pos": gp, "yaw": _random_inward_yaw(gp)}
	return {"pos": best, "yaw": _random_inward_yaw(best)}


func _random_inward_yaw(pos: Vector3) -> float:
	var to_center := Vector3(-pos.x, 0.0, -pos.z)
	if to_center.length() < 1.0:
		to_center = Vector3.FORWARD
	else:
		to_center = to_center.normalized()
	return atan2(-to_center.x, -to_center.z) + _rng.randf_range(-0.65, 0.65)


func _is_spawn_spaced_from(pos: Vector3, used_positions: Array[Vector3], min_sep: float) -> bool:
	for up in used_positions:
		if Vector2(pos.x - up.x, pos.z - up.z).length() < min_sep:
			return false
	for p in pits:
		var pp: Vector3 = p["pos"]
		if Vector2(pos.x - pp.x, pos.z - pp.z).length() < float(p["radius"]) + 7.5:
			return false
	for m in mystery_boxes:
		var mp: Vector3 = m["pos"]
		if Vector2(pos.x - mp.x, pos.z - mp.z).length() < 5.5:
			return false
	return true


func _is_classic_spawn_clear(pos: Vector3, used_positions: Array[Vector3], min_sep: float) -> bool:
	if not _is_spawn_spaced_from(pos, used_positions, min_sep):
		return false
	if absf(pos.x) > PILOT.half_w() - 18.0 or absf(pos.z) > PILOT.half_h() - 16.0:
		return false
	if absf(absf(pos.x) - 38.0) < 13.5 and absf(absf(pos.z) - 34.0) < 13.5:
		return false
	if absf(pos.x) > PILOT.layout(Vector3(128,0,74)).x and absf(pos.z) > PILOT.layout(Vector3(128,0,74)).z:
		return false
	if absf(pos.x) < PILOT.layout(Vector3(62,0,92)).x and absf(absf(pos.z) - PILOT.layout(Vector3(62,0,92)).z) < 11.0:
		return false
	if GameConfig.arena_index == 4:
		if absf(absf(pos.x) - 68.0) < 12.0 and absf(absf(pos.z) - 81.0) < 12.0:
			return false
		if absf(absf(pos.x) - 143.0) < 22.0 and absf(pos.z) < 66.0:
			return false
	if PILOT.enabled():
		for crate in breakable_crates:
			var cp: Vector3 = crate["node"].position
			if Vector2(pos.x-cp.x,pos.z-cp.z).length() < 7.0:
				return false
	var c := cos(-BRIDGE_ANGLE)
	var s := sin(-BRIDGE_ANGLE)
	var lx := pos.x * c - pos.z * s
	var lz := pos.x * s + pos.z * c
	if absf(lx) < BRIDGE_HALF_W + 6.5 and absf(lz) < BRIDGE_DECK_HALF_L + BRIDGE_RAMP_LEN + 6.0:
		return false
	return true


func _build_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var smat := ProceduralSkyMaterial.new()
	var theme: Dictionary = GameConfig.ARENAS[clampi(GameConfig.arena_index, 0, GameConfig.ARENAS.size() - 1)]
	smat.sky_top_color = theme["sky_top"]
	smat.sky_horizon_color = theme["sky_hor"]
	smat.ground_bottom_color = Color("#1e293b")
	smat.ground_horizon_color = theme["sky_hor"]
	sky.sky_material = smat
	e.sky = sky
	var tid: String = String(theme["id"])
	var is_arctic := (tid == "glacier")
	var is_volcano := (tid == "volcano")
	var is_snes := (tid == "snes_battle")
	var is_desert := (tid == "desert")
	var is_graveyard := (tid == "graveyard")
	var is_light := (tid == "skydeck" or tid == "skatepark" or is_snes or is_desert)
	if is_volcano:
		smat.ground_bottom_color = Color("#240804")
	elif is_snes:
		smat.ground_bottom_color = Color("#2f7024")
	elif is_desert:
		var desert_sky := ShaderMaterial.new()
		desert_sky.shader = preload("res://assets/desert/desert_sky.gdshader")
		var sun_basis := Basis.from_euler(Vector3(deg_to_rad(-44.0), deg_to_rad(38.0), 0.0))
		desert_sky.set_shader_parameter("sun_dir", sun_basis.z)
		sky.sky_material = desert_sky
	elif is_graveyard:
		var grave_sky := ShaderMaterial.new()
		grave_sky.shader = preload("res://assets/graveyard/graveyard_sky.gdshader")
		sky.sky_material = grave_sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	if is_desert:
		e.ambient_light_color = Color("#efd0a5")
		e.ambient_light_energy = 0.46
		e.fog_enabled = true
		e.fog_light_color = Color("#e3c59e")
		e.fog_density = 0.00014
		e.fog_sky_affect = 0.04
		e.glow_enabled = false
		e.tonemap_mode = Environment.TONE_MAPPER_ACES
		e.tonemap_exposure = 0.96
		e.adjustment_enabled = true
		e.adjustment_contrast = 1.15
		e.adjustment_saturation = 1.16
		e.adjustment_brightness = 0.96
	elif is_graveyard:
		e.ambient_light_color = Color("#6f78a6")
		e.ambient_light_energy = 0.46
		e.fog_enabled = true
		e.fog_light_color = Color("#4d4e78")
		e.fog_density = 0.00105
		e.fog_sky_affect = 0.14
		e.glow_enabled = false
		e.tonemap_mode = Environment.TONE_MAPPER_ACES
		e.tonemap_exposure = 1.02
		e.adjustment_enabled = false
	elif is_arctic:
		e.ambient_light_color = Color("#7db3df")
		e.ambient_light_energy = 0.44
		e.fog_enabled = true
		e.fog_light_color = Color("#9fd0f2")
		e.fog_density = 0.00055
		e.glow_enabled = false
		e.tonemap_mode = Environment.TONE_MAPPER_ACES
		e.tonemap_exposure = 0.90
		e.adjustment_enabled = true
		e.adjustment_contrast = 1.14
		e.adjustment_saturation = 1.18
		e.adjustment_brightness = 0.95
	elif is_volcano:
		e.ambient_light_color = Color("#dfa68c")
		e.ambient_light_energy = 0.74
		e.fog_enabled = true
		e.fog_light_color = theme["sky_hor"]
		e.fog_density = 0.00045
		e.glow_enabled = false
		e.tonemap_mode = Environment.TONE_MAPPER_ACES
		e.tonemap_exposure = 1.06
		e.adjustment_enabled = false
	else:
		e.ambient_light_color = Color("#b8dcff") if is_light else Color("#c9d9ef")
		e.ambient_light_energy = 0.48 if is_light else 0.72
		e.fog_enabled = not is_light
		e.fog_light_color = theme["sky_hor"]
		e.fog_density = 0.00065
		e.glow_enabled = not is_light
		e.glow_intensity = 0.7
		e.tonemap_mode = Environment.TONE_MAPPER_ACES
		e.tonemap_exposure = 0.92 if is_light else 1.1
		e.adjustment_enabled = is_light
		if is_light:
			e.adjustment_contrast = 1.18
			e.adjustment_saturation = 1.24
			e.adjustment_brightness = 0.97
	if tid == "skydeck":
		var coastline := ShaderMaterial.new()
		coastline.shader = preload("res://assets/gameplay/arena/sky_coast.gdshader")
		coastline.set_shader_parameter("bay",preload("res://assets/gameplay/arena/sky_bay.png"))
		sky.sky_material = coastline
		e.glow_enabled = false
	if not PILOT.enabled() and not is_desert and not is_graveyard:
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_energy = 0.48 if is_arctic else (0.76 if is_volcano else (0.58 if is_snes else (0.58 if is_light else 0.72)))
		e.ambient_light_color = Color("#82b6e2") if is_arctic else (Color("#e0ad92") if is_volcano else (Color("#e4f2ff") if is_snes else Color("#d2ddf2")))
		e.tonemap_exposure = 0.98 if is_snes else (1.02 if is_light else (0.94 if is_arctic else 1.08))
		e.adjustment_enabled = false
		e.glow_intensity = .43
		e.glow_hdr_threshold = 1.20
		e.fog_enabled = not is_light
		e.fog_density = .00048 if is_arctic else (.00055 if is_volcano else .00110)
		if is_arctic: e.fog_light_color=Color("#a8d9f1")
	if PILOT.enabled() and not is_desert:
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color("#9eb6dc")
		e.ambient_light_energy = CYBER_AMBIENT_ENERGY
		e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		e.tonemap_exposure = CYBER_EXPOSURE
		e.glow_intensity = CYBER_GLOW_INTENSITY
		e.glow_hdr_threshold = 1.45
		e.fog_density = 0.0007
		e.adjustment_enabled = true
		e.adjustment_contrast = CYBER_CONTRAST
		e.adjustment_brightness = CYBER_BRIGHTNESS
		e.adjustment_saturation = CYBER_SATURATION
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-54.0, -34.0, 0.0)
	sun.light_color = Color("#fffbeb")
	sun.light_energy = 1.55
	sun.shadow_enabled = true
	RenderingServer.directional_shadow_atlas_set_size(512, false)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 72.0 if is_desert else 68.0
	sun.shadow_blur = 0.60
	sun.directional_shadow_blend_splits = false
	add_child(sun)
	if is_desert:
		sun.rotation_degrees = Vector3(-44.0, 38.0, 0.0)
		sun.light_color = Color("#fff2d6")
		sun.light_energy = 1.42
		sun.shadow_bias = 0.04
		sun.shadow_normal_bias = 1.2
		sun.shadow_blur = 0.55
		sun.shadow_opacity = 0.76
		e.adjustment_enabled = false
		e.tonemap_exposure = 1.02
		return
	elif is_graveyard:
		sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
		sun.light_color = Color("#d8e3ff")
		sun.light_energy = 0.98
		sun.shadow_blur = 0.55
		sun.shadow_opacity = 0.72
		return
	if is_desert:
		e.ambient_light_color = Color("#f6d2a4")
		e.ambient_light_energy = 0.56
		e.fog_enabled = true
		e.fog_light_color = Color("#eed0a6")
		e.fog_density = 0.00050
		e.glow_enabled = false
		e.tonemap_mode = Environment.TONE_MAPPER_ACES
		e.tonemap_exposure = 1.00
		e.adjustment_enabled = true
		e.adjustment_contrast = 1.13
		e.adjustment_saturation = 1.16
		e.adjustment_brightness = 0.99
	elif is_arctic:
		sun.light_color = Color("#cde6ff")
		sun.light_energy = 0.88
		return
	if is_volcano:
		sun.light_color = Color("#ffebd6")
		sun.light_energy = 1.44
		return
	if PILOT.enabled():
		sun.light_energy = CYBER_SUN_ENERGY
		sun.light_color = Color("#fff3dc")
		sun.directional_shadow_max_distance = 115.0
		sun.shadow_blur = 1.7
	if is_light:
		sun.light_color = Color("#fff6e5") if not is_snes else Color("#fffaf0")
		sun.light_energy = 1.38 if tid == "skydeck" else (1.08 if is_snes else 1.34)
		return

	var cyan_fill := OmniLight3D.new()
	cyan_fill.position = Vector3(-80.0, 28.0, -60.0)
	cyan_fill.light_color = Color("#22d3ee") if PILOT.enabled() else Color("#a2b8ff")
	cyan_fill.light_energy = 1.05 if PILOT.enabled() else 1.28
	cyan_fill.omni_range = 160.0
	add_child(cyan_fill)

	var orange_fill := OmniLight3D.new()
	orange_fill.position = Vector3(80.0, 28.0, 60.0)
	orange_fill.light_color = Color("#fb923c") if PILOT.enabled() else Color("#fba963")
	orange_fill.light_energy = 0.82 if PILOT.enabled() else 0.9
	orange_fill.omni_range = 160.0
	add_child(orange_fill)


func _build_stadium_and_clouds() -> void:
	var stage := VISUALS.new()
	add_child(stage)
	stage.build(clampi(GameConfig.arena_index, 0, GameConfig.ARENAS.size()-1))


func _build_floor_and_walls() -> void:
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	floor_body.collision_mask = 2
	geometry_root.add_child(floor_body)

	var floor_col := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(PILOT.half_w() * 2.0 + 10.0, 2.0, PILOT.half_h() * 2.0 + 10.0)
	floor_col.shape = floor_shape
	floor_col.position = Vector3(0.0, -1.0, 0.0)
	floor_body.add_child(floor_col)

	var floor_mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(PILOT.half_w() * 2.0 + 6.0, 0.4, PILOT.half_h() * 2.0 + 6.0)
	floor_mesh.mesh = box
	floor_mesh.position = Vector3(0.0, -0.2, 0.0)
	floor_mesh.name = "TexturedArenaFloor"
	floor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	floor_mesh.material_override = VISUALS.floor_material(GameConfig.arena_index)
	geometry_root.add_child(floor_mesh)

	if GameConfig.arena_index != 4:
		# Outer raceway loop lines
		var loop_mat := StandardMaterial3D.new()
		loop_mat.albedo_color = GameConfig.ARENAS[clampi(GameConfig.arena_index,0,GameConfig.ARENAS.size()-1)]["accent"]
		loop_mat.emission_enabled = true
		loop_mat.emission = loop_mat.albedo_color
		loop_mat.emission_energy_multiplier = 0.7
		_add_strip(Vector3(0.0, 0.03, -PILOT.half_h()+23.0), Vector3((PILOT.half_w()-23.0)*2, 0.05, 1.4), loop_mat)
		_add_strip(Vector3(0.0, 0.03, PILOT.half_h()-23.0), Vector3((PILOT.half_w()-23.0)*2, 0.05, 1.4), loop_mat)
		_add_strip(Vector3(-PILOT.half_w()+23.0, 0.03, 0.0), Vector3(1.4, 0.05, (PILOT.half_h()-23.0)*2), loop_mat)
		_add_strip(Vector3(PILOT.half_w()-23.0, 0.03, 0.0), Vector3(1.4, 0.05, (PILOT.half_h()-23.0)*2), loop_mat)

		# Center Colosseum Ring Halo
		var halo := MeshInstance3D.new()
		var h_torus := TorusMesh.new()
		h_torus.inner_radius = 27.0
		h_torus.outer_radius = 28.4
		h_torus.rings = 32
		h_torus.ring_segments = 8
		halo.mesh = h_torus
		halo.position = Vector3(0.0, 0.05, 0.0)
		var h_mat := StandardMaterial3D.new()
		h_mat.albedo_color = Color("#f97316")
		h_mat.emission_enabled = true
		h_mat.emission = Color("#f97316")
		h_mat.emission_energy_multiplier = 0.9
		halo.material_override = h_mat
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		geometry_root.add_child(halo)

		# Corner Apex Curbs
		var red_mat := StandardMaterial3D.new()
		red_mat.albedo_color = Color("#ef4444")
		var white_mat := StandardMaterial3D.new()
		white_mat.albedo_color = Color("#f8fafc")
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var cx: float = float(sx) * (PILOT.half_w() - 14.0)
				var cz: float = float(sz) * (PILOT.half_h() - 14.0)
				for k in 5:
					var curb := MeshInstance3D.new()
					var cb := BoxMesh.new()
					cb.size = Vector3(4.2, 0.25, 2.2)
					curb.mesh = cb
					curb.position = Vector3(cx - sx * k * 4.5, 0.12, cz)
					curb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					curb.material_override = red_mat if (k % 2 == 0) else white_mat
					geometry_root.add_child(curb)

	# 4 Armored Perimeter Walls
	_add_wall(Vector3(0.0, WALL_H * 0.5, -PILOT.half_h() - 1.5), Vector3(PILOT.half_w() * 2.0 + 6.0, WALL_H, 3.0), Color("#38bdf8"))
	_add_wall(Vector3(0.0, WALL_H * 0.5, PILOT.half_h() + 1.5), Vector3(PILOT.half_w() * 2.0 + 6.0, WALL_H, 3.0), Color("#38bdf8"))
	_add_wall(Vector3(-PILOT.half_w() - 1.5, WALL_H * 0.5, 0.0), Vector3(3.0, WALL_H, PILOT.half_h() * 2.0 + 6.0), Color("#fb923c"))
	_add_wall(Vector3(PILOT.half_w() + 1.5, WALL_H * 0.5, 0.0), Vector3(3.0, WALL_H, PILOT.half_h() * 2.0 + 6.0), Color("#fb923c"))


func _add_strip(pos: Vector3, sz: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	m.mesh = b
	m.position = pos
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.material_override = mat
	geometry_root.add_child(m)


func _add_wall(pos: Vector3, sz: Vector3, neon_col: Color) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 2
	body.position = pos
	geometry_root.add_child(body)

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	# Expand perimeter wall physics tall & thick outward so airborne knockbacks never clear outer walls.
	if sz.x > sz.z:
		sh.size = Vector3(sz.x + 14.0, 56.0, 10.0)
		col.position = Vector3(0.0, 22.0 - pos.y, signf(pos.z) * 3.5)
	else:
		sh.size = Vector3(10.0, 56.0, sz.z + 14.0)
		col.position = Vector3(signf(pos.x) * 3.5, 22.0 - pos.y, 0.0)
	col.shape = sh
	body.add_child(col)

	var mesh := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	mesh.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#3b6d96") if GameConfig.arena_index == 4 else Color("#1e293b")
	mat.metallic = 0.5
	mat.roughness = 0.45
	mesh.material_override = mat
	body.add_child(mesh)

	# Top neon trim
	var trim := MeshInstance3D.new()
	var tb := BoxMesh.new()
	tb.size = Vector3(sz.x + 0.3, 0.8, sz.z + 0.3)
	trim.mesh = tb
	trim.position = Vector3(0.0, sz.y * 0.44, 0.0)
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = neon_col
	tmat.emission_enabled = true
	tmat.emission = neon_col
	tmat.emission_energy_multiplier = 1.6
	trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trim.material_override = tmat
	body.add_child(trim)

	# Bottom hazard yellow strip
	var haz := MeshInstance3D.new()
	var hb := BoxMesh.new()
	hb.size = Vector3(sz.x + 0.25, 0.9, sz.z + 0.25)
	haz.mesh = hb
	haz.position = Vector3(0.0, -sz.y * 0.42, 0.0)
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color("#facc15")
	haz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	haz.material_override = hmat
	body.add_child(haz)


func _build_diagonal_bridge() -> void:
	var bridge_root := Node3D.new()
	bridge_root.rotation.y = BRIDGE_ANGLE
	geometry_root.add_child(bridge_root)

	var bridge_body := StaticBody3D.new()
	bridge_body.collision_layer = 1
	bridge_body.collision_mask = 2
	bridge_root.add_child(bridge_body)

	var deck_mat := StandardMaterial3D.new()
	deck_mat.albedo_color = Color("#8f9fac")
	deck_mat.albedo_texture = VISUALS.SURFACES[0]
	deck_mat.uv1_scale = Vector3(3.0, 12.0, 1.0)
	deck_mat.metallic = 0.35
	deck_mat.roughness = 0.5

	if PILOT.enabled():
		deck_mat.albedo_texture = PILOT.FLOOR_COLOR
		deck_mat.normal_enabled = true
		deck_mat.normal_texture = PILOT.FLOOR_NORMAL
		deck_mat.normal_scale = 0.55
		deck_mat.roughness_texture = PILOT.FLOOR_ROUGH
		deck_mat.albedo_color = Color("#c3d1de")
	if GameConfig.arena_index == 4:
		deck_mat.albedo_color = Color("#8f98a6")
		deck_mat.metallic = .06
		deck_mat.roughness = .82
	# Flat center deck (76 long x 23 wide)
	var deck_len := BRIDGE_DECK_HALF_L * 2.0
	var deck_w := BRIDGE_HALF_W * 2.0
	_add_ramp_segment(bridge_body, Vector3(0.0, BRIDGE_Y - 0.5, 0.0), Vector3.ZERO, Vector3(deck_w, 1.0, deck_len), deck_mat)

	# Ramps on -Z and +Z ends
	var angle := atan2(BRIDGE_Y, BRIDGE_RAMP_LEN)
	var hyp := sqrt(BRIDGE_RAMP_LEN * BRIDGE_RAMP_LEN + BRIDGE_Y * BRIDGE_Y)
	_add_ramp_segment(bridge_body, Vector3(0.0, BRIDGE_Y * 0.5 - 0.45, -BRIDGE_DECK_HALF_L - BRIDGE_RAMP_LEN * 0.5), Vector3(-angle, 0.0, 0.0), Vector3(deck_w, 1.0, hyp), deck_mat)
	_add_ramp_segment(bridge_body, Vector3(0.0, BRIDGE_Y * 0.5 - 0.45, BRIDGE_DECK_HALF_L + BRIDGE_RAMP_LEN * 0.5), Vector3(angle, 0.0, 0.0), Vector3(deck_w, 1.0, hyp), deck_mat)

	# Railing-less orange/green edge strips
	var edge_mat := StandardMaterial3D.new()
	edge_mat.albedo_color = Color("#f97316")
	edge_mat.emission_enabled = true
	edge_mat.emission = Color("#f97316")
	edge_mat.emission_energy_multiplier = 1.2
	for sx in [-1.0, 1.0]:
		var edge := MeshInstance3D.new()
		var eb := BoxMesh.new()
		eb.size = Vector3(0.65, 0.12, deck_len)
		edge.mesh = eb
		edge.position = Vector3(sx * (BRIDGE_HALF_W - 0.4), BRIDGE_Y + 0.04, 0.0)
		edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		edge.material_override = edge_mat
		bridge_root.add_child(edge)

	# 4 Cylindrical support piers
	var pier_mat := StandardMaterial3D.new()
	pier_mat.albedo_color = Color("#334155")
	pier_mat.metallic = 0.5
	for px in [-10.2, 10.2]:
		for pz in [-31.0, 31.0]:
			var pier := MeshInstance3D.new()
			var pc := CylinderMesh.new()
			pc.top_radius = 1.2
			pc.bottom_radius = 1.5
			pc.height = BRIDGE_Y - 0.5
			pier.mesh = pc
			pier.position = Vector3(px, (BRIDGE_Y - 0.5) * 0.5, pz)
			pier.material_override = pier_mat
			bridge_root.add_child(pier)
	VISUALS.dress_bridge(bridge_root)


func _add_ramp_segment(parent: StaticBody3D, pos: Vector3, rot: Vector3, sz: Vector3, mat: Material) -> void:
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = sz
	col.shape = sh
	col.position = pos
	col.rotation = rot
	parent.add_child(col)

	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	m.mesh = b
	m.position = pos
	m.rotation = rot
	m.material_override = mat
	parent.add_child(m)


func _init_no_gates() -> void:
	gate_positions.clear()
	gate_yaws.clear()
	gate_shutters.clear()


func _build_l_barriers() -> void:
	var bar_mat := StandardMaterial3D.new()
	bar_mat.albedo_color = Color("#475569")
	bar_mat.roughness = 0.65
	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color("#fb923c")
	trim_mat.emission_enabled = true
	trim_mat.emission = Color("#fb923c")
	trim_mat.emission_energy_multiplier = 1.1

	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			# Skip the diagonal quadrants where L-barriers overlap the Sky Deck overpass ramps.
			if GameConfig.arena_index == 4 and sx == sz:
				continue
			var bx: float = float(sx) * 38.0
			var bz: float = float(sz) * 34.0
			var body := StaticBody3D.new()
			body.name = "LBarrier_%d_%d" % [int(sx), int(sz)]
			body.collision_layer = 1
			body.collision_mask = 2
			body.position = Vector3(bx, 0.0, bz)
			geometry_root.add_child(body)

			# Two L-arms
			_add_ramp_segment(body, Vector3(sx * 4.5, 1.6, 0.0), Vector3.ZERO, Vector3(12.0, 3.2, 2.8), bar_mat)
			_add_ramp_segment(body, Vector3(0.0, 1.6, sz * 4.5), Vector3.ZERO, Vector3(2.8, 3.2, 12.0), bar_mat)
			_add_strip(Vector3(bx + sx * 4.5, 3.28, bz), Vector3(12.1, 0.18, 2.9), trim_mat)
			_add_strip(Vector3(bx, 3.28, bz + sz * 4.5), Vector3(2.9, 0.18, 12.1), trim_mat)


func _build_tire_stacks() -> void:
	var black_mat := StandardMaterial3D.new()
	black_mat.albedo_color = Color("#111827")
	black_mat.roughness = 0.85
	var red_mat := StandardMaterial3D.new()
	red_mat.albedo_color = Color("#ef4444")
	red_mat.roughness = 0.6

	var stacks := [
		{"pos": Vector3(-140.0, 0.0, -86.0), "r": 4.0},
		{"pos": Vector3(140.0, 0.0, -86.0), "r": 4.0},
		{"pos": Vector3(-140.0, 0.0, 86.0), "r": 4.0},
		{"pos": Vector3(140.0, 0.0, 86.0), "r": 4.0},
		{"pos": Vector3(-52.0, 0.0, -92.0), "r": 3.4},
		{"pos": Vector3(52.0, 0.0, 92.0), "r": 3.4},
	]
	for st in stacks:
		var pos: Vector3 = PILOT.layout(st["pos"])
		var rad: float = st["r"]
		var area := Area3D.new()
		area.position = pos
		area.collision_layer = 0
		area.collision_mask = 2
		geometry_root.add_child(area)

		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = rad + 1.2
		sh.height = 4.0
		cs.shape = sh
		cs.position = Vector3(0.0, 1.5, 0.0)
		area.add_child(cs)

		for t in 3:
			var tire := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = rad * 0.45
			tm.outer_radius = rad
			tm.rings = 18
			tm.ring_segments = 8
			tire.mesh = tm
			tire.position = Vector3(0.0, 0.65 + t * 1.15, 0.0)
			tire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tire.material_override = red_mat if (t == 1) else black_mat
			area.add_child(tire)

		area.body_entered.connect(func(body: Node3D):
			if match_active and network_authoritative and body.get("is_alive"):
				var away := body.global_position - pos
				away.y = 0.0
				if away.length() < 0.05:
					away = Vector3(1.0, 0.0, 0.0)
				tire_bounced.emit(body, away.normalized())
		)


func _build_boost_pads() -> void:
	var pad_mat := StandardMaterial3D.new()
	pad_mat.albedo_color = Color("#10b981")
	pad_mat.emission_enabled = true
	pad_mat.emission = Color("#34d399")
	pad_mat.emission_energy_multiplier = 1.6

	var pad_coords := [
		Vector3(-118.0, 0.04, 0.0),
		Vector3(118.0, 0.04, 0.0),
		Vector3(0.0, 0.04, -82.0),
		Vector3(0.0, 0.04, 82.0),
		Vector3(-68.0, 0.04, 0.0),
		Vector3(68.0, 0.04, 0.0),
	]
	if GameConfig.arena_index == 4:
		pad_mat = VISUALS.material(Color("#54edff"),0,.28,1.45)
	for raw_pos in pad_coords:
		var pos := PILOT.layout(raw_pos)
		var area := Area3D.new()
		area.position = pos
		area.collision_layer = 0
		area.collision_mask = 2
		geometry_root.add_child(area)

		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(8.2, 2.2, 12.0)
		cs.shape = sh
		cs.position = Vector3(0.0, 1.0, 0.0)
		area.add_child(cs)

		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(8.2, 0.1, 12.0)
		m.mesh = bm
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.material_override = VISUALS.material(Color("#0077b5") if GameConfig.arena_index==4 else Color("#14362f"),0.35,0.5)
		area.add_child(m)
		for lane in [-1.0,1.0]:
			VISUALS.box(area,"BoostRail",Vector3(lane*3.6,0.12,0),Vector3(0.42,0.12,11.6),pad_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for row in 3:
			for sign_dir in [-1.0,1.0]:
				VISUALS.box(area,"BoostChevron",Vector3(sign_dir*1.35,0.14,-3.8+row*3.3),Vector3(3.1,0.12,0.58),pad_mat,sign_dir*0.52).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		area.body_entered.connect(func(body: Node3D):
			if match_active and network_authoritative and body.get("is_alive"):
				boost_pad_hit.emit(body)
		)


func _build_initial_pits() -> void:
	# Center Molten Plasma Pit (r=18) + 4 Quadrant Pits (r=13)
	_create_pit(Vector3(0.0, 0.0, 0.0), 18.0, Color("#f97316"), -1.0, -1, false)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_create_pit(PILOT.layout(Vector3(sx * 92.0, 0.0, sz * 60.0)), 13.0, Color("#f97316"), -1.0, -1, false)


func spawn_trap_circle(pos: Vector3, duration: float, owner_id: int = -1, owner_roster: int = -1) -> void:
	var p := Vector3(clampf(pos.x, -PILOT.half_w() + 16.0, PILOT.half_w() - 16.0), 0.0, clampf(pos.z, -PILOT.half_h() + 16.0, PILOT.half_h() - 16.0))
	_create_pit(p, 9.6, Color("#a855f7"), duration, owner_id, true, owner_roster)


func spawn_tire_jam_elements(origin: Vector3, forward_dir: Vector3, duration: float, owner_id: int, p_seed: int = -1) -> void:
	var rng := _rng
	if p_seed >= 0:
		rng = RandomNumberGenerator.new()
		rng.seed = p_seed
	var base_dir := Vector3(forward_dir.x, 0.0, forward_dir.z)
	if base_dir.length() < 0.05:
		base_dir = Vector3.FORWARD
	base_dir = base_dir.normalized()
	var puck_mat := StandardMaterial3D.new()
	puck_mat.albedo_color = Color("#0f172a")
	puck_mat.metallic = 0.6
	var ice_mat := StandardMaterial3D.new()
	ice_mat.albedo_color = Color("#38bdf8")
	ice_mat.emission_enabled = true
	ice_mat.emission = Color("#38bdf8")
	ice_mat.emission_energy_multiplier = 2.0
	for idx in 6:
		var angle := (TAU * float(idx) / 6.0) + rng.randf_range(-0.22, 0.22)
		var dist := rng.randf_range(8.5, 16.0)
		var offset := Vector3(sin(angle) * dist, 0.0, cos(angle) * dist) + base_dir * 4.0
		var target := Vector3(
			clampf(origin.x + offset.x, -PILOT.half_w() + 8.0, PILOT.half_w() - 8.0),
			0.18,
			clampf(origin.z + offset.z, -PILOT.half_h() + 8.0, PILOT.half_h() - 8.0)
		)
		var root := Node3D.new()
		root.position = origin + Vector3(0.0, 1.8, 0.0)
		pits_root.add_child(root)

		var puck := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.15
		cm.bottom_radius = 1.35
		cm.height = 0.36
		puck.mesh = cm
		puck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puck.material_override = puck_mat
		root.add_child(puck)

		var aura := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 1.65
		tm.outer_radius = 1.92
		tm.rings = 16
		tm.ring_segments = 6
		aura.mesh = tm
		aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		aura.material_override = ice_mat
		root.add_child(aura)

		for sp in 4:
			var spike := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.32, 0.55, 2.7)
			spike.mesh = bm
			spike.position.y = 0.22
			spike.rotation.y = float(sp) * PI * 0.25
			spike.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			spike.material_override = ice_mat
			root.add_child(spike)

		tire_jam_hazards.append({
			"node": root,
			"start": root.position,
			"pos": target,
			"fly_t": 0.0,
			"ttl": duration,
			"owner_id": owner_id,
		})


func _create_pit(pos: Vector3, radius: float, col: Color, ttl: float, owner_id: int, is_trap: bool, owner_roster: int = -1) -> void:
	var area := Area3D.new()
	area.position = pos
	area.collision_layer = 0
	area.collision_mask = 2
	pits_root.add_child(area)

	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = radius - 0.9
	sh.height = 2.4
	cs.shape = sh
	cs.position = Vector3(0.0, 0.6, 0.0)
	area.add_child(cs)

	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius - 0.4
	cyl.bottom_radius = radius - 0.4
	cyl.height = 0.16
	disc.mesh = cyl
	disc.position = Vector3(0.0, 0.08, 0.0)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color("#080917") if not is_trap else Color("#020106")
	dmat.emission_enabled = not is_trap
	if not is_trap:
		dmat.emission = col.darkened(0.85)
		dmat.emission_energy_multiplier = 0.25
	disc.material_override = dmat
	area.add_child(disc)
	if not is_trap:
		VISUALS.dress_pit(area, disc, radius)
		if GameConfig.arena_index == 4:
			for pname in ["RimArmor", "InnerRimLight", "ShaftWarningLights"]:
				var pnode := area.get_node_or_null(pname)
				if pnode != null:
					pnode.visible = false
	else:
		var inner_ring := MeshInstance3D.new()
		var it := TorusMesh.new()
		it.inner_radius = radius * 0.42
		it.outer_radius = radius * 0.58
		it.rings = 18
		it.ring_segments = 8
		inner_ring.mesh = it
		inner_ring.position = Vector3(0.0, 0.19, 0.0)
		inner_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var imat := StandardMaterial3D.new()
		imat.albedo_color = Color("#6b21a8")
		imat.emission_enabled = true
		imat.emission = Color("#9333ea")
		imat.emission_energy_multiplier = 2.0
		inner_ring.material_override = imat
		area.add_child(inner_ring)

	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.8
	torus.outer_radius = radius + 0.9
	torus.rings = 24
	torus.ring_segments = 8
	ring.mesh = torus
	ring.position = Vector3(0.0, 0.22, 0.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = col
	rmat.emission_enabled = true
	rmat.emission = col
	rmat.emission_energy_multiplier = 2.2
	ring.material_override = rmat
	var show_floor_ring := is_trap or GameConfig.arena_index != 4
	ring.visible = show_floor_ring
	area.add_child(ring)

	# Batch the 24 hazard bands per pit into one MultiMesh draw call.
	var seg_mmi := MultiMeshInstance3D.new()
	seg_mmi.visible = show_floor_ring
	seg_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var seg_mm := MultiMesh.new()
	seg_mm.transform_format = MultiMesh.TRANSFORM_3D
	var seg_box := BoxMesh.new()
	seg_box.size = Vector3(0.75, 0.15, radius * 0.14)
	seg_box.material = rmat
	seg_mm.mesh = seg_box
	seg_mm.instance_count = 24
	for k in 24:
		var a := TAU * float(k) / 24.0
		var xform := Transform3D(Basis(Vector3.UP, a + PI * 0.5), Vector3(sin(a) * (radius - 1.35), 0.26, cos(a) * (radius - 1.35)))
		seg_mm.set_instance_transform(k, xform)
	seg_mmi.multimesh = seg_mm
	area.add_child(seg_mmi)
	pits.append({"node": area, "pos": pos, "radius": radius, "ttl": ttl, "ring": ring, "disc": disc, "owner_id": owner_id, "owner_roster": owner_roster, "is_trap": is_trap})


func _build_breakable_crates() -> void:
	breakable_crates.clear()
	var crate_coords := [
		Vector3(-60.0, 1.9, -24.0), Vector3(60.0, 1.9, 24.0),
		Vector3(-60.0, 1.9, 24.0), Vector3(60.0, 1.9, -24.0),
		Vector3(-124.0, 1.9, -45.0), Vector3(124.0, 1.9, 45.0),
		Vector3(-124.0, 1.9, 45.0), Vector3(124.0, 1.9, -45.0),
		Vector3(0.0, 1.9, -56.0), Vector3(0.0, 1.9, 56.0),
	]
	var c_mat := StandardMaterial3D.new()
	c_mat.albedo_color = Color("#b45309")
	c_mat.roughness = 0.65
	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color("#fb923c")
	trim_mat.emission_enabled = true
	trim_mat.emission = Color("#fb923c")
	trim_mat.emission_energy_multiplier = 0.9

	for raw_pos in crate_coords:
		var pos := PILOT.layout(raw_pos)
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 2
		body.position = pos
		crates_root.add_child(body)

		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(3.8, 3.8, 3.8)
		cs.shape = sh
		body.add_child(cs)

		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(3.8, 3.8, 3.8)
		m.mesh = bm
		m.material_override = c_mat
		body.add_child(m)

		var strap := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(3.92, 0.55, 3.92)
		strap.mesh = sb
		strap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		strap.material_override = trim_mat
		body.add_child(strap)

		var area := Area3D.new()
		area.collision_layer = 0
		area.collision_mask = 2
		body.add_child(area)
		var acs := CollisionShape3D.new()
		var ash := BoxShape3D.new()
		ash.size = Vector3(4.8, 4.2, 4.8)
		acs.shape = ash
		area.add_child(acs)

		var entry := {"node": body, "col": cs, "pos": pos, "active": true, "respawn": 0.0}
		breakable_crates.append(entry)

		area.body_entered.connect(func(kart: Node3D):
			if not entry["active"] or not kart.get("is_alive"):
				return
			var spd: float = absf(float(kart.get("speed"))) if kart.get("speed") != null else 0.0
			var dozer: bool = kart is Kart3D and kart.has_power(GameConfig.PowerType.BULLDOZER)
			if match_active and (spd > 13.0 or dozer):
				smash_crate(entry, kart)
		)


func smash_crate(entry: Dictionary, kart: Node3D) -> void:
	if not entry["active"] or not network_authoritative:
		return
	entry["active"] = false
	entry["respawn"] = 12.0
	var node: Node3D = entry["node"]
	if is_instance_valid(node):
		node.visible = false
	var col: CollisionShape3D = entry["col"]
	if is_instance_valid(col):
		col.set_deferred("disabled", true)
	var c_idx := breakable_crates.find(entry)
	if c_idx >= 0:
		crate_state_changed.emit(c_idx, false)
	crate_smashed.emit(kart, entry["pos"])


func get_all_mystery_powers() -> Array[int]:
	var out: Array[int] = []
	for m in mystery_boxes:
		out.append(int(m["power"]))
	return out


func apply_all_mystery_powers(powers: Array) -> void:
	for i in mini(powers.size(), mystery_boxes.size()):
		set_mystery_box_state(i, true, int(powers[i]))


func set_crate_state(idx: int, is_active: bool) -> void:
	if idx < 0 or idx >= breakable_crates.size():
		return
	var entry: Dictionary = breakable_crates[idx]
	entry["active"] = is_active
	entry["respawn"] = 0.0 if is_active else 12.0
	var node: Node3D = entry["node"]
	if is_instance_valid(node):
		node.visible = is_active
	var col: CollisionShape3D = entry["col"]
	if is_instance_valid(col):
		col.set_deferred("disabled", not is_active)


func set_mystery_box_state(idx: int, is_active: bool, p_type: int) -> void:
	if idx < 0 or idx >= mystery_boxes.size():
		return
	var entry: Dictionary = mystery_boxes[idx]
	var was_active := bool(entry.get("active", false))
	entry["active"] = is_active
	entry["power"] = p_type
	entry["respawn"] = 0.0 if is_active else (3.75 if frenzy_mode else 7.5)
	if is_active:
		_style_mystery(entry)
	elif was_active:
		_spawn_cube_burst(entry)
	var node: Node3D = entry["node"]
	if is_instance_valid(node):
		node.visible = is_active


func _roll_random_power() -> int:
	var count := GameConfig.POWER_ORDER.size()
	if count <= 1:
		return int(GameConfig.POWER_ORDER[0])
	var pick := int(GameConfig.POWER_ORDER[_rng.randi_range(0, count - 1)])
	if pick == _last_random_power:
		pick = int(GameConfig.POWER_ORDER[_rng.randi_range(0, count - 1)])
	_last_random_power = pick
	return pick


func _build_mystery_boxes() -> void:
	mystery_boxes.clear()
	var spawns: Array[Vector3] = [
		Vector3(-92.0, 2.3, 0.0), Vector3(92.0, 2.3, 0.0),
		Vector3(0.0, 2.3, -84.0), Vector3(0.0, 2.3, 84.0),
		Vector3(-135.0, 2.3, -45.0), Vector3(135.0, 2.3, 45.0),
		Vector3(-135.0, 2.3, 45.0), Vector3(135.0, 2.3, -45.0),
		Vector3(-48.0, 2.3, -72.0), Vector3(48.0, 2.3, 72.0),
	]
	if PILOT.enabled():
		spawns = [
			Vector3(-79,2.3,0),Vector3(79,2.3,0),
			Vector3(0,2.3,-75),Vector3(0,2.3,75),
			Vector3(-109,2.3,-24),Vector3(109,2.3,24),
			Vector3(-109,2.3,24),Vector3(109,2.3,-24),
			Vector3(-31,2.3,-74),Vector3(31,2.3,74)
		]
	if GameConfig.arena_index == 4:
		# Split the four displaced boxes between upper and lower routes.
		for k in 2:
			var x := -143.0 if k == 0 else 143.0
			spawns[4+k*2] = Vector3(x,2.3,0)
			spawns[5+k*2] = Vector3(x,11.3,0)
	# 2 Mystery Boxes on the diagonal bridge
	for local_pt: Vector2 in [Vector2(-11.0, -8.0), Vector2(11.0, 8.0)]:
		var rx: float = local_pt.x * cos(BRIDGE_ANGLE) + local_pt.y * sin(BRIDGE_ANGLE)
		var rz: float = -local_pt.x * sin(BRIDGE_ANGLE) + local_pt.y * cos(BRIDGE_ANGLE)
		spawns.append(Vector3(rx, BRIDGE_Y + 2.3, rz))

	if antarctica_entry != null:
		spawns = antarctica_entry.pickups()
	elif skate_entry != null:
		spawns = skate_entry.pickups()
	elif volcano_entry != null:
		spawns = volcano_entry.pickups()
	elif snes_entry != null:
		spawns = snes_entry.pickups()
	elif desert_entry != null:
		spawns = desert_entry.pickups()
	elif graveyard_entry != null:
		spawns = graveyard_entry.pickups()

	var cube_mesh: Mesh = VISUALS.neon_turbo_cube_mesh()
	var ring_col := Color("#38bdf8")

	var shadow_tex := VISUALS.neon_cube_shadow_texture()
	var shadow_mat := StandardMaterial3D.new()
	shadow_mat.albedo_texture = shadow_tex
	shadow_mat.albedo_color = Color.WHITE
	shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow_mat.no_depth_test = false
	shadow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var shadow_quad := QuadMesh.new()
	shadow_quad.size = Vector2(5.2, 5.2)

	for pos in spawns:
		var area := Area3D.new()
		area.position = pos
		area.collision_layer = 0
		area.collision_mask = 2
		crates_root.add_child(area)

		var cs := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = 4.2
		cs.shape = sh
		area.add_child(cs)

		var visual := Node3D.new()
		visual.position.y = 0.52
		area.add_child(visual)

		var tilt := Node3D.new()
		tilt.rotation.x = deg_to_rad(-20.0)
		visual.add_child(tilt)

		var cube := MeshInstance3D.new()
		cube.name = "SmashCube"
		cube.mesh = cube_mesh
		cube.rotation.y = _rng.randf_range(0.0, TAU)
		cube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tilt.add_child(cube)

		var ring_root := Node3D.new()
		ring_root.position = Vector3(0.0, -1.96, 0.0)
		area.add_child(ring_root)

		var disc := MeshInstance3D.new()
		disc.mesh = shadow_quad
		disc.rotation.x = -PI * 0.5
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		disc.material_override = shadow_mat
		ring_root.add_child(disc)

		var entry := {
			"node": area, "visual": visual, "cube": cube, "ring": ring_root, "ring_col": ring_col,
			"pos": pos, "base_y": pos.y,
			"power": _roll_random_power(),
			"phase": _rng.randf_range(0.0, TAU), "active": true, "respawn": 0.0,
		}
		mystery_boxes.append(entry)
		_style_mystery(entry)


func _style_mystery(entry: Dictionary) -> void:
	# All mystery cubes match the active arena theme so players never see which random power awaits inside.
	var visual: Node3D = entry.get("visual")
	if is_instance_valid(visual):
		visual.scale = Vector3.ONE


func _spawn_cube_burst(entry: Dictionary) -> void:
	if not is_instance_valid(crates_root):
		return
	var cube_ref: MeshInstance3D = entry.get("cube")
	if not is_instance_valid(cube_ref) or cube_ref.mesh == null:
		return
	var burst := MeshInstance3D.new()
	burst.mesh = cube_ref.mesh
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var start_xform := cube_ref.global_transform
	crates_root.add_child(burst)
	burst.global_transform = start_xform
	var tw := burst.create_tween().set_parallel(true)
	tw.tween_property(burst, "scale", Vector3.ONE * 1.55, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(burst, "position:y", burst.position.y + 1.8, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(burst, "rotation:y", burst.rotation.y + 2.4, 0.36)
	tw.chain().tween_property(burst, "scale", Vector3.ONE * 0.05, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(burst.queue_free)


var _jump_pads: Array[Node3D] = []
var _jump_lock := {}

func _add_sky_jump(at: Vector3, yaw: float) -> void:
	var pad := StaticBody3D.new()
	pad.name = "LaunchRamp"
	pad.position = at
	pad.rotation.y = yaw
	pad.collision_layer = 1
	pad.collision_mask = 2
	geometry_root.add_child(pad)
	_jump_pads.append(pad)
	# A smaller reverse slope keeps the landing side traversable.
	var hull := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for x in [-7.0,7.0]:
		pts.append(Vector3(x,-.06,7.3))
		pts.append(Vector3(x,3,-7))
		pts.append(Vector3(x,-.06,-14.15))
	hull.points = pts
	var col := CollisionShape3D.new()
	col.shape = hull
	pad.add_child(col)
	var shell := VISUALS.material(Color("#0b4478"),.25,.45)
	var amber := VISUALS.material(Color("#ff7909"),.05,.5,.36)
	var cyan := VISUALS.material(Color("#4afaff"),0,.32,1.7)
	var face := VISUALS.material(Color("#008ec8"),.22,.38)
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for idx in [0,1,2,3,5,4,0,3,4,0,4,1,1,4,5,1,5,2,0,2,5,0,5,3]:
		mesh.add_vertex(pts[idx])
	mesh.generate_normals()
	var base := MeshInstance3D.new()
	base.mesh = mesh.commit()
	base.material_override = shell
	pad.add_child(base)
	var top := Node3D.new()
	top.position.y = 1.5
	top.rotation.x = atan2(3,14)
	pad.add_child(top)
	VISUALS.box(top,"BoostBlue",Vector3.ZERO,Vector3(13.8,.09,14.3),face).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	VISUALS.box(pad,"ReturnSlope",Vector3(0,1.5,-10.5),Vector3(14,.1,7.61),shell).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pad.get_node("ReturnSlope").rotation.x = -atan2(3,7)
	for side in [-1,1]:
		VISUALS.box(top,"AmberRail",Vector3(side*6.68,.06,0),Vector3(.58,.2,14.3),amber).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		VISUALS.box(top,"LightRail",Vector3(side*6.14,.10,0),Vector3(.31,.14,14.3),cyan).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for row in 3:
			VISUALS.box(top,"JumpArrow",Vector3(side*2.36,.1,row*3.9-4),Vector3(5.7,.1,1.03),cyan,-side*.51).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	VISUALS.box(top,"Lip",Vector3(0,.09,-6.9),Vector3(13.7,.16,.48),cyan).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _check_sky_jump(k: Kart3D) -> void:
	var id := k.get_instance_id()
	if _time < float(_jump_lock.get(id, -1.0)):
		return
	for pad in _jump_pads:
		var p := pad.to_local(k.global_position)
		if absf(p.x)>6.8 or p.z > -4.1 or p.z < -7.4 or p.y < 1.6 or p.y > 3.65:
			continue
		var forward := -pad.global_basis.z
		if k.velocity.dot(forward) < 5.0 or -k.global_basis.z.dot(forward) < .72 or k.velocity.y < -1:
			continue
		_jump_lock[id] = _time+1.5
		boost_pad_hit.emit(k)
		k.velocity.y = maxf(k.velocity.y,18.5)
		return

func reset_round() -> void:
	if antarctica_entry != null: antarctica_entry.reset()
	if skate_entry != null: skate_entry.reset()
	if volcano_entry != null: volcano_entry.reset()
	if snes_entry != null: snes_entry.reset()
	if desert_entry != null: desert_entry.reset()
	if graveyard_entry != null: graveyard_entry.reset()
	if is_instance_valid(crates_root):
		crates_root.visible = true
	_jump_lock.clear()
	match_active = false
	for i in range(pits.size() - 1, -1, -1):
		if pits[i]["is_trap"]:
			pits[i]["node"].queue_free()
			pits.remove_at(i)
	for h in tire_jam_hazards:
		if is_instance_valid(h["node"]):
			h["node"].queue_free()
	tire_jam_hazards.clear()
	for c in breakable_crates:
		c["active"] = true
		c["respawn"] = 0.0
		c["node"].visible = true
		c["col"].set_deferred("disabled", false)
	for m in mystery_boxes:
		m["active"] = true
		m["respawn"] = 0.0
		m["node"].visible = true
		m["power"] = GameConfig.POWER_ORDER[_rng.randi_range(0, GameConfig.POWER_ORDER.size() - 1)]
		_style_mystery(m)


func _physics_process(delta: float) -> void:
	if not match_active or not network_authoritative:
		return
	var karts := get_parent().get_node_or_null("Karts")
	if karts == null:
		return
	for node in karts.get_children():
		if not (node is Kart3D):
			continue
		var k := node as Kart3D
		if not k.is_alive or k.is_falling:
			continue
		if not _jump_pads.is_empty():
			_check_sky_jump(k)
		if snes_entry != null and snes_entry.check_boost_pads(k, _time):
			boost_pad_hit.emit(k)
		if antarctica_entry != null and k.global_position.y < -8.0:
			pit_entered.emit(k, k.global_position, -1)
			if k.is_falling:
				continue
		if volcano_entry != null and k.global_position.y < volcano_entry.LAVA_FALL_Y:
			if k.has_power(GameConfig.PowerType.PIT_HOVER):
				k.global_position.y = -0.25
				k.velocity.y = maxf(k.velocity.y, 1.5)
			else:
				pit_entered.emit(k, k.global_position, -1)
				if k.is_falling:
					continue
		var kp := k.global_position
		for p in pits:
			if p.get("is_trap", false) and (int(p["owner_id"]) == k.get_instance_id() or (int(p.get("owner_roster", -1)) >= 0 and int(p.get("owner_roster", -1)) == k.roster_idx)):
				continue
			var pp: Vector3 = p["pos"]
			var pr := float(p["radius"]) - 0.9
			var pdx := kp.x - pp.x
			var pdz := kp.z - pp.z
			if pdx * pdx + pdz * pdz < pr * pr and kp.y < pp.y + 1.8:
				pit_entered.emit(k, pp, int(p["owner_id"]))
				if k.is_falling:
					break
		for hi in range(tire_jam_hazards.size() - 1, -1, -1):
			var h: Dictionary = tire_jam_hazards[hi]
			if int(h["owner_id"]) == k.get_instance_id():
				continue
			var hp: Vector3 = h["pos"]
			var hdx := kp.x - hp.x
			var hdz := kp.z - hp.z
			if hdx * hdx + hdz * hdz < 17.64 and kp.y < 2.4:
				if is_instance_valid(h["node"]):
					h["node"].queue_free()
				tire_jam_hazards.remove_at(hi)
				tire_jam_triggered.emit(k, hp)
		if k.is_falling:
			continue
		for mi in mystery_boxes.size():
			var m: Dictionary = mystery_boxes[mi]
			if not m["active"]:
				continue
			var mp: Vector3 = m["pos"]
			var mdx := kp.x - mp.x
			var mdz := kp.z - mp.z
			if mdx * mdx + mdz * mdz < 25.0 and absf(kp.y - mp.y) < 3.6:
				if k.held_power != GameConfig.PowerType.NONE:
					if k.is_player:
						mystery_blocked.emit(k)
					break
				var picked := _roll_random_power()
				m["power"] = picked
				m["active"] = false
				m["respawn"] = 3.75 if frenzy_mode else 7.5
				_spawn_cube_burst(m)
				m["node"].visible = false
				mystery_state_changed.emit(mi, false, picked)
				mystery_collected.emit(k, picked)
				break


func _build_survival_ring() -> void:
	_survival_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 99.0
	tm.outer_radius = 101.0
	tm.rings = 48
	tm.ring_segments = 8
	_survival_ring.mesh = tm
	_survival_ring.position = Vector3(0.0, 0.25, 0.0)
	_survival_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_survival_ring.visible = false
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#ef4444")
	mat.emission_enabled = true
	mat.emission = Color("#ef4444")
	mat.emission_energy_multiplier = 2.0
	_survival_ring.material_override = mat
	geometry_root.add_child(_survival_ring)

static func enforce_outer_bounds(kart: CharacterBody3D) -> void:
	if not is_instance_valid(kart) or kart.get("is_falling"):
		return
	var aid := ""
	if GameConfig.arena_index >= 0 and GameConfig.arena_index < GameConfig.ARENAS.size():
		aid = String(GameConfig.ARENAS[GameConfig.arena_index].get("id", ""))
	var min_x := -PILOT.half_w() + 1.0
	var max_x := PILOT.half_w() - 1.0
	var min_z := -PILOT.half_h() + 1.0
	var max_z := PILOT.half_h() - 1.0
	match aid:
		"snes_battle":
			min_x = -118.0; max_x = 124.0; min_z = -118.0; max_z = 118.0
		"glacier":
			min_x = -164.2; max_x = 164.2; min_z = -112.2; max_z = 120.2
		"volcano":
			min_x = -145.6; max_x = 145.6; min_z = -117.8; max_z = 117.8
		"skatepark":
			min_x = -150.2; max_x = 150.2; min_z = -126.2; max_z = 126.2
		"desert":
			min_x = -114.2; max_x = 114.2; min_z = -84.2; max_z = 84.2
		"graveyard":
			min_x = -110.2; max_x = 110.2; min_z = -82.2; max_z = 82.2
	var p := kart.global_position
	var clamped := false
	var push_n := Vector3.ZERO
	if p.x < min_x:
		p.x = min_x; clamped = true; push_n.x += 1.0
	elif p.x > max_x:
		p.x = max_x; clamped = true; push_n.x -= 1.0
	if p.z < min_z:
		p.z = min_z; clamped = true; push_n.z += 1.0
	elif p.z > max_z:
		p.z = max_z; clamped = true; push_n.z -= 1.0
	if aid == "desert":
		var sum_xz := absf(p.x) + absf(p.z)
		if sum_xz > 170.2:
			var excess := (sum_xz - 170.2) * 0.5
			var sx := -1.0 if p.x >= 0.0 else 1.0
			var sz := -1.0 if p.z >= 0.0 else 1.0
			p.x += sx * excess
			p.z += sz * excess
			push_n += Vector3(sx, 0.0, sz).normalized()
			clamped = true
	elif aid == "glacier" and p.z < -46.0:
		var shore_dist := absf(p.x) * 0.556 - p.z * 0.831
		if shore_dist > 130.0:
			var over := shore_dist - 130.0
			var sx := -1.0 if p.x >= 0.0 else 1.0
			var nx := sx * 0.556
			var nz := 0.831
			p.x += nx * over
			p.z += nz * over
			push_n += Vector3(nx, 0.0, nz)
			clamped = true
	if clamped:
		kart.global_position = p
		var hn := Vector3(push_n.x, 0.0, push_n.z)
		if hn.length_squared() > 0.0001:
			hn = hn.normalized()
			var vn := Vector3(kart.velocity.x, 0.0, kart.velocity.z).dot(hn)
			if vn < 0.0:
				kart.velocity -= hn * vn
			var kb = kart.get("knockback_vel")
			if kb is Vector3:
				var kbn: float = Vector3(kb.x, 0.0, kb.z).dot(hn)
				if kbn < 0.0:
					kart.set("knockback_vel", kb - hn * kbn)


func _exit_tree() -> void:
	if active_instance == self:
		active_instance = null


static func is_position_on_ice(pos: Vector3, arena_hint: Arena3D = null) -> bool:
	var a := arena_hint if is_instance_valid(arena_hint) else active_instance
	if is_instance_valid(a) and a.antarctica_entry != null:
		return a.antarctica_entry.is_on_ice(pos)
	return false


# Skate Park integration
