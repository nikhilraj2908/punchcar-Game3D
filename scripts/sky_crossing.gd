extends Node3D
## One twin-level crossing. Local Z is the elevated lane, X the tunnel.
const Art := preload("res://scripts/arena_visuals.gd")
const HALF := 13.0
const RUN := 46.0
const HEIGHT := 9.0
var pieces: Array[Node3D] = []
var bounds: Array[AABB] = []
var concrete := Art.material(Color("#d2dce2"),.05,.73)
var blue := Art.material(Color("#1271ba"),.16,.42)
var stripe := Art.material(Color("#ff8612"),.1,.48)
var led := Art.material(Color("#42e5ff"),.15,.25,1.3)
var shadow := Art.material(Color("#253f58"),.32,.49)

func _ready() -> void:
	var deck := StaticBody3D.new()
	deck.name = "TunnelRoof"
	add_child(deck)
	deck.collision_mask = 2
	var shape := BoxShape3D.new()
	shape.size = Vector3(26,1.2,28)
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = 8.4
	deck.add_child(col)
	Art.box(deck,"Road",col.position,shape.size,concrete)
	pieces.append(deck)
	bounds.append(AABB(Vector3(-13,7.65,-14),Vector3(26,1.8,28)))
	for s in [-1.0,1.0]:
		_ramp(float(s))
		Art.box(deck,"Portal",Vector3(s*13,8.35,0),Vector3(.35,1.2,28),blue)
		Art.box(deck,"Lintel",Vector3(s*13.22,8,0),Vector3(.12,.26,25),led)
		Art.box(deck,"Lane",Vector3(s*11.8,9.035,0),Vector3(.7,.06,28),stripe)
		for j in 5:
			Art.box(deck,"CeilingLight",Vector3(j*5-10,7.73,s*8),Vector3(3.7,.12,.55),led)
	for j in 5:
		Art.box(deck,"Divider",Vector3(0,9.04,j*5-10),Vector3(.32,.06,2.8),blue)

func _ramp(s: float) -> void:
	var ramp := StaticBody3D.new()
	ramp.name = "Approach"
	ramp.rotation.y = 0 if s>0 else PI
	add_child(ramp)
	ramp.collision_mask = 2
	# Close the sides so a kart cannot wedge itself underneath a slope.
	var pts := PackedVector3Array()
	for x in [-HALF,HALF]:
		pts.append(Vector3(x,-.35,14))
		pts.append(Vector3(x,HEIGHT,14))
		pts.append(Vector3(x,-.35,60+RUN*.35/HEIGHT))
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	var col := CollisionShape3D.new()
	col.shape = shape
	ramp.add_child(col)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in [0,1,2,3,5,4,0,3,4,0,4,1,1,4,5,1,5,2,0,2,5,0,5,3]:
		st.add_vertex(pts[i])
	st.generate_normals()
	var slab := MeshInstance3D.new()
	slab.mesh = st.commit()
	slab.material_override = blue
	ramp.add_child(slab)
	var slope := Node3D.new()
	slope.position = Vector3(0,4.5,37)
	slope.rotation.x = atan2(HEIGHT,RUN)
	ramp.add_child(slope)
	var length := Vector2(HEIGHT,RUN).length()
	Art.box(slope,"RampSurface",Vector3(0,-.09,0),Vector3(26.08,.22,length),concrete)
	for x in [-1,1]:
		Art.box(slope,"RacingLine",Vector3(x*11.8,.06,0),Vector3(.7,.06,length),stripe)
		Art.box(slope,"EdgeLight",Vector3(x*13,-.3,0),Vector3(.32,.36,length),led)
		for j in 3:
			Art.box(slope,"Arrows",Vector3(x*3,.055,8+4*j),Vector3(7,.05,1.4),stripe,-x*.46)
		Art.box(ramp,"PortalPillar",Vector3(12*x,4,14),Vector3(2,8,.55),shadow)
		Art.box(ramp,"PortalLamp",Vector3(12*x,4,13.67),Vector3(.42,7.2,.14),led)
	for j in 7:
		Art.box(ramp,"TunnelRib",Vector3(-9+j*3,3.85,13.92),Vector3(.5,7.7,.3),shadow)
	Art.box(ramp,"Guide",Vector3(0,1,13.68),Vector3(26,.32,.2),stripe)
	pieces.append(ramp)
	bounds.append(AABB(Vector3(-13,0,14 if s>0 else -60),Vector3(26,9,46)))

func _process(_delta: float) -> void:
	# Cut away only the part between the camera and the followed kart.
	var vp := get_viewport()
	var cam: Camera3D = vp.get_camera_3d() if vp else null
	var arena: Node = get_parent().get_parent() if get_parent() else null
	var match_root: Node = arena.get_parent() if arena else null
	if not cam or not match_root or not ("player_kart" in match_root):
		return
	var kart: Node3D = null
	var vc_val: Variant = match_root.get("_victory_celebration")
	var vc: Node = vc_val as Node if vc_val is Node else null
	if "match_state" in match_root and int(match_root.get("match_state")) != 0 and vc != null:
		var wk: Variant = vc.get("winner_kart")
		if wk is Node3D and is_instance_valid(wk):
			kart = wk
	if kart == null:
		var sk: Variant = match_root.get("_spectate_kart")
		if sk is Node3D and is_instance_valid(sk):
			kart = sk
	if kart == null:
		var pk: Variant = match_root.get("player_kart") 
		if pk is Node3D and is_instance_valid(pk):
			kart = pk
	if kart == null:
		for piece in pieces:
			if is_instance_valid(piece):
				piece.visible = true
		return
	var eye := to_local(cam.global_position)
	var focus := to_local(kart.global_position) + Vector3.UP * 1.4
	for i in pieces.size():
		var cut := i == 0 and absf(focus.x) < 14.0 and absf(focus.z) < 14.0 and focus.y < HEIGHT
		var hit: Variant = bounds[i].intersects_segment(focus, eye)
		if hit != null:
			if i == 0:
				cut = true
			else:
				var end: Variant = bounds[i].intersects_segment(eye, focus)
				for p in [hit, end]:
					if p is Vector3:
						var pv := p as Vector3
						if pv.y <= HEIGHT * (60.0 - absf(pv.z)) / RUN + 0.4:
							cut = true
		pieces[i].visible = not cut
