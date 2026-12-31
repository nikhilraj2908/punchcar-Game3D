extends Node3D
## Stylized Desert Scrapyard Arena replacing Beach Smash (slot 6).
## Features octagonal sand compound, corrugated drive-through & closed containers,
## wooden crate pyramids & ramps, outer road & chain-link fence, sandstone mesas,
## purple chevron vortex pits, golden desert lighting/shadows, and open spawns.

const Art = preload("res://scripts/arena_visuals.gd")

const FLOOR_SHADER := preload("res://assets/desert/desert_floor.gdshader")
const VORTEX_SHADER := preload("res://assets/desert/desert_pit_vortex.gdshader")
const WIND_SHADER := preload("res://assets/desert/wind_streak.gdshader")

const TEX_SAND_ARENA := preload("res://assets/desert/desert_sand_arena.png")
const TEX_SAND_NORMAL := preload("res://assets/desert/desert_sand_normal.png")
const TEX_SAND_ROUGH := preload("res://assets/desert/desert_sand_rough.png")
const TEX_SAND_GRAIN := preload("res://assets/desert/desert_sand_grain.png")
const TEX_SAND_GRAIN_NORMAL := preload("res://assets/desert/desert_sand_grain_normal.png")
const TEX_MESA_ROCK := preload("res://assets/desert/mesa_rock.png")
const TEX_MESA_ROCK_NORMAL := preload("res://assets/desert/mesa_rock_normal.png")
const TEX_CONT_DETAIL := preload("res://assets/desert/container_detail.png")
const TEX_CONT_NORMAL := preload("res://assets/desert/container_normal.png")
const TEX_WOOD_CRATE := preload("res://assets/desert/wood_crate.png")
const TEX_WOOD_NORMAL := preload("res://assets/desert/wood_crate_normal.png")
const TEX_WOOD_RAMP := preload("res://assets/desert/wood_ramp.png")
const TEX_CHAIN_FENCE := preload("res://assets/desert/chain_fence.png")
const TEX_ASPHALT := preload("res://assets/desert/asphalt_road.png")
const TEX_CHEVRON := preload("res://assets/desert/hazard_chevron.png")

const HALF_X := 116.0
const HALF_Z := 86.0
const CUT := 30.0

var _obstacle_boxes: Array[Dictionary] = []
var _pit_specs: Array[Dictionary] = []
var _crate_mat: StandardMaterial3D
var _ramp_mat: StandardMaterial3D
var _trim_steel_mat: StandardMaterial3D
var _dark_steel_mat: StandardMaterial3D
var _red_barrier_mat: StandardMaterial3D
var _white_barrier_mat: StandardMaterial3D
var _rubber_mat: StandardMaterial3D
var _cont_mat_cache: Dictionary = {}
var _sand_shader_mat: ShaderMaterial
var _boost_cooldowns: Dictionary = {}

# Ambient Wind streaks across the desert arena
var _wind_mmi: MultiMeshInstance3D
var _wind_mat: ShaderMaterial


func build(arena) -> void:
	set_process(false)
	_init_shared_materials()
	var col_body := StaticBody3D.new()
	col_body.name = "DesertCompoundBody"
	col_body.collision_layer = 1
	col_body.collision_mask = 2
	add_child(col_body)

	_build_ground_and_road(col_body)
	_build_asphalt_entrance()
	_build_perimeter(col_body)
	_build_distant_mesas_and_flora()
	_build_watchtowers()
	_build_containers(col_body)
	_build_wooden_crates_and_ramps(col_body)
	_build_barrels(col_body)
	_build_hazard_pits(arena)
	_build_wind()

	arena.gate_positions.clear()
	arena.gate_yaws.clear()
	arena.gate_shutters.clear()
	arena.open_spawn_points = _compute_open_spawns()


func _init_shared_materials() -> void:
	_crate_mat = StandardMaterial3D.new()
	_crate_mat.albedo_texture = TEX_WOOD_CRATE
	_crate_mat.normal_enabled = true
	_crate_mat.normal_texture = TEX_WOOD_NORMAL
	_crate_mat.normal_scale = 0.85
	_crate_mat.roughness = 0.86
	_crate_mat.metallic = 0.04

	_ramp_mat = StandardMaterial3D.new()
	_ramp_mat.albedo_texture = TEX_WOOD_RAMP
	_ramp_mat.roughness = 0.82
	_ramp_mat.metallic = 0.04

	_trim_steel_mat = StandardMaterial3D.new()
	_trim_steel_mat.albedo_color = Color("#b8c2cc")
	_trim_steel_mat.metallic = 0.55
	_trim_steel_mat.roughness = 0.36

	_dark_steel_mat = StandardMaterial3D.new()
	_dark_steel_mat.albedo_color = Color("#343c47")
	_dark_steel_mat.metallic = 0.45
	_dark_steel_mat.roughness = 0.55

	_red_barrier_mat = StandardMaterial3D.new()
	_red_barrier_mat.albedo_color = Color("#d13b2e")
	_red_barrier_mat.roughness = 0.68
	_red_barrier_mat.metallic = 0.06

	_white_barrier_mat = StandardMaterial3D.new()
	_white_barrier_mat.albedo_color = Color("#ede7dc")
	_white_barrier_mat.roughness = 0.70
	_white_barrier_mat.metallic = 0.04

	_rubber_mat = StandardMaterial3D.new()
	_rubber_mat.albedo_color = Color("#20242a")
	_rubber_mat.roughness = 0.88
	_rubber_mat.metallic = 0.05


func _octagon_pts(expand: float = 0.0) -> Array[Vector2]:
	var hx := HALF_X + expand
	var hz := HALF_Z + expand
	var cx := HALF_X - CUT + expand * 0.42
	var cz := HALF_Z - CUT + expand * 0.42
	return [
		Vector2(-cx, -hz),
		Vector2(cx, -hz),
		Vector2(hx, -cz),
		Vector2(hx, cz),
		Vector2(cx, hz),
		Vector2(-cx, hz),
		Vector2(-hx, cz),
		Vector2(-hx, -cz),
	]


func _build_ground_and_road(col_body: StaticBody3D) -> void:
	# Playable ground collision box
	var fcol := CollisionShape3D.new()
	var fbox := BoxShape3D.new()
	fbox.size = Vector3(264.0, 2.0, 204.0)
	fcol.shape = fbox
	fcol.position = Vector3(0.0, -1.0, 0.0)
	col_body.add_child(fcol)

	# Expansive sunlit desert ground with baked track layout & fine sand ripples
	var desert := MeshInstance3D.new()
	desert.name = "DesertSandPlain"
	var pm := PlaneMesh.new()
	pm.size = Vector2(330.0, 270.0)
	desert.mesh = pm
	desert.position = Vector3(0.0, 0.0, 0.0)
	desert.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var smat := ShaderMaterial.new()
	smat.shader = FLOOR_SHADER
	smat.set_shader_parameter("arena_sand_tex", TEX_SAND_ARENA)
	smat.set_shader_parameter("detail_normal", TEX_SAND_NORMAL)
	smat.set_shader_parameter("detail_rough", TEX_SAND_ROUGH)
	smat.set_shader_parameter("grain_tex", TEX_SAND_GRAIN)
	smat.set_shader_parameter("grain_normal", TEX_SAND_GRAIN_NORMAL)
	smat.set_shader_parameter("arena_span", Vector2(264.0, 204.0))
	smat.set_shader_parameter("detail_tile", 13.0)
	smat.set_shader_parameter("grain_tile", 3.2)
	_sand_shader_mat = smat
	desert.material_override = smat
	add_child(desert)

	# Rolling sculpted exterior sand dunes rising organically beyond the highway ring
	_build_exterior_dunes(smat)

	# Outer octagonal highway ring just outside chain-link fence
	var inner_ring := _octagon_pts(9.5)
	var outer_ring := _octagon_pts(22.5)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v_acc := 0.0
	for i in inner_ring.size():
		var nxt := (i + 1) % inner_ring.size()
		var i0 := Vector3(inner_ring[i].x, 0.03, inner_ring[i].y)
		var i1 := Vector3(inner_ring[nxt].x, 0.03, inner_ring[nxt].y)
		var o0 := Vector3(outer_ring[i].x, 0.03, outer_ring[i].y)
		var o1 := Vector3(outer_ring[nxt].x, 0.03, outer_ring[nxt].y)
		var seg_len := i0.distance_to(i1)
		var v_nxt := v_acc + seg_len / 18.0
		_quad_uv(st, i0, o0, o1, i1, Vector3.UP, Vector2(0.0, v_acc), Vector2(1.0, v_acc), Vector2(1.0, v_nxt), Vector2(0.0, v_nxt))
		v_acc = v_nxt
	var road_mesh := st.commit()
	var road_mi := MeshInstance3D.new()
	road_mi.name = "OuterAsphaltRoad"
	road_mi.mesh = road_mesh
	road_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rmat := StandardMaterial3D.new()
	rmat.albedo_texture = TEX_ASPHALT
	rmat.roughness = 0.88
	rmat.metallic = 0.04
	road_mi.material_override = rmat
	add_child(road_mi)


func _build_asphalt_entrance() -> void:
	# Bottom-left chamfered pad connecting arena floor cleanly toward the outer road
	var pad := MeshInstance3D.new()
	pad.name = "AsphaltEntrancePad"
	var bm := BoxMesh.new()
	bm.size = Vector3(26.0, 0.10, 34.0)
	pad.mesh = bm
	pad.position = Vector3(-84.0, 0.03, 56.0)
	pad.rotation.y = PI * 0.25
	pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var amat := StandardMaterial3D.new()
	amat.albedo_color = Color("#545961")
	amat.roughness = 0.86
	pad.material_override = amat
	add_child(pad)

	var stripe_mat := StandardMaterial3D.new()
	stripe_mat.albedo_color = Color("#f0efe8")
	stripe_mat.roughness = 0.6
	for k in 3:
		var st := MeshInstance3D.new()
		var sbm := BoxMesh.new()
		sbm.size = Vector3(0.75, 0.12, 4.4)
		st.mesh = sbm
		st.position = Vector3(-84.0 + float(k - 1) * 5.8, 0.04, 56.0 - float(k - 1) * 5.8)
		st.rotation.y = PI * 0.25
		st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		st.material_override = stripe_mat
		add_child(st)


func _build_perimeter(col_body: StaticBody3D) -> void:
	var barrier_pts := _octagon_pts(0.0)
	var fence_pts := _octagon_pts(5.0)

	var red_xforms: Array[Transform3D] = []
	var white_xforms: Array[Transform3D] = []
	var tire_xforms: Array[Transform3D] = []
	var fence_panel_xforms: Array[Transform3D] = []
	var post_xforms: Array[Transform3D] = []

	for seg_idx in barrier_pts.size():
		var p0 := barrier_pts[seg_idx]
		var p1 := barrier_pts[(seg_idx + 1) % barrier_pts.size()]
		var dir2 := (p1 - p0).normalized()
		var seg_len := p0.distance_to(p1)
		var yaw := atan2(-dir2.y, dir2.x)
		var mid := (p0 + p1) * 0.5
		var is_entrance := (seg_idx == 5) # SW chamfer (P5 -> P6) has open gate

		# Invisible tall thick wall along every octagon side so cars never exit the arena
		var out2 := Vector2(dir2.y, -dir2.x)
		var wcol := CollisionShape3D.new()
		var wsh := BoxShape3D.new()
		wsh.size = Vector3(seg_len + 8.0, 56.0, 8.0)
		wcol.shape = wsh
		wcol.position = Vector3(mid.x + out2.x * 2.7, 22.0, mid.y + out2.y * 2.7)
		wcol.rotation.y = yaw
		col_body.add_child(wcol)

		# Segmented red/white jersey barriers along inside perimeter (skip center gap of SW entrance)
		var count := int(floor(seg_len / 5.2))
		var step := seg_len / float(maxi(count, 1))
		for k in count:
			var frac := (float(k) + 0.5) / float(count)
			if is_entrance and absf(frac - 0.5) < 0.30:
				continue
			var bp := p0.lerp(p1, frac)
			var b_xf := Transform3D(Basis(Vector3.UP, yaw), Vector3(bp.x, 1.1, bp.y))
			if ((k + seg_idx) % 2) == 0:
				red_xforms.append(b_xf)
			else:
				white_xforms.append(b_xf)

		# Corner tire stacks inside chamfer corners (leaving SW asphalt entrance clear)
		if (seg_idx % 2) == 1:
			var n2 := Vector2(-dir2.y, dir2.x)
			var t_count := 8 if not is_entrance else 4
			for ti in t_count:
				var tf := (float(ti) + 0.5) / float(t_count)
				if is_entrance and absf(tf - 0.5) < 0.34:
					continue
				var tp := p0.lerp(p1, tf) + n2 * 1.25
				for stack_h in 2:
					var tz := 0.55 + float(stack_h) * 0.92
					tire_xforms.append(Transform3D(Basis(Vector3.UP, tf * 1.3), Vector3(tp.x, tz, tp.y)))

		# Outer Chain-link Fence along expanded octagon
		var fp0 := fence_pts[seg_idx]
		var fp1 := fence_pts[(seg_idx + 1) % fence_pts.size()]
		var f_len := fp0.distance_to(fp1)
		var f_dir := (fp1 - fp0).normalized()
		var f_yaw := atan2(-f_dir.y, f_dir.x)
		var panels := int(ceil(f_len / 9.5))
		for pi in panels:
			var pfrac := (float(pi) + 0.5) / float(panels)
			var fp_mid := fp0.lerp(fp1, pfrac)
			if is_entrance and absf(pfrac - 0.5) < 0.28:
				continue
			var pw := (f_len / float(panels)) * 1.02
			fence_panel_xforms.append(Transform3D(Basis(Vector3.UP, f_yaw).scaled(Vector3(pw / 8.0, 1.0, 1.0)), Vector3(fp_mid.x, 3.0, fp_mid.y)))
			var post_pt := fp0.lerp(fp1, float(pi) / float(panels))
			post_xforms.append(Transform3D(Basis(), Vector3(post_pt.x, 3.1, post_pt.y)))
		post_xforms.append(Transform3D(Basis(), Vector3(fp1.x, 3.1, fp1.y)))

	# Two open swing gate wings flanking the bottom-left asphalt driveway
	var sw0 := fence_pts[5]
	var sw1 := fence_pts[6]
	var sw_dir := (sw1 - sw0).normalized()
	var sw_yaw := atan2(-sw_dir.y, sw_dir.x)
	for side: float in [-1.0, 1.0]:
		var frac: float = 0.22 if side < 0.0 else 0.78
		var hinge: Vector2 = sw0.lerp(sw1, frac)
		var gate_yaw: float = sw_yaw + (0.72 if side < 0.0 else -0.72)
		var g_dir := Vector2(cos(gate_yaw), -sin(gate_yaw))
		var g_mid: Vector2 = hinge + g_dir * (side * -4.2)
		fence_panel_xforms.append(Transform3D(Basis(Vector3.UP, gate_yaw).scaled(Vector3(1.05, 1.0, 1.0)), Vector3(g_mid.x, 3.0, g_mid.y)))
		post_xforms.append(Transform3D(Basis(), Vector3(hinge.x, 3.2, hinge.y)))

	# Batch Red & White Jersey Barriers
	var b_mesh := BoxMesh.new()
	b_mesh.size = Vector3(5.0, 2.2, 1.65)
	_batch(self, "RedJerseyBarriers", b_mesh, _red_barrier_mat, red_xforms, false)
	_batch(self, "WhiteJerseyBarriers", b_mesh, _white_barrier_mat, white_xforms, false)

	# Batch Tire Stacks
	var t_mesh := TorusMesh.new()
	t_mesh.inner_radius = 0.65
	t_mesh.outer_radius = 1.45
	t_mesh.rings = 14
	t_mesh.ring_segments = 8
	_batch(self, "CornerTireWalls", t_mesh, _rubber_mat, tire_xforms, false)

	# Batch Chain-Link Fence Mesh & Steel Posts (1-quad avoids 6-face overdraw)
	var f_quad := QuadMesh.new()
	f_quad.size = Vector2(8.0, 5.8)
	var f_mat := StandardMaterial3D.new()
	f_mat.albedo_texture = TEX_CHAIN_FENCE
	f_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	f_mat.alpha_scissor_threshold = 0.35
	f_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	f_mat.uv1_scale = Vector3(3.0, 2.2, 1.0)
	f_mat.roughness = 0.42
	f_mat.metallic = 0.65
	_batch(self, "ChainLinkFence", f_quad, f_mat, fence_panel_xforms, false)

	var p_mesh := CylinderMesh.new()
	p_mesh.top_radius = 0.20
	p_mesh.bottom_radius = 0.22
	p_mesh.height = 6.2
	p_mesh.radial_segments = 8
	_batch(self, "FencePosts", p_mesh, _trim_steel_mat, post_xforms, false)


func _build_containers(col_body: StaticBody3D) -> void:
	# Hero foreground-right BLUE OPEN DRIVE-THROUGH CONTAINER
	_add_shipping_container(col_body, Vector3(34.0, 0.0, 14.0), -0.34, Vector3(12.6, 9.0, 23.0), Color("#2c7ec4"), true)
	# Back-left BLUE DRIVE-THROUGH CONTAINER
	_add_shipping_container(col_body, Vector3(-28.0, 0.0, -40.0), 0.06, Vector3(12.2, 8.8, 21.0), Color("#2c7ec4"), true)
	# Center ORANGE CONTAINER
	_add_shipping_container(col_body, Vector3(-2.0, 0.0, -14.0), -0.04, Vector3(10.0, 7.6, 20.0), Color("#e5801c"), false)
	# Right-mid RED CONTAINER beside hero tunnel
	_add_shipping_container(col_body, Vector3(58.0, 0.0, -6.0), -0.34, Vector3(10.4, 7.6, 20.0), Color("#cb4130"), false)
	# Back-right PURPLE CONTAINER
	_add_shipping_container(col_body, Vector3(44.0, 0.0, -48.0), 0.05, Vector3(10.4, 7.6, 20.5), Color("#843da6"), false)


func _get_container_mats(base_col: Color) -> Array[StandardMaterial3D]:
	var key := base_col.to_html(false)
	if _cont_mat_cache.has(key):
		return _cont_mat_cache[key]
	var ext_mat := StandardMaterial3D.new()
	ext_mat.albedo_color = base_col
	ext_mat.albedo_texture = TEX_CONT_DETAIL
	ext_mat.normal_enabled = true
	ext_mat.normal_texture = TEX_CONT_NORMAL
	ext_mat.normal_scale = 1.65
	ext_mat.uv1_scale = Vector3(2.2, 1.0, 1.0)
	ext_mat.metallic = 0.28
	ext_mat.roughness = 0.44

	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = base_col.darkened(0.24)
	trim_mat.metallic = 0.34
	trim_mat.roughness = 0.42

	var int_mat := StandardMaterial3D.new()
	int_mat.albedo_color = base_col.darkened(0.64)
	int_mat.albedo_texture = TEX_CONT_DETAIL
	int_mat.roughness = 0.72
	int_mat.metallic = 0.20

	var arr: Array[StandardMaterial3D] = [ext_mat, trim_mat, int_mat]
	_cont_mat_cache[key] = arr
	return arr


func _append_box_to_st(st: SurfaceTool, xf: Transform3D, sz: Vector3) -> void:
	var hx := sz.x * 0.5
	var hy := sz.y * 0.5
	var hz := sz.z * 0.5
	var corners := [
		Vector3(-hx, -hy, -hz), Vector3(hx, -hy, -hz), Vector3(hx, hy, -hz), Vector3(-hx, hy, -hz),
		Vector3(-hx, -hy, hz), Vector3(hx, -hy, hz), Vector3(hx, hy, hz), Vector3(-hx, hy, hz),
	]
	var faces := [
		[4, 5, 6, 7, Vector3(0, 0, 1)],
		[1, 0, 3, 2, Vector3(0, 0, -1)],
		[5, 1, 2, 6, Vector3(1, 0, 0)],
		[0, 4, 7, 3, Vector3(-1, 0, 0)],
		[3, 2, 6, 7, Vector3(0, 1, 0)],
		[0, 1, 5, 4, Vector3(0, -1, 0)],
	]
	var b_rot := xf.basis.orthonormalized()
	for fc in faces:
		var a := xf * (corners[fc[0]] as Vector3)
		var b := xf * (corners[fc[1]] as Vector3)
		var c := xf * (corners[fc[2]] as Vector3)
		var d := xf * (corners[fc[3]] as Vector3)
		var n := (b_rot * (fc[4] as Vector3)).normalized()
		_quad_uv(st, d, c, b, a, n, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))


func _add_shipping_container(col_body: StaticBody3D, pos: Vector3, yaw: float, sz: Vector3, base_col: Color, is_tunnel: bool) -> void:
	var root := Node3D.new()
	root.name = "DesertContainerTunnel" if is_tunnel else "DesertContainer"
	root.position = pos
	root.rotation.y = yaw
	add_child(root)

	var mats := _get_container_mats(base_col)
	var ext_mat := mats[0]
	var trim_mat := mats[1]
	var int_mat := mats[2]

	var st_ext := SurfaceTool.new()
	st_ext.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_trim := SurfaceTool.new()
	st_trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_int := SurfaceTool.new()
	st_int.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_steel := SurfaceTool.new()
	st_steel.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_dark := SurfaceTool.new()
	st_dark.begin(Mesh.PRIMITIVE_TRIANGLES)

	var hw := sz.x * 0.5
	var hh := sz.y
	var hl := sz.z * 0.5

	if is_tunnel:
		var wall_t := 0.58
		var roof_t := 0.58
		for s: float in [-1.0, 1.0]:
			var wx: float = s * (hw - wall_t * 0.5)
			_append_box_to_st(st_ext, Transform3D(Basis(), Vector3(wx, hh * 0.5, 0.0)), Vector3(wall_t, hh, sz.z))
			_append_box_to_st(st_int, Transform3D(Basis(), Vector3(s * (hw - wall_t - 0.03), hh * 0.5, 0.0)), Vector3(0.08, hh - 0.5, sz.z - 0.4))
			_add_box_col(col_body, pos, yaw, Vector3(s * (hw - wall_t + 0.55), hh * 0.5, 0.0), Vector3(1.10, hh, sz.z))
			_append_box_to_st(st_trim, Transform3D(Basis(), Vector3(wx, hh - 0.26, 0.0)), Vector3(wall_t + 0.16, 0.52, sz.z + 0.2))
			_append_box_to_st(st_trim, Transform3D(Basis(), Vector3(wx, 0.24, 0.0)), Vector3(wall_t + 0.16, 0.48, sz.z + 0.2))
			for ez in [-1.0, 1.0]:
				_append_box_to_st(st_trim, Transform3D(Basis(), Vector3(wx, hh * 0.5, ez * (hl - 0.35))), Vector3(wall_t + 0.22, hh, 0.72))

		_append_box_to_st(st_ext, Transform3D(Basis(), Vector3(0.0, hh - roof_t * 0.5, 0.0)), Vector3(sz.x, roof_t, sz.z))
		_add_box_col(col_body, pos, yaw, Vector3(0.0, hh - roof_t * 0.5, 0.0), Vector3(sz.x, roof_t, sz.z))
		_append_box_to_st(st_int, Transform3D(Basis(), Vector3(0.0, hh - roof_t - 0.04, 0.0)), Vector3(sz.x - wall_t * 2.0, 0.10, sz.z - 0.2))
		for ez in [-1.0, 1.0]:
			_append_box_to_st(st_trim, Transform3D(Basis(), Vector3(0.0, hh - 0.30, ez * (hl - 0.35))), Vector3(sz.x + 0.24, 0.65, 0.75))

		_append_box_to_st(st_dark, Transform3D(Basis(), Vector3(0.0, 0.03, 0.0)), Vector3(sz.x - wall_t * 2.0, 0.06, sz.z + 0.6))

		for ez in [-1.0, 1.0]:
			for sx in [-1.0, 1.0]:
				var d_xf := Transform3D(Basis(Vector3.UP, 1.68 if (sx * ez) < 0.0 else -1.68), Vector3(sx * (hw - 0.18), hh * 0.5, ez * hl))
				var door_w := hw * 0.90
				var door_off := Vector3(-sx * door_w * 0.5, 0.0, 0.0)
				_append_box_to_st(st_trim, d_xf * Transform3D(Basis(), door_off), Vector3(door_w, hh - 0.6, 0.32))
				_append_box_to_st(st_steel, d_xf * Transform3D(Basis(), door_off + Vector3(0.0, 0.0, ez * 0.20)), Vector3(0.24, hh - 1.0, 0.10))
				_append_box_to_st(st_steel, d_xf * Transform3D(Basis(), Vector3(-sx * door_w * 0.72, 0.0, ez * 0.20)), Vector3(0.18, hh - 0.9, 0.12))

		_obstacle_boxes.append({"pos": pos, "yaw": yaw, "hx": hw + 2.5, "hz": hl + 2.5})
	else:
		_append_box_to_st(st_ext, Transform3D(Basis(), Vector3(0.0, hh * 0.5, 0.0)), sz)
		_add_box_col(col_body, pos, yaw, Vector3(0.0, hh * 0.5, 0.0), sz)
		for sx in [-1.0, 1.0]:
			_append_box_to_st(st_trim, Transform3D(Basis(), Vector3(sx * (hw - 0.28), hh - 0.26, 0.0)), Vector3(0.62, 0.56, sz.z + 0.18))
			_append_box_to_st(st_trim, Transform3D(Basis(), Vector3(sx * (hw - 0.28), 0.24, 0.0)), Vector3(0.62, 0.50, sz.z + 0.18))
			for ez in [-1.0, 1.0]:
				_append_box_to_st(st_trim, Transform3D(Basis(), Vector3(sx * (hw - 0.28), hh * 0.5, ez * (hl - 0.32))), Vector3(0.66, hh + 0.08, 0.68))
		for ez in [-1.0, 1.0]:
			_append_box_to_st(st_trim, Transform3D(Basis(), Vector3(0.0, hh - 0.26, ez * (hl - 0.32))), Vector3(sz.x + 0.18, 0.56, 0.68))
			_append_box_to_st(st_trim, Transform3D(Basis(), Vector3(0.0, 0.24, ez * (hl - 0.32))), Vector3(sz.x + 0.18, 0.50, 0.68))
			_append_box_to_st(st_dark, Transform3D(Basis(), Vector3(0.0, hh * 0.5, ez * (hl + 0.06))), Vector3(0.22, hh - 0.8, 0.12))
			for bar_x in [-1.6, -0.8, 0.8, 1.6]:
				_append_box_to_st(st_steel, Transform3D(Basis(), Vector3(bar_x, hh * 0.5, ez * (hl + 0.12))), Vector3(0.20, hh - 1.0, 0.16))

		_obstacle_boxes.append({"pos": pos, "yaw": yaw, "hx": hw + 2.5, "hz": hl + 2.5})

	var ext_mi := MeshInstance3D.new()
	ext_mi.mesh = st_ext.commit()
	ext_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	ext_mi.material_override = ext_mat
	root.add_child(ext_mi)

	var non_ext_sts: Array = [[st_trim, trim_mat], [st_int, int_mat], [st_steel, _trim_steel_mat], [st_dark, _dark_steel_mat]]
	for pair in non_ext_sts:
		var m := (pair[0] as SurfaceTool).commit()
		if m != null and m.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.mesh = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.material_override = pair[1]
			root.add_child(mi)


func _build_wooden_crates_and_ramps(col_body: StaticBody3D) -> void:
	var c_sz := 4.0
	var crate_xforms: Array[Transform3D] = []
	# 1. Center-left crate pyramid (-15, 0, 5)
	_add_crate_stack(col_body, Vector3(-16.0, 0.0, 6.0), [
		Vector3(0.0, 0.0, 0.0), Vector3(c_sz, 0.0, 0.0), Vector3(-c_sz, 0.0, 0.0),
		Vector3(0.0, 0.0, c_sz), Vector3(c_sz * 0.5, c_sz, 0.0), Vector3(-c_sz * 0.5, c_sz, 0.0),
		Vector3(0.0, c_sz * 2.0, 0.0),
	], c_sz, crate_xforms)
	# 2. Left crate pyramid beside ramp (-54, 0, -14)
	_add_crate_stack(col_body, Vector3(-54.0, 0.0, -14.0), [
		Vector3(0.0, 0.0, 0.0), Vector3(c_sz, 0.0, 0.0), Vector3(0.0, 0.0, c_sz),
		Vector3(0.0, c_sz, 0.0), Vector3(c_sz * 0.5, c_sz, c_sz * 0.5),
		Vector3(0.0, c_sz * 2.0, 0.0),
	], c_sz, crate_xforms)
	# 3. Upper-mid crate stack (8, 0, -34)
	_add_crate_stack(col_body, Vector3(8.0, 0.0, -34.0), [
		Vector3(0.0, 0.0, 0.0), Vector3(c_sz, 0.0, 0.0), Vector3(0.0, 0.0, -c_sz),
		Vector3(0.0, c_sz, 0.0),
	], c_sz, crate_xforms)
	var cmesh := BoxMesh.new()
	cmesh.size = Vector3.ONE * c_sz
	_batch(self, "WoodenCrateStacks", cmesh, _crate_mat, crate_xforms, true)

	# Climbable wooden ramps (smooth ConvexPolygonShape3D wedge + slatted wood plank deck)
	_add_wood_ramp(col_body, Vector3(-42.0, 0.0, -26.0), 0.08, Vector3(9.0, 3.4, 15.0))
	_add_wood_ramp(col_body, Vector3(22.0, 0.0, -28.0), 0.0, Vector3(9.0, 3.4, 15.0))


func _add_crate_stack(col_body: StaticBody3D, origin: Vector3, offsets: Array, c_sz: float, crate_xforms: Array[Transform3D]) -> void:
	for off in offsets:
		var voff: Vector3 = off
		var p := origin + Vector3(voff.x, voff.y + c_sz * 0.5, voff.z)
		crate_xforms.append(Transform3D(Basis(), p))
		_add_box_col(col_body, Vector3.ZERO, 0.0, p, Vector3.ONE * c_sz)
	_obstacle_boxes.append({"pos": origin, "yaw": 0.0, "hx": c_sz * 2.1, "hz": c_sz * 2.1})


func _add_wood_ramp(col_body: StaticBody3D, pos: Vector3, yaw: float, sz: Vector3) -> void:
	var hw := sz.x * 0.5
	var h := sz.y
	var hl := sz.z * 0.5
	var pts := PackedVector3Array([
		Vector3(-hw, 0.04, hl), Vector3(hw, 0.04, hl), Vector3(-hw, 0.04, -hl), Vector3(hw, 0.04, -hl),
		Vector3(-hw, h, -hl * 0.72), Vector3(hw, h, -hl * 0.72),
	])
	var col := CollisionShape3D.new()
	var hull := ConvexPolygonShape3D.new()
	hull.points = pts
	col.shape = hull
	col.position = pos
	col.rotation.y = yaw
	col_body.add_child(col)

	var rnode := Node3D.new()
	rnode.name = "WoodRamp"
	rnode.position = pos
	rnode.rotation.y = yaw
	add_child(rnode)

	# Wedge visual using SurfaceTool with crisp timber planks
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Top slope quad: pts[4], pts[5], pts[1], pts[0]
	var slope_n := Vector3(0.0, hl * 1.72, h).normalized()
	_quad_uv(st, pts[4], pts[5], pts[1], pts[0], slope_n, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	# Back slope quad: pts[3], pts[2], pts[4], pts[5]
	var back_n := Vector3(0.0, hl * 0.28, -h).normalized()
	_quad_uv(st, pts[3], pts[2], pts[4], pts[5], back_n, Vector2(0, 0), Vector2(1, 0), Vector2(1, 0.3), Vector2(0, 0.3))
	# Left & Right side faces (CW from outside so solid!)
	st.set_normal(Vector3(-1, 0, 0)); st.set_uv(Vector2(0, 1)); st.add_vertex(pts[0])
	st.set_normal(Vector3(-1, 0, 0)); st.set_uv(Vector2(1, 1)); st.add_vertex(pts[2])
	st.set_normal(Vector3(-1, 0, 0)); st.set_uv(Vector2(0.85, 0)); st.add_vertex(pts[4])
	st.set_normal(Vector3(1, 0, 0)); st.set_uv(Vector2(0, 1)); st.add_vertex(pts[1])
	st.set_normal(Vector3(1, 0, 0)); st.set_uv(Vector2(0.85, 0)); st.add_vertex(pts[5])
	st.set_normal(Vector3(1, 0, 0)); st.set_uv(Vector2(1, 1)); st.add_vertex(pts[3])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mi.material_override = _ramp_mat
	rnode.add_child(mi)

	# Clean solid timber side cheeks extruded inside wedge (CW outward faces)
	var cheek_mat := StandardMaterial3D.new()
	cheek_mat.albedo_color = Color("#6e4928")
	cheek_mat.roughness = 0.86
	for sx: float in [-1.0, 1.0]:
		var cst := SurfaceTool.new()
		cst.begin(Mesh.PRIMITIVE_TRIANGLES)
		var x_in: float = sx * (hw - 0.34)
		var x_out: float = sx * (hw + 0.08)
		var t_front := Vector3(x_out, 0.04, hl)
		var t_top := Vector3(x_out, h + 0.16, -hl * 0.72)
		var t_back := Vector3(x_out, 0.04, -hl)
		var i_front := Vector3(x_in, 0.04, hl)
		var i_top := Vector3(x_in, h + 0.16, -hl * 0.72)
		var i_back := Vector3(x_in, 0.04, -hl)
		if sx > 0.0:
			_quad_uv(cst, i_top, t_top, t_front, i_front, Vector3(0.0, 1.0, 0.25), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
			_quad_uv(cst, t_top, i_top, i_back, t_back, Vector3(0.0, 0.5, -1.0), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
			cst.set_normal(Vector3(1, 0, 0)); cst.add_vertex(t_front); cst.add_vertex(t_top); cst.add_vertex(t_back)
		else:
			_quad_uv(cst, t_top, i_top, i_front, t_front, Vector3(0.0, 1.0, 0.25), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
			_quad_uv(cst, i_top, t_top, t_back, i_back, Vector3(0.0, 0.5, -1.0), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
			cst.set_normal(Vector3(-1, 0, 0)); cst.add_vertex(t_front); cst.add_vertex(t_back); cst.add_vertex(t_top)
		var cmi := MeshInstance3D.new()
		cmi.mesh = cst.commit()
		cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cmi.material_override = cheek_mat
		rnode.add_child(cmi)

	_obstacle_boxes.append({"pos": pos, "yaw": yaw, "hx": hw + 2.0, "hz": hl + 2.0})


func _build_barrels(col_body: StaticBody3D) -> void:
	var red_drum := StandardMaterial3D.new()
	red_drum.albedo_color = Color("#d43a2e")
	red_drum.roughness = 0.44
	red_drum.metallic = 0.25

	var blue_drum := StandardMaterial3D.new()
	blue_drum.albedo_color = Color("#246ea8")
	blue_drum.roughness = 0.44
	blue_drum.metallic = 0.25

	var drum_mesh := CylinderMesh.new()
	drum_mesh.top_radius = 0.88
	drum_mesh.bottom_radius = 0.90
	drum_mesh.height = 2.55
	drum_mesh.radial_segments = 12

	var band_mesh := CylinderMesh.new()
	band_mesh.top_radius = 0.92
	band_mesh.bottom_radius = 0.92
	band_mesh.height = 0.48
	band_mesh.radial_segments = 12

	var red_xforms: Array[Transform3D] = []
	var blue_xforms: Array[Transform3D] = []
	var band_xforms: Array[Transform3D] = []
	var specs := [
		{"pos": Vector3(46.0, 0.0, 14.0), "blue": false},
		{"pos": Vector3(48.2, 0.0, 15.8), "blue": true},
		{"pos": Vector3(-11.0, 0.0, -8.5), "blue": true},
		{"pos": Vector3(-9.0, 0.0, -10.5), "blue": false},
		{"pos": Vector3(-76.0, 0.0, 44.0), "blue": false},
		{"pos": Vector3(-86.0, 0.0, 74.0), "blue": true},
	]
	for sp in specs:
		var bp: Vector3 = sp["pos"]
		var xf := Transform3D(Basis(), bp + Vector3(0.0, 1.27, 0.0))
		if bool(sp["blue"]):
			blue_xforms.append(xf)
		else:
			red_xforms.append(xf)
		band_xforms.append(xf)

		var col := CollisionShape3D.new()
		var csh := CylinderShape3D.new()
		csh.radius = 0.95
		csh.height = 2.6
		col.shape = csh
		col.position = bp + Vector3(0.0, 1.3, 0.0)
		col_body.add_child(col)
		_obstacle_boxes.append({"pos": bp, "yaw": 0.0, "hx": 2.2, "hz": 2.2})
	_batch(self, "RedBarrels", drum_mesh, red_drum, red_xforms, false)
	_batch(self, "BlueBarrels", drum_mesh, blue_drum, blue_xforms, false)
	_batch(self, "BarrelBands", band_mesh, _white_barrier_mat, band_xforms, false)


func _build_hazard_pits(arena) -> void:
	var pit_defs: Array[Dictionary] = [
		{"pos": Vector3(8.0, 0.0, 38.0), "radius": 9.5},
		{"pos": Vector3(-66.0, 0.0, -40.0), "radius": 8.4},
		{"pos": Vector3(4.0, 0.0, -56.0), "radius": 8.4},
		{"pos": Vector3(78.0, 0.0, -18.0), "radius": 8.4},
	]
	_pit_specs = pit_defs

	var vortex_mat := ShaderMaterial.new()
	vortex_mat.shader = VORTEX_SHADER

	var chevron_mat := StandardMaterial3D.new()
	chevron_mat.albedo_texture = TEX_CHEVRON
	chevron_mat.roughness = 0.65
	chevron_mat.metallic = 0.06
	chevron_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	for pd in pit_defs:
		var pos: Vector3 = pd["pos"]
		var rad: float = float(pd["radius"])
		var area := Area3D.new()
		area.position = pos
		area.collision_layer = 0
		area.collision_mask = 2
		arena.pits_root.add_child(area)

		var disc := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = rad
		cm.bottom_radius = rad
		cm.height = 0.08
		cm.radial_segments = 28
		disc.mesh = cm
		disc.position = Vector3(0.0, 0.05, 0.0)
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		disc.material_override = vortex_mat
		area.add_child(disc)

		# Flat annular chevron hazard collar around the vortex
		var collar := MeshInstance3D.new()
		collar.mesh = _build_annulus_mesh(rad - 0.35, rad + 2.35, 36, 0.14)
		collar.position = Vector3(0.0, 0.07, 0.0)
		collar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		collar.material_override = chevron_mat
		area.add_child(collar)

		arena.pits.append({
			"node": area,
			"pos": pos,
			"radius": rad,
			"ttl": -1.0,
			"ring": collar,
			"disc": disc,
			"owner_id": -1,
			"owner_roster": -1,
			"is_trap": false,
		})


func _build_annulus_mesh(r_in: float, r_out: float, segs: int, lip_h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		var u0 := float(i) / float(segs)
		var u1 := float(i + 1) / float(segs)
		var a0 := u0 * TAU
		var a1 := u1 * TAU
		var c0 := cos(a0)
		var s0 := sin(a0)
		var c1 := cos(a1)
		var s1 := sin(a1)
		var p_in0 := Vector3(c0 * r_in, lip_h, s0 * r_in)
		var p_in1 := Vector3(c1 * r_in, lip_h, s1 * r_in)
		var p_out0 := Vector3(c0 * r_out, 0.0, s0 * r_out)
		var p_out1 := Vector3(c1 * r_out, 0.0, s1 * r_out)
		_quad_uv(st, p_in0, p_in1, p_out1, p_out0, Vector3.UP, Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, 1.0), Vector2(u0, 1.0))
	return st.commit()


func _build_exterior_dunes(_sand_mat: ShaderMaterial) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var radial_steps := 10
	var segs := 36
	var r_inner := 136.0
	var r_outer := 465.0
	var c_low := Color("#a87645")
	var c_high := Color("#cca06b")
	for ri in radial_steps:
		var t0 := float(ri) / float(radial_steps)
		var t1 := float(ri + 1) / float(radial_steps)
		var rad0 := lerpf(r_inner, r_outer, t0)
		var rad1 := lerpf(r_inner, r_outer, t1)
		for s in segs:
			var a0 := float(s) / float(segs) * TAU
			var a1 := float(s + 1) / float(segs) * TAU
			var p00 := _dune_pt(rad0, a0, t0)
			var p10 := _dune_pt(rad0, a1, t0)
			var p01 := _dune_pt(rad1, a0, t1)
			var p11 := _dune_pt(rad1, a1, t1)
			var k00 := c_low.lerp(c_high, clampf(p00.y / 14.0, 0.0, 1.0))
			var k10 := c_low.lerp(c_high, clampf(p10.y / 14.0, 0.0, 1.0))
			var k01 := c_low.lerp(c_high, clampf(p01.y / 14.0, 0.0, 1.0))
			var k11 := c_low.lerp(c_high, clampf(p11.y / 14.0, 0.0, 1.0))
			st.set_color(k00); st.add_vertex(p00)
			st.set_color(k11); st.add_vertex(p11)
			st.set_color(k10); st.add_vertex(p10)
			st.set_color(k00); st.add_vertex(p00)
			st.set_color(k01); st.add_vertex(p01)
			st.set_color(k11); st.add_vertex(p11)
	st.generate_normals()
	var dmi := MeshInstance3D.new()
	dmi.name = "OuterRollingDunes"
	dmi.mesh = st.commit()
	dmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dune_mat := StandardMaterial3D.new()
	dune_mat.vertex_color_use_as_albedo = true
	dune_mat.roughness = 0.92
	dune_mat.metallic = 0.0
	dune_mat.metallic_specular = 0.18
	dmi.material_override = dune_mat
	add_child(dmi)


func _dune_pt(rad: float, ang: float, frac: float) -> Vector3:
	# Slightly oval around the rectangular compound so corners clear cleanly
	var px := cos(ang) * rad * 1.12
	var pz := sin(ang) * rad * 0.88
	var fade := smoothstep(0.02, 0.36, frac)
	var dune_h := (
		8.5 * (sin(px * 0.022 + cos(pz * 0.018) * 1.6) * 0.5 + 0.5)
		+ 6.2 * (cos(pz * 0.030 - px * 0.014) * 0.5 + 0.5)
		+ 4.0 * sin(ang * 5.0 + frac * 4.5)
	) * fade
	return Vector3(px, maxf(0.0, dune_h - 1.2) * fade, pz)


func _build_distant_mesas_and_flora() -> void:
	# Textured sedimentary canyon sandstone material
	var mesa_mat := StandardMaterial3D.new()
	mesa_mat.albedo_texture = TEX_MESA_ROCK
	mesa_mat.normal_enabled = false
	mesa_mat.uv1_scale = Vector3(1.5, 1.2, 1.0)
	mesa_mat.vertex_color_use_as_albedo = true
	mesa_mat.roughness = 0.94
	mesa_mat.metallic = 0.02
	mesa_mat.metallic_specular = 0.14

	var mesa_specs := [
		{"pos": Vector3(-180.0, 0.0, -158.0), "rx": 68.0, "rz": 44.0, "h": 46.0, "yaw": 0.25},
		{"pos": Vector3(-42.0, 0.0, -182.0), "rx": 54.0, "rz": 36.0, "h": 38.0, "yaw": -0.18},
		{"pos": Vector3(156.0, 0.0, -162.0), "rx": 74.0, "rz": 50.0, "h": 50.0, "yaw": -0.35},
		{"pos": Vector3(88.0, 0.0, -196.0), "rx": 46.0, "rz": 32.0, "h": 34.0, "yaw": 0.48},
		{"pos": Vector3(-218.0, 0.0, 12.0), "rx": 58.0, "rz": 50.0, "h": 42.0, "yaw": 0.62},
		{"pos": Vector3(220.0, 0.0, 22.0), "rx": 60.0, "rz": 52.0, "h": 44.0, "yaw": -0.52},
		{"pos": Vector3(-146.0, 0.0, 178.0), "rx": 58.0, "rz": 38.0, "h": 34.0, "yaw": -0.22},
		{"pos": Vector3(22.0, 0.0, 198.0), "rx": 72.0, "rz": 42.0, "h": 36.0, "yaw": 0.12},
	]
	for ms in mesa_specs:
		var mi := MeshInstance3D.new()
		mi.mesh = _build_stepped_mesa(float(ms["rx"]), float(ms["rz"]), float(ms["h"]))
		mi.position = ms["pos"]
		mi.rotation.y = float(ms["yaw"])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.material_override = mesa_mat
		add_child(mi)

	# Continuous 360-degree distant canyon horizon range & valley silhouettes
	var rim := MeshInstance3D.new()
	rim.name = "DistantCanyonRim"
	rim.mesh = _build_canyon_horizon_rim()
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rim.material_override = mesa_mat
	add_child(rim)

	# Roadside Desert Boulders + Dry Scrub Bushes + Wooden Utility Poles outside highway
	var boulder_mat := StandardMaterial3D.new()
	boulder_mat.albedo_texture = TEX_MESA_ROCK
	boulder_mat.normal_enabled = false
	boulder_mat.albedo_color = Color("#d8a07a")
	boulder_mat.roughness = 0.92
	var b_mesh := SphereMesh.new()
	b_mesh.radius = 2.6
	b_mesh.height = 3.4
	b_mesh.radial_segments = 7
	b_mesh.rings = 3
	var boulder_xforms: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 4077
	for bi in 42:
		var ang := float(bi) / 42.0 * TAU + rng.randf_range(-0.06, 0.06)
		var rr := rng.randf_range(138.0, 215.0)
		var bx := cos(ang) * rr * 1.15
		var bz := sin(ang) * rr * 0.88
		var sc := Vector3(rng.randf_range(0.7, 2.2), rng.randf_range(0.55, 1.35), rng.randf_range(0.7, 2.1))
		boulder_xforms.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(sc), Vector3(bx, 0.65, bz)))
	_batch(self, "DesertBoulders", b_mesh, boulder_mat, boulder_xforms, false)

	var scrub_mat := StandardMaterial3D.new()
	scrub_mat.albedo_color = Color("#6f7b3a")
	scrub_mat.roughness = 0.92
	var scrub_mesh := SphereMesh.new()
	scrub_mesh.radius = 1.15
	scrub_mesh.height = 1.4
	scrub_mesh.radial_segments = 6
	scrub_mesh.rings = 2
	var scrub_xforms: Array[Transform3D] = []
	for si in 64:
		var ang := float(si) / 64.0 * TAU + rng.randf_range(-0.08, 0.08)
		var rr := rng.randf_range(124.0, 195.0)
		var sx := cos(ang) * rr * 1.12
		var sz := sin(ang) * rr * 0.87
		var ssc := rng.randf_range(0.75, 1.65)
		scrub_xforms.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(ssc * 1.2, ssc * 0.85, ssc)), Vector3(sx, 0.45, sz)))
	_batch(self, "DesertScrub", scrub_mesh, scrub_mat, scrub_xforms, false)

	# Weathered wooden power poles with crossarms framing the desert highway road
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color("#6f5236")
	pole_mat.roughness = 0.90
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.22
	pole_mesh.bottom_radius = 0.30
	pole_mesh.height = 14.0
	pole_mesh.radial_segments = 7
	var arm_mesh := BoxMesh.new()
	arm_mesh.size = Vector3(4.2, 0.30, 0.30)
	var pole_xforms: Array[Transform3D] = []
	var arm_xforms: Array[Transform3D] = []
	var road_pts := _octagon_pts(25.5)
	for rp_i in road_pts.size():
		var p0 := road_pts[rp_i]
		var p1 := road_pts[(rp_i + 1) % road_pts.size()]
		var dir := (p1 - p0).normalized()
		var yaw := atan2(-dir.y, dir.x)
		for f_step: float in [0.25, 0.75]:
			var gp := p0.lerp(p1, f_step)
			pole_xforms.append(Transform3D(Basis(Vector3.UP, yaw), Vector3(gp.x, 7.0, gp.y)))
			arm_xforms.append(Transform3D(Basis(Vector3.UP, yaw + PI * 0.5), Vector3(gp.x, 12.8, gp.y)))
	_batch(self, "RoadPowerPoles", pole_mesh, pole_mat, pole_xforms, false)
	_batch(self, "RoadPowerArms", arm_mesh, pole_mat, arm_xforms, false)

	# Outer Saguaro Cacti around the perimeter fence & roadside
	var cactus_mat := StandardMaterial3D.new()
	cactus_mat.albedo_color = Color("#54963c")
	cactus_mat.roughness = 0.78
	var trunk_m := CapsuleMesh.new()
	trunk_m.radius = 0.75
	trunk_m.height = 7.4
	trunk_m.radial_segments = 8
	trunk_m.rings = 2
	var arm_m := CapsuleMesh.new()
	arm_m.radius = 0.50
	arm_m.height = 3.2
	arm_m.radial_segments = 8
	arm_m.rings = 1

	var cactus_spots := [
		Vector3(-124.0, 0.0, -72.0), Vector3(-98.0, 0.0, -104.0), Vector3(-36.0, 0.0, -104.0),
		Vector3(38.0, 0.0, -106.0), Vector3(114.0, 0.0, -90.0), Vector3(132.0, 0.0, -28.0),
		Vector3(128.0, 0.0, 38.0), Vector3(106.0, 0.0, 92.0), Vector3(-130.0, 0.0, -14.0),
		Vector3(-126.0, 0.0, 26.0), Vector3(-62.0, 0.0, 102.0), Vector3(44.0, 0.0, 102.0),
		Vector3(-156.0, 0.0, -88.0), Vector3(154.0, 0.0, -74.0), Vector3(158.0, 0.0, 68.0),
	]
	var cactus_st := SurfaceTool.new()
	cactus_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	cactus_st.append_from(trunk_m, 0, Transform3D(Basis(), Vector3(0.0, 3.6, 0.0)))
	for arm_side in [-1.0, 1.0]:
		cactus_st.append_from(arm_m, 0, Transform3D(Basis(), Vector3(arm_side * 1.4, 4.4 if arm_side > 0.0 else 3.8, 0.0)))
		cactus_st.append_from(arm_m, 0, Transform3D(Basis(Vector3.FORWARD, PI * 0.5).scaled(Vector3(0.85, 0.55, 0.85)), Vector3(arm_side * 0.72, (4.4 if arm_side > 0.0 else 3.8) - 0.85, 0.0)))
	var cactus_xforms: Array[Transform3D] = []
	for idx in cactus_spots.size():
		cactus_xforms.append(Transform3D(Basis(Vector3.UP, float(idx) * 0.9), cactus_spots[idx]))
	_batch(self, "DesertCacti", cactus_st.commit(), cactus_mat, cactus_xforms, false)


func _build_canyon_horizon_rim() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 64
	var r_base := 285.0
	var r_crest := 325.0
	for s in segs:
		var u0 := float(s) / float(segs)
		var u1 := float(s + 1) / float(segs)
		var a0 := u0 * TAU
		var a1 := u1 * TAU
		var h0 := 36.0 + 20.0 * sin(a0 * 5.0 + 0.8) + 12.0 * cos(a0 * 11.0)
		var h1 := 36.0 + 20.0 * sin(a1 * 5.0 + 0.8) + 12.0 * cos(a1 * 11.0)
		var b0 := Vector3(cos(a0) * r_base * 1.15, -2.0, sin(a0) * r_base * 0.92)
		var b1 := Vector3(cos(a1) * r_base * 1.15, -2.0, sin(a1) * r_base * 0.92)
		var c0 := Vector3(cos(a0) * r_crest * 1.15, h0, sin(a0) * r_crest * 0.92)
		var c1 := Vector3(cos(a1) * r_crest * 1.15, h1, sin(a1) * r_crest * 0.92)
		st.set_color(Color("#cca184")); st.set_uv(Vector2(u0 * 14.0, 1.0)); st.add_vertex(b0)
		st.set_color(Color("#cca184")); st.set_uv(Vector2(u1 * 14.0, 1.0)); st.add_vertex(b1)
		st.set_color(Color("#e6c5aa")); st.set_uv(Vector2(u1 * 14.0, 0.0)); st.add_vertex(c1)
		st.set_color(Color("#cca184")); st.set_uv(Vector2(u0 * 14.0, 1.0)); st.add_vertex(b0)
		st.set_color(Color("#e6c5aa")); st.set_uv(Vector2(u1 * 14.0, 0.0)); st.add_vertex(c1)
		st.set_color(Color("#e6c5aa")); st.set_uv(Vector2(u0 * 14.0, 0.0)); st.add_vertex(c0)
	st.generate_normals()
	return st.commit()


func _build_stepped_mesa(rx: float, rz: float, h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tiers := [
		{"y": 0.0, "sx": 1.00, "col": Color("#cfa687")},
		{"y": h * 0.25, "sx": 0.80, "col": Color("#dcb496")},
		{"y": h * 0.65, "sx": 0.64, "col": Color("#e5c2a4")},
		{"y": h, "sx": 0.54, "col": Color("#eccfb4")},
	]
	var segs := 18
	for ti in tiers.size() - 1:
		var t0: Dictionary = tiers[ti]
		var t1: Dictionary = tiers[ti + 1]
		var v_bot := float(ti) / float(tiers.size() - 1)
		var v_top := float(ti + 1) / float(tiers.size() - 1)
		for s in segs:
			var u0_uv := float(s) / float(segs) * 4.0
			var u1_uv := float(s + 1) / float(segs) * 4.0
			var a0 := float(s) / float(segs) * TAU
			var a1 := float(s + 1) / float(segs) * TAU
			var jag0 := 1.0 + 0.16 * sin(a0 * 3.0 + float(ti)) + 0.07 * cos(a0 * 7.0)
			var jag1 := 1.0 + 0.16 * sin(a1 * 3.0 + float(ti)) + 0.07 * cos(a1 * 7.0)
			var b0 := Vector3(cos(a0) * rx * float(t0["sx"]) * jag0, float(t0["y"]), sin(a0) * rz * float(t0["sx"]) * jag0)
			var b1 := Vector3(cos(a1) * rx * float(t0["sx"]) * jag1, float(t0["y"]), sin(a1) * rz * float(t0["sx"]) * jag1)
			var u0 := Vector3(cos(a0) * rx * float(t1["sx"]) * jag0, float(t1["y"]), sin(a0) * rz * float(t1["sx"]) * jag0)
			var u1 := Vector3(cos(a1) * rx * float(t1["sx"]) * jag1, float(t1["y"]), sin(a1) * rz * float(t1["sx"]) * jag1)
			st.set_color(t0["col"]); st.set_uv(Vector2(u0_uv, v_bot)); st.add_vertex(b0)
			st.set_color(t0["col"]); st.set_uv(Vector2(u1_uv, v_bot)); st.add_vertex(b1)
			st.set_color(t1["col"]); st.set_uv(Vector2(u1_uv, v_top)); st.add_vertex(u1)
			st.set_color(t0["col"]); st.set_uv(Vector2(u0_uv, v_bot)); st.add_vertex(b0)
			st.set_color(t1["col"]); st.set_uv(Vector2(u1_uv, v_top)); st.add_vertex(u1)
			st.set_color(t1["col"]); st.set_uv(Vector2(u0_uv, v_top)); st.add_vertex(u0)
	var top_t: Dictionary = tiers[tiers.size() - 1]
	var center_top := Vector3(0.0, float(top_t["y"]), 0.0)
	for s in segs:
		var a0 := float(s) / float(segs) * TAU
		var a1 := float(s + 1) / float(segs) * TAU
		var jag0 := 1.0 + 0.16 * sin(a0 * 3.0 + float(tiers.size() - 1)) + 0.07 * cos(a0 * 7.0)
		var jag1 := 1.0 + 0.16 * sin(a1 * 3.0 + float(tiers.size() - 1)) + 0.07 * cos(a1 * 7.0)
		var p0 := Vector3(cos(a0) * rx * float(top_t["sx"]) * jag0, float(top_t["y"]), sin(a0) * rz * float(top_t["sx"]) * jag0)
		var p1 := Vector3(cos(a1) * rx * float(top_t["sx"]) * jag1, float(top_t["y"]), sin(a1) * rz * float(top_t["sx"]) * jag1)
		st.set_color(top_t["col"]); st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(center_top)
		st.set_color(top_t["col"]); st.set_uv(Vector2(cos(a0) * 0.4 + 0.5, sin(a0) * 0.4 + 0.5)); st.add_vertex(p0)
		st.set_color(top_t["col"]); st.set_uv(Vector2(cos(a1) * 0.4 + 0.5, sin(a1) * 0.4 + 0.5)); st.add_vertex(p1)
	st.generate_normals()
	return st.commit()


func _build_watchtowers() -> void:
	var wood_tower := StandardMaterial3D.new()
	wood_tower.albedo_color = Color("#8f6f4c")
	wood_tower.roughness = 0.85

	var roof_tower := StandardMaterial3D.new()
	roof_tower.albedo_color = Color("#6f6a63")
	roof_tower.roughness = 0.78

	var tower_positions := [
		Vector3(-2.0, 0.0, -96.0),
		Vector3(106.0, 0.0, -76.0),
		Vector3(114.0, 0.0, 68.0),
		Vector3(-124.0, 0.0, -64.0),
	]
	var tower_st := SurfaceTool.new()
	tower_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var leg_b := Basis.from_euler(Vector3(sz * 0.08, 0.0, -sx * 0.08))
			_append_box_to_st(tower_st, Transform3D(leg_b, Vector3(sx * 2.1, 8.0, sz * 2.1)), Vector3(0.55, 16.5, 0.55))
	for tier_y: float in [5.5, 10.8]:
		for b_side: float in [-1.0, 1.0]:
			var spread := 4.4 if tier_y < 8.0 else 4.0
			_append_box_to_st(tower_st, Transform3D(Basis(), Vector3(0.0, tier_y, b_side * (spread * 0.5))), Vector3(spread, 0.34, 0.34))
			_append_box_to_st(tower_st, Transform3D(Basis(), Vector3(b_side * (spread * 0.5), tier_y, 0.0)), Vector3(0.34, 0.34, spread))
	_append_box_to_st(tower_st, Transform3D(Basis(), Vector3(0.0, 15.8, 0.0)), Vector3(6.4, 0.55, 6.4))
	for rs in [-1.0, 1.0]:
		_append_box_to_st(tower_st, Transform3D(Basis(), Vector3(0.0, 17.6, rs * 2.95)), Vector3(6.2, 0.35, 0.35))
		_append_box_to_st(tower_st, Transform3D(Basis(), Vector3(rs * 2.95, 17.6, 0.0)), Vector3(0.35, 0.35, 6.2))
		for corner_s: float in [-1.0, 1.0]:
			_append_box_to_st(tower_st, Transform3D(Basis(), Vector3(rs * 2.95, 18.6, corner_s * 2.95)), Vector3(0.38, 4.4, 0.38))
	var rcm := CylinderMesh.new()
	rcm.top_radius = 0.4
	rcm.bottom_radius = 5.4
	rcm.height = 2.6
	rcm.radial_segments = 4
	var tower_wood_xforms: Array[Transform3D] = []
	var tower_roof_xforms: Array[Transform3D] = []
	for tp in tower_positions:
		tower_wood_xforms.append(Transform3D(Basis(), tp))
		tower_roof_xforms.append(Transform3D(Basis(Vector3.UP, PI * 0.25), tp + Vector3(0.0, 21.2, 0.0)))
	_batch(self, "DesertWatchtowers", tower_st.commit(), wood_tower, tower_wood_xforms, false)
	_batch(self, "DesertWatchtowerRoofs", rcm, roof_tower, tower_roof_xforms, false)


func _compute_open_spawns() -> Array[Vector3]:
	var spawns: Array[Vector3] = []
	var x := -86.0
	while x <= 86.0:
		var z := -64.0
		while z <= 64.0:
			if absf(x) + absf(z) <= 156.0:
				var clear := true
				for pd in _pit_specs:
					var pp: Vector3 = pd["pos"]
					if Vector2(x - pp.x, z - pp.z).length() < float(pd["radius"]) + 6.5:
						clear = false
						break
				if clear:
					for ob in _obstacle_boxes:
						var op: Vector3 = ob["pos"]
						var dx := x - op.x
						var dz := z - op.z
						var oyaw := -float(ob["yaw"])
						var lx := dx * cos(oyaw) - dz * sin(oyaw)
						var lz := dx * sin(oyaw) + dz * cos(oyaw)
						if absf(lx) < float(ob["hx"]) + 4.5 and absf(lz) < float(ob["hz"]) + 4.5:
							clear = false
							break
				if clear:
					spawns.append(Vector3(x, 0.35, z))
			z += 16.0
		x += 16.0
	return spawns


func _add_part(parent: Node3D, loc: Vector3, sz: Vector3, mat: Material, shadow: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = loc
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _add_box_col(col_body: StaticBody3D, base_pos: Vector3, yaw: float, local_pos: Vector3, sz: Vector3) -> void:
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = sz
	col.shape = sh
	var rot := Basis(Vector3.UP, yaw)
	col.position = base_pos + rot * local_pos
	col.rotation.y = yaw
	col_body.add_child(col)


func _batch(parent: Node3D, label: String, mesh: Mesh, mat: Material, xforms: Array[Transform3D], shadow: bool) -> void:
	if xforms.is_empty():
		return
	var mmi := MultiMeshInstance3D.new()
	mmi.name = label
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.material_override = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	mmi.multimesh = mm
	parent.add_child(mmi)


func _quad_uv(st: SurfaceTool, tl: Vector3, tr: Vector3, br: Vector3, bl: Vector3, nrm: Vector3, u0: Vector2, u1: Vector2, u2: Vector2, u3: Vector2) -> void:
	st.set_normal(nrm); st.set_uv(u0); st.add_vertex(tl)
	st.set_normal(nrm); st.set_uv(u1); st.add_vertex(tr)
	st.set_normal(nrm); st.set_uv(u2); st.add_vertex(br)
	st.set_normal(nrm); st.set_uv(u0); st.add_vertex(tl)
	st.set_normal(nrm); st.set_uv(u2); st.add_vertex(br)
	st.set_normal(nrm); st.set_uv(u3); st.add_vertex(bl)


func pickups() -> Array[Vector3]:
	return [
		Vector3(-42.0, 2.3, 44.0),
		Vector3(64.0, 2.3, 42.0),
		Vector3(-84.0, 2.3, 0.0),
		Vector3(88.0, 2.3, 10.0),
		Vector3(-76.0, 2.3, -58.0),
		Vector3(78.0, 2.3, -56.0),
		Vector3(16.0, 2.3, -12.0),
		Vector3(-24.0, 2.3, -14.0),
		Vector3(34.0, 2.3, 14.0),
		Vector3(-28.0, 2.3, -40.0),
		Vector3(-42.5, 5.75, -31.5),
		Vector3(22.0, 5.75, -33.4),
	]


func _build_wind() -> void:
	# Ambient wind dust wisps animated purely in wind_streak.gdshader (zero CPU per-frame loop)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2049
	_wind_mat = ShaderMaterial.new()
	_wind_mat.shader = WIND_SHADER
	_wind_mat.set_shader_parameter("speed", 2.4)
	_wind_mat.set_shader_parameter("alpha_gain", 0.22)

	var wmesh := QuadMesh.new()
	wmesh.size = Vector2(18.0, 0.56)
	_wind_mmi = MultiMeshInstance3D.new()
	_wind_mmi.name = "DesertWindStreaks"
	_wind_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wind_mmi.material_override = _wind_mat
	var wmm := MultiMesh.new()
	wmm.transform_format = MultiMesh.TRANSFORM_3D
	wmm.use_custom_data = true
	wmm.mesh = wmesh
	wmm.instance_count = 22
	var wind_yaw := -0.52
	for i in 22:
		var pos := Vector3(rng.randf_range(-104.0, 104.0), rng.randf_range(0.55, 3.1), rng.randf_range(-74.0, 74.0))
		var sc := Vector3(rng.randf_range(0.8, 1.55), rng.randf_range(0.75, 1.3), 1.0)
		wmm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, wind_yaw).scaled(sc), pos))
		wmm.set_instance_custom_data(i, Color(rng.randf(), 0.0, 0.0, 0.0))
	_wind_mmi.multimesh = wmm
	add_child(_wind_mmi)


func check_boost_pads(_k: Node3D, _time_now: float) -> bool:
	return false


func reset() -> void:
	_boost_cooldowns.clear()


func enter(_kart: Node3D, _index: int, _initial: bool) -> void:
	pass
