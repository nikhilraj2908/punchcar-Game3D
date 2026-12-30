extends RefCounted
## Original scene-dressing assets and material overrides for the five remaining themes.
## No collider creation or modification; imported track models and their attribution stay in place.
const PILOT := preload("res://scripts/cyber_pilot.gd")
const DETAIL := preload("res://assets/arena_upgrade/track_detail.gdshader")
const ROOT := "res://assets/arena_upgrade/"
const KEYS := ["","","glacier","volcano","skydeck","skatepark"]
const MODELS := ["","","GlacierCrystalMass","VolcanicBasaltCrags","SkydeckPanoramaPavilion","SkateSpectatorStand"]
const COLOR := [Color("#22d3ee"),Color("#facc15"),Color("#54dafa"),Color("#ff9232"),Color("#078adf"),Color("#14c3d2"),Color("#06b6d4"),Color("#06b6d4")]
static var _maps: Dictionary = {}
static var _models: Dictionary = {}
static var _crates: Dictionary = {}

static func maps(idx: int) -> Array:
	if not _maps.has(idx):
		var stem: String = ROOT + "materials/" + KEYS[idx]
		_maps[idx] = [load(stem+"_albedo.png"),load(stem+"_normal.png"),load(stem+"_roughness.png")]
	return _maps[idx]

static func set_floor(m: ShaderMaterial, idx: int) -> void:
	var t := maps(idx)
	m.set_shader_parameter("premium_surface",true)
	m.set_shader_parameter("detail_color",t[0])
	m.set_shader_parameter("detail_normal",t[1])
	m.set_shader_parameter("detail_rough",t[2])

static func pbr_track(mat: StandardMaterial3D, idx: int, tint: Color, rough: float, amount: float, tile: float=12.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader=DETAIL
	var t:=maps(idx)
	if mat.albedo_texture != null:
		m.set_shader_parameter("base_tex",mat.albedo_texture)
	else:
		m.set_shader_parameter("base_tex",t[0])
	m.set_shader_parameter("has_base",1.0 if mat.albedo_texture != null else 0.0)
	m.set_shader_parameter("base_tint",mat.albedo_color*tint)
	m.set_shader_parameter("detail_color",t[0])
	m.set_shader_parameter("detail_normal",t[1])
	m.set_shader_parameter("detail_rough",t[2])
	m.set_shader_parameter("roughness",rough)
	m.set_shader_parameter("strength",amount)
	m.set_shader_parameter("normal_strength",0.38 if idx==2 else 0.64)
	m.set_shader_parameter("tile_units",tile)
	return m

static func model_mesh(idx: int) -> Mesh:
	if not _models.has(idx):
		var p := load(ROOT+"models/"+MODELS[idx]+".glb") as PackedScene
		if p==null: return null
		var model := p.instantiate()
		var ms:=model.find_children("*","MeshInstance3D",true,false)
		if model is MeshInstance3D: ms.push_front(model)
		if not ms.is_empty(): _models[idx]=(ms[0] as MeshInstance3D).mesh
		model.free()
	return _models.get(idx)

static func batch_mesh(parent: Node3D, label: String, mesh: Mesh, transforms: Array[Transform3D], shadows: bool=false) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.name=label
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=transforms.size()
	for i in transforms.size(): mm.set_instance_transform(i,transforms[i])
	node.multimesh=mm
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

static func scenery(parent: Node3D,idx: int) -> void:
	# Stand outside existing playable geometry, even on imported tracks.
	var root:=Node3D.new()
	root.name="PremiumArenaScenery"
	parent.add_child(root)
	var rng:=RandomNumberGenerator.new()
	rng.seed=1220+idx
	var transforms:Array[Transform3D]=[]
	# theme-specific skyline silhouette. World positions intentionally well outside collision bounds.
	var extent:Vector2=Vector2(205,157)
	var count:int=5
	var scale_range:=Vector2(.82,1.15)
	if idx==2:
		extent=Vector2(238,192)
		count=7
		scale_range=Vector2(1.3,2.05)
	elif idx==3:
		extent=Vector2(214,182)
		count=6
		scale_range=Vector2(1.2,1.85)
	elif idx==4:
		extent=Vector2(220,168)
		count=4
		scale_range=Vector2(1.0,1.55)
	elif idx==5:
		extent=Vector2(196,164)
		count=4
		scale_range=Vector2(1.05,1.30)
	for side in 4:
		var along:=side<2
		var sign_dir:float=-1.0 if side%2==0 else 1.0
		var span:=extent.x if along else extent.y
		for i in count:
			var u:=(-.84+1.68*(i+.5)/count)*span
			var yaw:float=0.0 if side==0 else (PI if side==1 else (PI/2.0 if side==2 else -PI/2.0))
			var y:float=-3.0 if idx==1 else (-7.0 if idx==2 or idx==3 else -1.0)
			# Put formations at slight staggered depths to avoid uniform rows.
			var d:=rng.randf_range(0.0,11.0)
			var p:=Vector3(u,y,sign_dir*(extent.y+d)) if along else Vector3(sign_dir*(extent.x+d),y,u)
			var f:=rng.randf_range(scale_range.x,scale_range.y)
			var b:=Basis(Vector3.UP,yaw + (rng.randf_range(-.38,.38) if idx in [2,3] else 0.0)).scaled(Vector3.ONE*f)
			transforms.append(Transform3D(b,p))
	var mesh:=model_mesh(idx)
	if mesh!=null: batch_mesh(root,MODELS[idx]+"Modules",mesh,transforms)
	# Original race signage, intentionally beyond walls. No imported branding is removed.
	if idx in [4,5]:
		var names:=["","","","","SKY DECK  /  AIR RACE","SKATE PARK  /  FREESTYLE"]
		for side in [-1.0,1.0]:
			var label:=Label3D.new()
			label.name="ArenaNameSign"
			label.text=names[idx]
			label.font_size=72
			label.pixel_size=.12
			label.outline_size=8
			label.modulate=Color("#e3f7ff")
			label.position=Vector3(0,13.5,side*(extent.y-8.0))
			label.rotation.y=0.0 if side<0.0 else PI
			root.add_child(label)

static func crate_mesh(idx: int) -> Mesh:
	if idx==0: return PILOT.gift_mesh()
	if not _crates.has(idx):
		var source:=PILOT.gift_mesh()
		var mesh:=source.duplicate() as ArrayMesh
		var accent:Color=COLOR[idx]
		for i in mesh.get_surface_count():
			var m:=mesh.surface_get_material(i) as StandardMaterial3D
			if m==null: continue
			var newmat:=m.duplicate() as StandardMaterial3D
			var nam:=String(m.resource_name)
			if nam in ["CrateRibbon","CrateGlow","CrateAmber"]:
				newmat.albedo_color=accent
				if newmat.emission_enabled: newmat.emission=accent
			elif nam=="CratePrimary":
				newmat.albedo_color=Color("#23394a").lerp(accent,.30)
			mesh.surface_set_material(i,newmat)
		_crates[idx]=mesh
	return _crates[idx]
