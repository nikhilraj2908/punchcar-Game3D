extends Node3D
const Art = preload("res://scripts/arena_visuals.gd")
const DECAL_SHADER := preload("res://assets/skate/skate_decal.gdshader")
const SCALE := 0.78
var doors: Array[Node3D] = []
var door_timers: Array[float] = []
var lanes: Array[Node3D] = []
var entries: Array[Dictionary] = []
var elapsed := 0.0
var _handed_off := false
var steel := Art.material(Color("#14273e"),0.42,0.45)
var fascia := Art.material(Color("#2975ac"),0.22,0.44)
var glow := Art.material(Color("#38e5ff"),0.1,0.24,1.6)
var amber := Art.material(Color("#ff920d"),0.1,0.4,.6)
var paint := Art.material(Color("#f6fcff"),0.12,0.48)

func build(arena) -> void:
	var model := (load("res://assets/skate/park.glb") as PackedScene).instantiate() as Node3D
	add_child(model)
	for part in ["SceneReferences","Colliders","LightmapCube"]:
		var unused := model.find_child(part,true,false)
		if unused: unused.free()
	var track := model.find_child("TrackModels",true,false) as Node3D
	assert(track != null,"Expected the supplied Skate Park GLB")
	# Fit the original bowl to the game's long X axis. Work from model-space vertices.
	var points := PackedVector3Array()
	var bounds := AABB()
	for mi in track.find_children("*","MeshInstance3D",true,false):
		var verts: PackedVector3Array = mi.global_transform * mi.mesh.get_faces()
		points.append_array(verts)
		for pt in verts:
			bounds = bounds.expand(pt) if bounds.has_surface() else AABB(pt,Vector3.ONE*.001)
	var offset := bounds.get_center()
	offset.y = bounds.position.y
	var rot := Basis(Vector3.UP,PI/2).scaled(Vector3.ONE*SCALE)
	var fit := Transform3D(rot,-(rot*offset))
	model.transform = fit*model.transform
	var ground := StaticBody3D.new()
	ground.name = "Bowl"
	ground.collision_mask = 2
	add_child(ground)
	_clean_skate_materials(model)
	var collision := CollisionShape3D.new()
	var mesh := ConcavePolygonShape3D.new()
	mesh.backface_collision = true
	mesh.set_faces(fit*points)
	collision.shape = mesh
	ground.add_child(collision)
	for s in [-1,1]:
		_guard(ground,Vector3(s*154,36,0),Vector3(2,88,266))
		_guard(ground,Vector3(0,36,s*129.5),Vector3(312,88,2))
	_guard(ground,Vector3(0,-1.25,0),Vector3(307,1.5,254))
	for side in [-1,1]:
		for lateral in [94,68,42,16,-10,-36]:
			var lane := Node3D.new()
			lane.name = "Gate%02d" % (lanes.size()+1)
			add_child(lane)
			lane.position = Vector3(side*134*SCALE,0,side*lateral*SCALE)
			lane.rotation.y = side*PI*.5
			lanes.append(lane)
			arena.gate_positions.append(lane.to_global(Vector3(0,.05,7)))
			arena.gate_yaws.append(lane.rotation.y)
			_frame(lane,lanes.size())
	# Keep asset credit visible in the environment.
	for s in [-1,1]:
		var label := Label3D.new()
		label.text = "Skate Park Battle Arena  /  amogusstrikesback2  /  Sketchfab  /  CC BY 4.0  /  adapted"
		label.font_size = 44
		label.pixel_size = .019
		label.position = Vector3(0,21,116*s)
		label.rotation.y = PI if s>0 else 0.0
		add_child(label)

func _guard(parent: StaticBody3D, at: Vector3, size: Vector3) -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.position = at
	col.shape = shape
	parent.add_child(col)

func _frame(lane: Node3D, number: int) -> void:
	var posts := StaticBody3D.new()
	posts.collision_mask = 2
	lane.add_child(posts)
	for s in [-1,1]:
		var foot := Vector3(s*7.5,4,0)
		_guard(posts,foot,Vector3(1.4,8,2))
		Art.box(lane,"Post",foot,Vector3(1.4,8,2),steel)
		Art.box(lane,"Runner",Vector3(s*6.72,4,0),Vector3(.22,8,2.1),glow)
		Art.box(lane,"Bumper",Vector3(s*7.5,1,0),Vector3(1.6,2,2.3),amber)
		Art.box(lane,"Stripe",Vector3(s*5.7,.045,-1.5),Vector3(.26,.07,19),paint)
		for j in 3:
			Art.box(lane,"Chevron",Vector3(s*1.65,.055,-3-3*j),Vector3(3.9,.075,.62),amber,-s*.54)
	var crown := Node3D.new()
	crown.name="Header"
	lane.add_child(crown)
	Art.box(crown,"Beam",Vector3(0,8.7,0),Vector3(16.6,2.4,2.6),steel)
	Art.box(crown,"Trim",Vector3(0,7.55,0),Vector3(16.65,.19,2.7),glow)
	for s in [-1,1]:
		var sign_label := Label3D.new()
		sign_label.text="GATE  %02d" % number
		sign_label.position = Vector3(0,8.78,1.34*s)
		sign_label.rotation.y = PI if s<0 else 0.0
		sign_label.font_size=64
		sign_label.pixel_size=.024
		sign_label.modulate=Color("#e3fcff")
		crown.add_child(sign_label)
		for j in 3:
			Art.box(crown,"Beacon",Vector3(s*(5+j),8.8,0),Vector3(.5,.94,2.7),amber).rotation.z=-s*.3
	var shutter := Node3D.new()
	lane.add_child(shutter)
	doors.append(shutter)
	door_timers.append(0.0)
	for row in 9:
		Art.box(shutter,"Slat",Vector3(0,.42+row*.84,0),Vector3(13.3,.82,.46),fascia if row%2 else steel)
	Art.box(shutter,"Sill",Vector3(0,.1,0),Vector3(13.35,.2,.54),amber)

func pickups() -> Array[Vector3]:
	var result: Array[Vector3]=[]
	for v in [Vector2(0,90),Vector2(25,100),Vector2(-25,100),Vector2(80,80),Vector2(85,-80),Vector2(35,0)]:
		for s in [-1,1]:
			result.append(Vector3(v.y*SCALE*s,2.3,-v.x*SCALE*s))
	return result

func reset() -> void:
	elapsed = 0.0
	_handed_off = false
	entries.clear()
	for i in doors.size():
		var door: Node3D = doors[i]
		door.visible = true
		door.scale.y = 1.0
		door.position.y = 0.0
		if i < door_timers.size():
			door_timers[i] = 0.0


func enter(kart: Node3D, index: int, initial: bool) -> void:
	var lane := lanes[index]
	kart.rotation = lane.rotation
	if initial:
		entries.append({"car": kart, "slot": index})
	else:
		if index >= 0 and index < door_timers.size():
			door_timers[index] = 1.65


func _clean_skate_materials(model: Node3D) -> void:
	var decal_mats: Dictionary = {}
	var track_root := model.find_child("TrackModels", true, false)
	for mi_n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := mi_n as MeshInstance3D
		if mi.mesh == null:
			continue
		var in_track: bool = track_root != null and track_root.is_ancestor_of(mi)
		if not in_track:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var is_decal_node := ("Decal" in mi.name) or ("Chalk" in mi.name) or (mi.get_parent() != null and "Decal" in mi.get_parent().name)
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s) as StandardMaterial3D
			if mat == null:
				continue
			var mname := String(mat.resource_name)
			if "Default_Material" in mname or "ShadowQuad" in mname or "shadow" in mi.name.to_lower():
				mi.visible = false
				break
			if "fence" in mname.to_lower() or "bush" in mname.to_lower() or "fern" in mname.to_lower() or "tree" in mname.to_lower():
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				mat.alpha_scissor_threshold = 0.38
				continue
			if is_decal_node or ("Graffiti" in mname) or ("DonutsDecal" in mname) or ("DriftDecal" in mname) or ("Chalk" in mname):
				var tex: Texture2D = mat.albedo_texture
				if tex == null:
					mi.visible = false
					break
				var use_key := 0.0
				if ("Graffiti" in mname) and mname != "Graffiti2":
					use_key = 1.0
				var key := "%s_%.1f" % [str(tex.get_rid().get_id()), use_key]
				var sm: ShaderMaterial
				if decal_mats.has(key):
					sm = decal_mats[key] as ShaderMaterial
				else:
					sm = ShaderMaterial.new()
					sm.shader = DECAL_SHADER
					sm.set_shader_parameter("decal_tex", tex)
					sm.set_shader_parameter("key_black", use_key)
					sm.set_shader_parameter("push_dist", 0.14 if ("Graffiti" in mname) else 0.06)
					decal_mats[key] = sm
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.set_surface_override_material(s, sm)


func _process(delta: float) -> void:
	var game := get_parent().get_parent()
	if not game or not ("camera" in game): return
	var cam: Camera3D = game.camera
	if not is_instance_valid(cam): return
	var arena := get_parent()
	var starting: bool = not arena.match_active and game.countdown_timer>0 and elapsed<3.2
	elapsed = minf(3.2,elapsed+delta) if starting else 3.2
	var lift := smoothstep(.18,1.12,elapsed)
	var drive := smoothstep(.93,2.92,elapsed)
	for i in doors.size():
		var door: Node3D = doors[i]
		var dlift := lift
		if not starting:
			var dt: float = door_timers[i] if i < door_timers.size() else 0.0
			if dt > 0.0:
				door_timers[i] = maxf(0.0, dt - delta)
				dlift = smoothstep(0.0, 0.28, 1.65 - door_timers[i]) if door_timers[i] > 0.4 else smoothstep(0.0, 0.4, door_timers[i])
			else:
				dlift = 0.0
		door.visible = dlift < 0.999
		door.scale.y = maxf(0.001, 1.0 - dlift)
		door.position.y = 7.57 * dlift
	for entry in entries:
		var k = entry.car
		if not is_instance_valid(k): continue
		var lane := lanes[entry.slot]
		k.global_position = lane.to_global(Vector3(0,.05,lerpf(7,-15,drive)))
		if k==game.player_kart and elapsed<2.25:
			var eye := lane.to_global(Vector3(6,4.5,-23))
			cam.look_at_from_position(eye,lane.to_global(Vector3(0,3.5,-drive*12)),Vector3.UP)
			game._camera_initialized=false
	if elapsed >= 2.25 and not _handed_off:
		_handed_off = true
		game._camera_initialized = true
	if elapsed>=3.2: entries.clear()
	if not is_instance_valid(game.player_kart): return
	for lane in lanes:
		var a := lane.to_local(cam.global_position)
		var b := lane.to_local(game.player_kart.global_position)+Vector3.UP*1.5
		lane.get_node("Header").visible = elapsed<2.25 or AABB(Vector3(-8.5,7.3,-1.6),Vector3(17,3,3.2)).intersects_segment(a,b)==null
