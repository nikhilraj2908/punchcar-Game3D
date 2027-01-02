extends Node3D
class_name VictoryEffects
## 3D celebratory effects: GPU confetti, symmetrical fireworks, punch sparks,
## landing dust, floating 3D golden crown, floor spotlight shader, and hero rim lights.

const RING_SHADER := preload("res://assets/victory/shaders/victory_ring.gdshader")
const CONFETTI_TEX_PATH := "res://assets/victory/particles/confetti_piece.png"
const SPARK_TEX_PATH := "res://assets/victory/particles/spark_glow.png"
const DUST_TEX_PATH := "res://assets/victory/particles/dust_puff.png"
const COMIC_STICKERS := {
	"ko": preload("res://assets/ui/stickers/sticker_ko.png"),
	"smash": preload("res://assets/ui/stickers/sticker_smash.png"),
	"boom": preload("res://assets/ui/stickers/sticker_boom.png"),
	"punch": preload("res://assets/ui/stickers/sticker_punch.png"),
	"crash": preload("res://assets/ui/stickers/sticker_crash.png"),
	"turbo": preload("res://assets/ui/stickers/sticker_turbo.png"),
	"double_smash": preload("res://assets/ui/stickers/sticker_double_smash.png"),
	"victory": preload("res://assets/ui/stickers/sticker_victory.png"),
}

var _stage_anchor := Node3D.new()
var _crown := Node3D.new()
var _crown_halo: MeshInstance3D
var _crown_halo2: MeshInstance3D
var _crown_beam: MeshInstance3D
var _crown_light: OmniLight3D
var _floor_glow: MeshInstance3D
var _floor_mat: ShaderMaterial
var _rim_light: OmniLight3D
var _key_light: OmniLight3D

var _confetti_gpu: GPUParticles3D
var _fw_left: GPUParticles3D
var _fw_right: GPUParticles3D
var _punch_sparks: GPUParticles3D
var _dust_gpu: GPUParticles3D
var _punch_rings: Array[Dictionary] = []
var _win_stickers: Array[Dictionary] = []
var _sticker_rng := RandomNumberGenerator.new()

var _time := 0.0
var _crown_base_y := 3.35
var _is_daylight := false
var _is_low_end := false


func _ready() -> void:
	_is_low_end = OS.has_feature("android") and OS.get_processor_count() <= 4
	_build_effects()


func setup_for_stage(stage_pos: Vector3, stage_yaw: float, arena_idx: int, crown_height: float = 3.35) -> void:
	_time = 0.0
	_crown_base_y = crown_height + 0.42
	global_position = Vector3.ZERO
	_stage_anchor.global_position = stage_pos
	_stage_anchor.rotation.y = stage_yaw
	_crown.position = Vector3(0.0, _crown_base_y, 0.0)
	_crown.rotation = Vector3.ZERO
	_configure_for_arena(arena_idx)
	if is_instance_valid(_crown_light):
		_crown_light.light_energy = 2.4 if arena_idx == 4 else 1.8
		_crown_light.omni_range = 5.5
	if is_instance_valid(_crown_beam):
		var bmat := _crown_beam.material_override as StandardMaterial3D
		if bmat != null:
			bmat.albedo_color = Color(0.98, 0.75, 0.08, 0.92) if arena_idx == 4 else Color(1.0, 0.88, 0.25, 0.85)
	visible = true
	if is_instance_valid(_confetti_gpu):
		_confetti_gpu.restart()
		_confetti_gpu.emitting = true


func trigger_fireworks() -> void:
	for fw in [_fw_left, _fw_right]:
		if is_instance_valid(fw):
			fw.restart()
			fw.emitting = true
	Sound3D.play_firework_burst(0.70)


func trigger_punch_sparks(world_pos: Vector3) -> void:
	if is_instance_valid(_punch_sparks):
		_punch_sparks.global_position = world_pos
		_punch_sparks.restart()
		_punch_sparks.emitting = true
	_spawn_golden_ring(world_pos, 3.6)


func trigger_landing_dust(world_pos: Vector3) -> void:
	if is_instance_valid(_dust_gpu):
		_dust_gpu.global_position = world_pos + Vector3(0.0, 0.18, 0.0)
		_dust_gpu.restart()
		_dust_gpu.emitting = true


static func spawn_comic_sticker(parent: Node3D, world_pos: Vector3, keys: Array, sc: float, rng: RandomNumberGenerator) -> Dictionary:
	if not is_instance_valid(parent) or keys.is_empty():
		return {}
	var pick := String(keys[rng.randi() % keys.size()])
	var tex: Texture2D = COMIC_STICKERS.get(pick, null)
	if tex == null:
		return {}
	var sp := Sprite3D.new()
	sp.texture = tex
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.shaded = false
	sp.no_depth_test = true
	sp.transparent = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	sp.render_priority = 16
	sp.pixel_size = 0.0078 * sc
	sp.position = world_pos + Vector3(rng.randf_range(-1.1, 1.1), 0.0, rng.randf_range(-0.9, 0.9))
	sp.scale = Vector3.ONE * 0.25
	parent.add_child(sp)
	return {
		"type": "sticker",
		"node": sp,
		"start_y": sp.position.y,
		"ttl": 0.90,
		"max_ttl": 0.90,
	}


static func step_comic_sticker(item: Dictionary, frac: float) -> void:
	var node: Node3D = item.get("node")
	if not is_instance_valid(node):
		return
	var pop_sc := 1.0
	if frac < 0.16:
		pop_sc = lerpf(0.25, 1.24, frac / 0.16)
	elif frac < 0.34:
		pop_sc = lerpf(1.24, 1.0, (frac - 0.16) / 0.18)
	node.scale = Vector3.ONE * pop_sc
	node.position.y = float(item["start_y"]) + 1.65 * sin(frac * PI * 0.5)
	if node is Sprite3D:
		(node as Sprite3D).modulate.a = 1.0 if frac < 0.68 else clampf((1.0 - frac) / 0.32, 0.0, 1.0)


func trigger_win_sticker(world_pos: Vector3, keys: Array, sc: float = 1.20) -> void:
	if _win_stickers.size() >= 5:
		return
	var entry := spawn_comic_sticker(self, world_pos, keys, sc, _sticker_rng)
	if not entry.is_empty():
		_win_stickers.append(entry)


func step_effects(delta: float, active_idle: bool) -> void:
	_time += delta
	if is_instance_valid(_crown):
		_crown.rotation.y += delta * 1.15
		_crown.position.y = _crown_base_y + sin(_time * 2.4) * 0.18
		var halo_pulse := 1.0 + 0.08 * sin(_time * 4.2)
		if is_instance_valid(_crown_halo):
			_crown_halo.rotation.z = sin(_time * 1.4) * 0.06
			_crown_halo.scale = Vector3(halo_pulse, 1.0, halo_pulse)
		if is_instance_valid(_crown_halo2):
			_crown_halo2.rotation.y -= delta * 2.1
			_crown_halo2.rotation.x = 0.12 + sin(_time * 2.3) * 0.08
		if is_instance_valid(_crown_beam):
			_crown_beam.position.y = 1.15 + 0.06 * sin(_time * 4.5)
			_crown_beam.scale = Vector3(halo_pulse, 1.0, halo_pulse)
		if is_instance_valid(_crown_light):
			var base_e: float = 2.4 if _is_daylight else 1.8
			_crown_light.light_energy = base_e * (0.9 + 0.18 * sin(_time * 4.6))
	for i in range(_punch_rings.size() - 1, -1, -1):
		var item: Dictionary = _punch_rings[i]
		var node: MeshInstance3D = item["node"]
		item["ttl"] = float(item["ttl"]) - delta
		if not is_instance_valid(node) or float(item["ttl"]) <= 0.0:
			if is_instance_valid(node):
				node.queue_free()
			_punch_rings.remove_at(i)
			continue
		var frac := 1.0 - float(item["ttl"]) / float(item["max_ttl"])
		var s := lerpf(0.35, float(item["max_r"]), frac)
		node.scale = Vector3(s, s, s)
		var mat: StandardMaterial3D = item["mat"]
		mat.albedo_color.a = 1.0 - frac
	for i in range(_win_stickers.size() - 1, -1, -1):
		var ws: Dictionary = _win_stickers[i]
		var sn: Node = ws.get("node")
		ws["ttl"] = float(ws["ttl"]) - delta
		if not is_instance_valid(sn) or float(ws["ttl"]) <= 0.0:
			if is_instance_valid(sn):
				sn.queue_free()
			_win_stickers.remove_at(i)
			continue
		step_comic_sticker(ws, 1.0 - float(ws["ttl"]) / float(ws["max_ttl"]))
	if active_idle and is_instance_valid(_confetti_gpu) and not _confetti_gpu.emitting:
		_confetti_gpu.emitting = true


func cleanup_effects() -> void:
	for item in _punch_rings:
		var n: Node = item.get("node")
		if is_instance_valid(n):
			n.queue_free()
	_punch_rings.clear()
	for ws in _win_stickers:
		var sn: Node = ws.get("node")
		if is_instance_valid(sn):
			sn.queue_free()
	_win_stickers.clear()
	for gp in [_confetti_gpu, _fw_left, _fw_right, _punch_sparks, _dust_gpu]:
		if is_instance_valid(gp):
			gp.emitting = false
	visible = false


func _decorate_crown_highlight() -> void:
	if not is_instance_valid(_crown):
		return
	_crown.scale = Vector3.ONE * 1.18
	for child in _crown.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			var mat := mi.material_override as StandardMaterial3D
			if mat != null and mat.emission_enabled and mat.emission.r > 0.6:
				mat.albedo_color = Color("#f59e0b")
				mat.metallic = 0.86
				mat.roughness = 0.20
				mat.emission = Color("#b45309")
				mat.emission_energy_multiplier = 1.05
		mi_cast_off(child)

	# Dark high-contrast rim collar & royal cushion so gold prongs read crisply even in Sky Deck daylight
	var trim := MeshInstance3D.new()
	var tm_trim := CylinderMesh.new()
	tm_trim.top_radius = 1.06
	tm_trim.bottom_radius = 0.90
	tm_trim.height = 0.18
	tm_trim.radial_segments = 20
	trim.mesh = tm_trim
	trim.position = Vector3(0.0, -0.27, 0.0)
	trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color("#0f172a")
	trim_mat.metallic = 0.55
	trim_mat.roughness = 0.30
	trim.material_override = trim_mat
	_crown.add_child(trim)

	var cushion := MeshInstance3D.new()
	var cm_cush := SphereMesh.new()
	cm_cush.radius = 0.68
	cm_cush.height = 0.72
	cm_cush.radial_segments = 16
	cm_cush.rings = 8
	cushion.mesh = cm_cush
	cushion.position = Vector3(0.0, 0.06, 0.0)
	cushion.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cush_mat := StandardMaterial3D.new()
	cush_mat.albedo_color = Color("#1e1b4b")
	cush_mat.roughness = 0.55
	cushion.material_override = cush_mat
	_crown.add_child(cushion)

	_crown_halo = MeshInstance3D.new()
	var th := TorusMesh.new()
	th.inner_radius = 1.24
	th.outer_radius = 1.32
	th.rings = 28
	th.ring_segments = 8
	_crown_halo.mesh = th
	_crown_halo.position = Vector3(0.0, -0.32, 0.0)
	_crown_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hmat := StandardMaterial3D.new()
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.albedo_color = Color("#f59e0b")
	_crown_halo.material_override = hmat
	_crown.add_child(_crown_halo)

	_crown_halo2 = MeshInstance3D.new()
	var th2 := TorusMesh.new()
	th2.inner_radius = 0.72
	th2.outer_radius = 0.80
	th2.rings = 28
	th2.ring_segments = 8
	_crown_halo2.mesh = th2
	_crown_halo2.position = Vector3(0.0, 0.94, 0.0)
	_crown_halo2.rotation.x = 0.12
	_crown_halo2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hmat2 := StandardMaterial3D.new()
	hmat2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat2.albedo_color = Color("#06b6d4")
	_crown_halo2.material_override = hmat2
	_crown.add_child(_crown_halo2)

	# Sleek floating overhead highlight halo ring above prongs (no murky haze cone)
	_crown_beam = MeshInstance3D.new()
	var bm := TorusMesh.new()
	bm.inner_radius = 0.40
	bm.outer_radius = 0.49
	bm.rings = 24
	bm.ring_segments = 8
	_crown_beam.mesh = bm
	_crown_beam.position = Vector3(0.0, 1.15, 0.0)
	_crown_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = Color("#f59e0b")
	_crown_beam.material_override = bmat
	_crown.add_child(_crown_beam)

	_crown_light = OmniLight3D.new()
	_crown_light.position = Vector3(0.0, 0.40, 0.0)
	_crown_light.light_color = Color("#f59e0b")
	_crown_light.light_energy = 2.0
	_crown_light.omni_range = 5.5
	_crown_light.shadow_enabled = false
	_crown.add_child(_crown_light)


func mi_cast_off(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_effects() -> void:
	_stage_anchor.name = "StageAnchor"
	add_child(_stage_anchor)

	# 1. Floor spotlight & expanding golden/cyan shader rings
	_floor_glow = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(11.5, 11.5)
	_floor_glow.mesh = qm
	_floor_glow.rotation.x = -PI * 0.5
	_floor_glow.position = Vector3(0.0, 0.06, 0.0)
	_floor_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_floor_mat = ShaderMaterial.new()
	_floor_mat.shader = RING_SHADER
	_floor_glow.material_override = _floor_mat
	_stage_anchor.add_child(_floor_glow)

	# 2. Floating stylized 3D golden crown
	_build_3d_crown()
	_decorate_crown_highlight()
	_stage_anchor.add_child(_crown)

	# 3. Soft golden rim light & key fill (shadows OFF for mobile perf)
	_rim_light = OmniLight3D.new()
	_rim_light.name = "RimLight"
	_rim_light.position = Vector3(-2.6, 4.4, 4.8)
	_rim_light.light_color = Color("#fde047")
	_rim_light.light_energy = 3.2
	_rim_light.omni_range = 15.0
	_rim_light.shadow_enabled = false
	_stage_anchor.add_child(_rim_light)

	_key_light = OmniLight3D.new()
	_key_light.position = Vector3(2.8, 3.2, -5.2)
	_key_light.light_color = Color("#7dd3fc")
	_key_light.light_energy = 1.6
	_key_light.omni_range = 14.0
	_key_light.shadow_enabled = false
	_stage_anchor.add_child(_key_light)

	# 4. GPU Particle Systems
	var confetti_tex := _load_victory_tex(CONFETTI_TEX_PATH, "confetti")
	var anim_p := AnimationPlayer.new()
	anim_p.name = "VictoryPulsePlayer"
	add_child(anim_p)
	var anim := Animation.new()
	anim.length = 2.0
	anim.loop_mode = Animation.LOOP_PINGPONG
	var track := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(track, "StageAnchor/RimLight:omni_range")
	anim.track_insert_key(track, 0.0, 13.0)
	anim.track_insert_key(track, 1.0, 16.5)
	anim.track_insert_key(track, 2.0, 13.0)
	var lib := AnimationLibrary.new()
	lib.add_animation("pulse", anim)
	anim_p.add_animation_library("victory", lib)
	anim_p.play("victory/pulse")
	var spark_tex := _load_victory_tex(SPARK_TEX_PATH, "spark")
	var dust_tex := _load_victory_tex(DUST_TEX_PATH, "dust")

	_confetti_gpu = _make_confetti_particles(confetti_tex)
	_confetti_gpu.position = Vector3(0.0, 8.8, 0.0)
	_stage_anchor.add_child(_confetti_gpu)

	_fw_left = _make_firework_particles(spark_tex, true)
	_fw_left.position = Vector3(-8.8, 6.8, 10.5)
	_stage_anchor.add_child(_fw_left)

	_fw_right = _make_firework_particles(spark_tex, false)
	_fw_right.position = Vector3(8.8, 6.8, 10.5)
	_stage_anchor.add_child(_fw_right)

	_punch_sparks = _make_impact_spark_particles(spark_tex)
	add_child(_punch_sparks)

	_dust_gpu = _make_dust_particles(dust_tex)
	add_child(_dust_gpu)


func _configure_for_arena(arena_idx: int) -> void:
	var theme: Dictionary = GameConfig.ARENAS[clampi(arena_idx, 0, GameConfig.ARENAS.size() - 1)]
	var tid := String(theme.get("id", ""))
	_is_daylight = (tid == "skydeck" or tid == "skatepark" or tid == "glacier" or tid == "snes_battle")
	if _floor_mat != null:
		_floor_mat.set_shader_parameter("brightness", 1.32 if _is_daylight else 1.05)
		_floor_mat.set_shader_parameter("contrast_dark", 0.92 if _is_daylight else 0.0)
		_floor_mat.set_shader_parameter("ring_color", Color("#f59e0b") if _is_daylight else Color("#facc15"))
		_floor_mat.set_shader_parameter("accent_color", Color("#0284c7") if _is_daylight else Color("#22d3ee"))
	if is_instance_valid(_rim_light):
		_rim_light.light_energy = 2.1 if _is_daylight else 3.4
	if is_instance_valid(_key_light):
		_key_light.light_energy = 1.1 if _is_daylight else 1.7
	if is_instance_valid(_confetti_gpu):
		var pmat := _confetti_gpu.process_material as ParticleProcessMaterial
		if pmat != null:
			pmat.color_ramp = _build_confetti_ramp(_is_daylight)
		var dmat := (_confetti_gpu.draw_pass_1 as QuadMesh).material as StandardMaterial3D
		if dmat != null:
			dmat.emission_enabled = not _is_daylight
			dmat.emission = Color("#fde047") if not _is_daylight else Color.BLACK
			dmat.emission_energy_multiplier = 0.45 if not _is_daylight else 0.0


func _build_3d_crown() -> void:
	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color("#fbbf24")
	gold_mat.metallic = 0.85
	gold_mat.roughness = 0.20
	gold_mat.emission_enabled = true
	gold_mat.emission = Color("#f59e0b")
	gold_mat.emission_energy_multiplier = 0.75

	var gem_cyan := StandardMaterial3D.new()
	gem_cyan.albedo_color = Color("#22d3ee")
	gem_cyan.emission_enabled = true
	gem_cyan.emission = Color("#22d3ee")
	gem_cyan.emission_energy_multiplier = 1.8

	var base_ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.56
	tm.outer_radius = 0.76
	base_ring.mesh = tm
	base_ring.material_override = gold_mat
	base_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_crown.add_child(base_ring)

	var band := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.72
	bm.bottom_radius = 0.66
	bm.height = 0.28
	bm.radial_segments = 16
	band.mesh = bm
	band.position.y = 0.12
	band.material_override = gold_mat
	band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_crown.add_child(band)

	var points := 6
	for k in points:
		var ang := float(k) * TAU / float(points)
		var pos := Vector3(cos(ang) * 0.64, 0.48, sin(ang) * 0.64)
		var spire := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.03
		cm.bottom_radius = 0.14
		cm.height = 0.50
		cm.radial_segments = 8
		spire.mesh = cm
		spire.position = pos
		spire.rotation.z = -cos(ang) * 0.16
		spire.rotation.x = sin(ang) * 0.16
		spire.material_override = gold_mat
		spire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_crown.add_child(spire)

		var pearl := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.09
		sm.height = 0.18
		pearl.mesh = sm
		pearl.position = pos + Vector3(cos(ang) * 0.04, 0.26, sin(ang) * 0.04)
		pearl.material_override = gem_cyan if (k % 2 == 0) else gold_mat
		pearl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_crown.add_child(pearl)


func _make_confetti_particles(tex: Texture2D) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.amount = 46 if _is_low_end else 84
	gp.lifetime = 3.2
	gp.explosiveness = 0.06
	gp.randomness = 0.55
	gp.emitting = false
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(5.2, 0.4, 5.2)
	pm.direction = Vector3(0.0, -1.0, 0.0)
	pm.spread = 38.0
	pm.initial_velocity_min = 1.6
	pm.initial_velocity_max = 3.2
	pm.gravity = Vector3(0.0, -2.4, 0.0)
	pm.damping_min = 0.8
	pm.damping_max = 1.6
	pm.angular_velocity_min = -180.0
	pm.angular_velocity_max = 180.0
	pm.scale_min = 0.75
	pm.scale_max = 1.25
	pm.color_ramp = _build_confetti_ramp(false)
	gp.process_material = pm

	var qm := QuadMesh.new()
	qm.size = Vector2(0.32, 0.20)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = tex
	qm.material = mat
	gp.draw_pass_1 = qm
	return gp


func _build_confetti_ramp(daylight: bool) -> GradientTexture1D:
	var g := Gradient.new()
	if daylight:
		g.colors = PackedColorArray([Color("#d97706"), Color("#0284c7"), Color("#ea580c"), Color("#b45309")])
	else:
		g.colors = PackedColorArray([Color("#facc15"), Color("#22d3ee"), Color("#fb923c"), Color("#f8fafc")])
	g.offsets = PackedFloat32Array([0.0, 0.34, 0.68, 1.0])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	return gt


func _make_firework_particles(tex: Texture2D, cyan_gold: bool) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.amount = 36 if _is_low_end else 64
	gp.lifetime = 1.35
	gp.one_shot = true
	gp.explosiveness = 0.94
	gp.randomness = 0.25
	gp.emitting = false
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.35
	pm.direction = Vector3(0.0, 0.35, 0.0)
	pm.spread = 180.0
	pm.initial_velocity_min = 6.5
	pm.initial_velocity_max = 12.5
	pm.gravity = Vector3(0.0, -5.8, 0.0)
	pm.damping_min = 1.4
	pm.damping_max = 2.6
	pm.scale_min = 0.65
	pm.scale_max = 1.45
	var g := Gradient.new()
	if cyan_gold:
		g.colors = PackedColorArray([Color("#ffffff"), Color("#22d3ee"), Color("#facc15"), Color(0.14, 0.82, 0.93, 0.0)])
	else:
		g.colors = PackedColorArray([Color("#fffbeb"), Color("#facc15"), Color("#f97316"), Color(0.98, 0.45, 0.08, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.22, 0.62, 1.0])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	gp.process_material = pm

	var qm := QuadMesh.new()
	qm.size = Vector2(0.55, 0.55)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = tex
	qm.material = mat
	gp.draw_pass_1 = qm
	return gp


func _make_impact_spark_particles(tex: Texture2D) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.amount = 22 if _is_low_end else 38
	gp.lifetime = 0.60
	gp.one_shot = true
	gp.explosiveness = 0.95
	gp.emitting = false
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.22
	pm.spread = 180.0
	pm.initial_velocity_min = 4.2
	pm.initial_velocity_max = 8.8
	pm.gravity = Vector3(0.0, -4.0, 0.0)
	pm.scale_min = 0.6
	pm.scale_max = 1.25
	var g := Gradient.new()
	g.colors = PackedColorArray([Color("#ffffff"), Color("#facc15"), Color("#fb923c"), Color(1.0, 0.6, 0.1, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.65, 1.0])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	gp.process_material = pm

	var qm := QuadMesh.new()
	qm.size = Vector2(0.46, 0.46)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = tex
	qm.material = mat
	gp.draw_pass_1 = qm
	return gp


func _make_dust_particles(tex: Texture2D) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.amount = 16 if _is_low_end else 26
	gp.lifetime = 0.72
	gp.one_shot = true
	gp.explosiveness = 0.90
	gp.emitting = false
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_height = 0.15
	pm.emission_ring_radius = 1.7
	pm.emission_ring_inner_radius = 1.1
	pm.direction = Vector3(0.0, 0.35, 0.0)
	pm.spread = 70.0
	pm.initial_velocity_min = 1.8
	pm.initial_velocity_max = 3.6
	pm.gravity = Vector3(0.0, 0.4, 0.0)
	pm.damping_min = 2.2
	pm.damping_max = 3.2
	pm.scale_min = 0.85
	pm.scale_max = 1.65
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.92, 0.94, 0.98, 0.65), Color(0.85, 0.88, 0.94, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 1.0])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	gp.process_material = pm

	var qm := QuadMesh.new()
	qm.size = Vector2(0.85, 0.85)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = tex
	qm.material = mat
	gp.draw_pass_1 = qm
	return gp


func _spawn_golden_ring(pos: Vector3, max_r: float) -> void:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.65
	tm.outer_radius = 0.92
	mi.mesh = tm
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("#facc15")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mat
	add_child(mi)
	_punch_rings.append({"node": mi, "mat": mat, "max_r": max_r, "ttl": 0.36, "max_ttl": 0.36})


func _load_victory_tex(res_path: String, kind: String) -> Texture2D:
	if ResourceLoader.exists(res_path, "Texture2D"):
		var loaded := load(res_path) as Texture2D
		if loaded != null:
			return loaded
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	var fb := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			if kind == "confetti":
				fb.set_pixel(x, y, Color.WHITE)
			else:
				var dx := (float(x) + 0.5 - 16.0) / 16.0
				var dy := (float(y) + 0.5 - 16.0) / 16.0
				var a := clampf(1.0 - sqrt(dx * dx + dy * dy), 0.0, 1.0)
				fb.set_pixel(x, y, Color(1.0, 1.0, 1.0, a * a))
	return ImageTexture.create_from_image(fb)
