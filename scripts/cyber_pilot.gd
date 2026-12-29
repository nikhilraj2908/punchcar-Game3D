extends RefCounted
## Cyber Colosseum pilot styling; keeps other arena and chassis presets intact.
const FLOOR_COLOR := preload("res://assets/pilot/materials/floor_steel_albedo.png")
const FLOOR_NORMAL := preload("res://assets/pilot/materials/floor_steel_normal.png")
const FLOOR_ROUGH := preload("res://assets/pilot/materials/floor_steel_roughness.png")
const SHADOW := preload("res://assets/pilot/materials/contact_shadow.png")
const SHADOW_SHADER := preload("res://assets/pilot/materials/cyber_contact_shadow.gdshader")
const BODY := preload("res://assets/pilot/models/CyberRaptor_Body.glb")
const WHEEL := preload("res://assets/pilot/models/CyberRaptor_OffroadWheel.glb")
const GLOVE := preload("res://assets/pilot/models/CyberRaptor_BoxingGlove.glb")
const WALL := preload("res://assets/pilot/models/CyberWallPanel.glb")
const GIFT := preload("res://assets/pilot/models/CyberMysteryCrate.glb")
const CYBER_W := 138.0
const CYBER_H := 100.0
static var cached_gift: Mesh
static var cached_wall: Mesh

static func enabled() -> bool:
	return GameConfig.arena_index == 0

static func presentation_enabled() -> bool:
	return GameConfig.arena_index >= 0 and GameConfig.arena_index < GameConfig.ARENAS.size()

static func half_w() -> float:
	return CYBER_W if enabled() else 175.0

static func half_h() -> float:
	return CYBER_H if enabled() else 120.0

static func layout(p: Vector3) -> Vector3:
	return Vector3(p.x * CYBER_W/175.0,p.y,p.z * CYBER_H/120.0) if enabled() else p

static func gift_mesh() -> Mesh:
	if cached_gift == null:
		var source := GIFT.instantiate()
		var meshes := source.find_children("*","MeshInstance3D",true,false)
		if source is MeshInstance3D:
			meshes.push_front(source)
		if not meshes.is_empty():
			cached_gift = (meshes[0] as MeshInstance3D).mesh
		source.free()
	return cached_gift

static func wall_mesh() -> Mesh:
	if cached_wall == null:
		var source := WALL.instantiate()
		var meshes := source.find_children("*","MeshInstance3D",true,false)
		if source is MeshInstance3D:
			meshes.push_front(source)
		if not meshes.is_empty():
			cached_wall = (meshes[0] as MeshInstance3D).mesh
		source.free()
	return cached_wall

static func shadow_plane() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "CyberGroundContact"
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(6.4,7.6)
	mi.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = SHADOW_SHADER
	mat.set_shader_parameter("shadow_tex",SHADOW)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	return mi

static func keep_glove_maps(dst: StandardMaterial3D, src: StandardMaterial3D) -> StandardMaterial3D:
	var m := dst.duplicate() as StandardMaterial3D
	m.albedo_texture = src.albedo_texture
	m.normal_enabled = src.normal_enabled
	m.normal_texture = src.normal_texture
	m.normal_scale = 0.65
	m.roughness_texture = src.roughness_texture
	m.roughness_texture_channel = src.roughness_texture_channel
	# Leather remains paintable; keep a satin finish, not mirror chrome.
	m.roughness = maxf(m.roughness,0.35)
	return m
