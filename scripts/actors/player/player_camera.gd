class_name PlayerCamera
extends Camera3D

@export var distance: float = 4.0
@export var min_distance: float = 1.5
@export var max_distance: float = 8.0
@export var height_offset: float = 1.5
@export var rotation_speed: float = 0.003
@export var vertical_limit_min: float = -1.3
@export var vertical_limit_max: float = 1.0
@export var collision_radius: float = 0.3
@export var zoom_speed: float = 10.0
@export var follow_speed: float = 15.0
@export var horror_fov_min: float = 60.0
@export var horror_fov_max: float = 90.0

var _target: Node3D
var _pivot: Node3D
var _horizontal_angle: float = 0.0
var _vertical_angle: float = 0.0
var _current_distance: float = 4.0
var _target_distance: float = 4.0
var _is_orbiting: bool = false
var _horror_intensity: float = 0.0
var _base_fov: float = 75.0
var _shake_intensity: float = 0.0
var _shake_timer: float = 0.0
var _original_transform: Transform3D

func _ready():
	_pivot = Node3D.new()
	_pivot.name = "CameraPivot"
	add_child(_pivot)
	_pivot.add_child(self)
	
	_current_distance = distance
	_target_distance = distance
	_base_fov = fov
	_original_transform = global_transform
	
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func setup(target: Node3D):
	_target = target
	global_position = target.global_position + Vector3(0, height_offset, distance)

func _process(delta: float):
	if not _target:
		return
	
	_handle_input(delta)
	_update_position(delta)
	_update_fov(delta)
	_update_shake(delta)

func _handle_input(delta: float):
	if Input.is_action_pressed("action_camera_orbit"):
		_is_orbiting = true
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		_is_orbiting = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	if _is_orbiting:
		var mouse_vel = Input.get_last_mouse_velocity()
		_horizontal_angle -= mouse_vel.x * rotation_speed
		_vertical_angle = clamp(_vertical_angle - mouse_vel.y * rotation_speed, vertical_limit_min, vertical_limit_max)
	
	var scroll = Input.get_mouse_wheel_velocity()
	if scroll != 0:
		_target_distance = clamp(_target_distance - scroll.y * zoom_speed * 0.1, min_distance, max_distance)

func _update_position(delta: float):
	var target_pos = _target.global_position + Vector3(0, height_offset, 0)
	
	var pivot_pos = target_pos
	_pivot.global_position = _pivot.global_position.lerp(pivot_pos, follow_speed * delta)
	
	var rot = Basis()
	rot = rot.rotated(Vector3.UP, _horizontal_angle)
	rot = rot.rotated(Vector3.RIGHT, _vertical_angle)
	_pivot.global_rotation = rot.get_euler()
	
	_current_distance = lerp(_current_distance, _target_distance, zoom_speed * delta)
	
	var desired_pos = _pivot.global_position - _pivot.global_transform.basis.z * _current_distance
	
	# Camera collision
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(_pivot.global_position, desired_pos, collision_radius)
	query.collision_mask = 1 | 4 | 16 | 64 # environment, props, etc.
	query.exclude = [_target.get_rid()]
	
	var result = space_state.intersect_ray(query)
	if result:
		var collision_pos = result.position
		var safe_dist = _pivot.global_position.distance_to(collision_pos) - collision_radius * 2
		safe_dist = max(safe_dist, min_distance)
		_current_distance = min(_current_distance, safe_dist)
		desired_pos = _pivot.global_position - _pivot.global_transform.basis.z * _current_distance
	
	global_position = desired_pos
	look_at(_pivot.global_position)

func _update_fov(delta: float):
	_horror_intensity = lerp(_horror_intensity, HorrorDirector.get_instance().get_horror_intensity(), 5.0 * delta)
	
	var target_fov = lerp(_base_fov, horror_fov_max, _horror_intensity * 0.5)
	fov = lerp(fov, target_fov, 5.0 * delta)

func _update_shake(delta: float):
	if _shake_timer > 0.0:
		_shake_timer -= delta
		var shake = _shake_intensity * (_shake_timer / 1.0)
		global_position += Vector3(
			randf_range(-shake, shake),
			randf_range(-shake, shake),
			randf_range(-shake, shake)
		)
	else:
		_shake_intensity = 0.0

func add_shake(intensity: float, duration: float = 0.5):
	_shake_intensity = max(_shake_intensity, intensity)
	_shake_timer = max(_shake_timer, duration)

func set_horror_intensity(intensity: float):
	_horror_intensity = clamp(intensity, 0.0, 1.0)

func get_horizontal_angle() -> float:
	return _horizontal_angle

func set_horizontal_angle(angle: float):
	_horizontal_angle = angle

func get_vertical_angle() -> float:
	return _vertical_angle

func set_vertical_angle(angle: float):
	_vertical_angle = clamp(angle, vertical_limit_min, vertical_limit_max)

func set_distance(dist: float):
	_target_distance = clamp(dist, min_distance, max_distance)

func reset_position():
	if _target:
		global_position = _target.global_position + Vector3(0, height_offset, distance)
		_horizontal_angle = 0.0
		_vertical_angle = 0.0
		_current_distance = distance
		_target_distance = distance