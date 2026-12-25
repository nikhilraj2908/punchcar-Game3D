extends Camera3D
class_name VictoryCamera
## Dedicated cinematic victory camera: smoothly transitions from the gameplay camera
## into a low-angle front three-quarter orbit framed cleanly around any kart & mobile aspect.

var _start_pos := Vector3.ZERO
var _start_look := Vector3.ZERO
var _start_fov := 56.0
var _target_fov := 36.5
var _orbit_dist := 10.2
var _winner_focus := Vector3.ZERO
var _winner_yaw := 0.0
var _space_state: PhysicsDirectSpaceState3D = null


func begin_from_camera(from_cam: Camera3D, winner_pos: Vector3, winner_yaw: float, bounds_extent: Vector3, space_state: PhysicsDirectSpaceState3D) -> void:
	_winner_focus = winner_pos
	_winner_yaw = winner_yaw
	_space_state = space_state
	_start_pos = from_cam.global_position if is_instance_valid(from_cam) else (winner_pos + Vector3(0.0, 12.0, 18.0))
	_start_look = (from_cam.global_position - from_cam.global_transform.basis.z * 14.0) if is_instance_valid(from_cam) else winner_pos
	_start_fov = from_cam.fov if is_instance_valid(from_cam) else 56.0

	_target_fov = 42.0
	var vp_size: Vector2 = get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(1280.0, 720.0)
	var aspect := clampf(vp_size.x / maxf(1.0, vp_size.y), 0.56, 2.35)
	var tan_v := tan(deg_to_rad(_target_fov * 0.5))
	var tan_h := tan_v * aspect
	var hero_span := maxf(bounds_extent.x * 1.25, bounds_extent.z * 0.92)
	# Frame winner a bit smaller (~28-35% width/height) so the surrounding arena shines behind it.
	var horiz_dist := (hero_span / 0.34) / maxf(0.15, 2.0 * tan_h)
	var vert_dist := ((bounds_extent.y + 1.5) / 0.36) / maxf(0.15, 2.0 * tan_v)
	_orbit_dist = clampf(maxf(horiz_dist, vert_dist), 14.5, 20.5)

	global_position = _start_pos
	fov = _start_fov
	look_at(_start_look, Vector3.UP)
	current = true


func update_celebration(elapsed: float, winner_pos: Vector3, winner_yaw: float, idle_mode: bool, delta: float) -> void:
	_winner_focus = winner_pos
	_winner_yaw = winner_yaw
	var _unused := delta
	var intro_blend := _ease_in_out_cubic(clampf(elapsed / 1.25, 0.0, 1.0))

	# Sweep smooth ~58 deg orbit across the front three-quarter view (-26 deg -> +32 deg).
	var orbit_t := clampf((elapsed - 0.15) / 5.75, 0.0, 1.0)
	var base_arc := lerpf(deg_to_rad(-26.0), deg_to_rad(32.0), _ease_in_out_sine(orbit_t))
	if idle_mode:
		var idle_t := maxf(0.0, elapsed - 5.9)
		base_arc += sin(idle_t * 0.35) * deg_to_rad(8.0)

	# Local -Z is front of kart, so +PI faces front nose/glove directly.
	var cam_angle := _winner_yaw + PI + base_arc
	var height := lerpf(7.2, 5.4, _ease_in_out_sine(clampf(elapsed / 2.2, 0.0, 1.0)))
	if elapsed >= 3.0 and elapsed <= 4.6:
		# Lower slightly during wheelie for dramatic heroic upward framing while keeping arena in view.
		height = lerpf(height, 4.7, sin(clampf((elapsed - 3.0) / 1.6, 0.0, 1.0) * PI) * 0.55)
	elif idle_mode:
		height = 5.75 + sin(elapsed * 0.65) * 0.18

	var look_goal := _winner_focus + Vector3(0.0, 2.15, 0.0)
	var desired_pos := _winner_focus + Vector3(sin(cam_angle) * _orbit_dist, height, cos(cam_angle) * _orbit_dist)
	desired_pos = _resolve_wall_obstruction(look_goal, desired_pos)

	global_position = _start_pos.lerp(desired_pos, intro_blend)
	var cur_look := _start_look.lerp(look_goal, intro_blend)
	if global_position.distance_squared_to(cur_look) > 0.01:
		look_at(cur_look, Vector3.UP)
	fov = lerpf(_start_fov, _target_fov, intro_blend)


func _resolve_wall_obstruction(look_pt: Vector3, desired_pos: Vector3) -> Vector3:
	if _space_state == null:
		return desired_pos
	var q := PhysicsRayQueryParameters3D.create(look_pt, desired_pos, 1)
	var hit := _space_state.intersect_ray(q)
	if hit.is_empty():
		return desired_pos
	var hit_pos: Vector3 = hit["position"]
	var back_dir := (look_pt - hit_pos).normalized()
	var safe := hit_pos + back_dir * 1.15
	safe.y = maxf(safe.y, 3.2)
	return safe


func _ease_in_out_cubic(t: float) -> float:
	if t < 0.5:
		return 4.0 * t * t * t
	var k := -2.0 * t + 2.0
	return 1.0 - (k * k * k) * 0.5


func _ease_in_out_sine(t: float) -> float:
	return 0.5 - 0.5 * cos(t * PI)
