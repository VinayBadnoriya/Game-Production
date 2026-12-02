class_name EnemyAI
extends Node

signal state_changed(state: String)
signal aggro_gained(target: Node)
signal aggro_lost()
signal died()

@export var detection_range: float = 15.0
@export var attack_range: float = 2.5
@export var disengage_range: float = 30.0
@export var patrol_speed: float = 2.0
@export var chase_speed: float = 5.0
@export var turn_speed: float = 5.0

var _owner: CharacterBody3D
var _navigation: NavigationAgent3D
var _enemy_data: Dictionary
var _target: Node
var _patrol_points: Array[Vector3] = []
var _current_patrol_index: int = 0
var _state: String = "idle"
var _state_timer: float = 0.0
var _aggro_timer: float = 0.0
var _last_known_target_pos: Vector3 = Vector3.ZERO
var _horror_director: HorrorDirector

enum AIState {
	IDLE,
	PATROL,
	CHASE,
	ATTACK,
	RETREAT,
	STAGGERED,
	DEAD
}

func _init():
	_horror_director = HorrorDirector.get_instance()

func setup(owner: CharacterBody3D, enemy_data: Dictionary, navigation: NavigationAgent3D, patrol_points: Array[Vector3] = []):
	_owner = owner
	_enemy_data = enemy_data
	_navigation = navigation
	_patrol_points = patrol_points
	
	detection_range = enemy_data.get("detection_range", detection_range)
	attack_range = enemy_data.get("attack_range", attack_range)
	patrol_speed = enemy_data.get("patrol_speed", patrol_speed)
	chase_speed = enemy_data.get("chase_speed", chase_speed)

func _process(delta: float):
	if _state == "dead":
		return
	
	_check_horror_transformation()
	_update_state(delta)
	_execute_state(delta)

func _check_horror_transformation():
	if _enemy_data.has("night_form") and _horror_director.is_night():
		if not _owner.get("is_night_form", false):
			_transform_to_night_form()
	elif _owner.get("is_night_form", false):
		_transform_to_day_form()

func _transform_to_night_form():
	var night_form = _enemy_data.night_form
	_owner.set("is_night_form", true)
	
	# Update stats
	var mult = night_form.get("stats_mult", 1.0)
	_owner.max_health *= mult
	_owner.health *= mult
	
	# Swap AI behavior
	# This would be handled by the archetype script
	
	# Visual transformation
	# Emit signal for mesh swap, material change, etc.

func _transform_to_day_form():
	var day_form = _enemy_data.day_form
	_owner.set("is_night_form", false)
	
	# Reset stats
	var mult = _enemy_data.night_form.get("stats_mult", 1.0)
	_owner.max_health /= mult
	_owner.health = min(_owner.health, _owner.max_health)
	
	# Swap AI back

func _update_state(delta: float):
	var distance_to_target = _get_distance_to_target()
	
	match _state:
		"idle":
			if _target:
				_set_state("chase")
			elif _patrol_points.size() > 0:
				_set_state("patrol")
		
		"patrol":
			if _target:
				_set_state("chase")
			elif _navigation.get_next_path_position().distance_to(_owner.global_position) < 1.0:
				_advance_patrol()
		
		"chase":
			if not _target:
				_set_state("idle")
			elif distance_to_target <= attack_range:
				_set_state("attack")
			elif distance_to_target > disengage_range:
				_lose_aggro()
		
		"attack":
			if not _target:
				_set_state("idle")
			elif distance_to_target > attack_range * 1.5:
				_set_state("chase")
		
		"retreat":
			if _state_timer <= 0.0:
				_set_state("chase")
		
		"staggered":
			if _state_timer <= 0.0:
				if _target:
					_set_state("chase")
				else:
					_set_state("idle")
		
		_:
			pass

func _execute_state(delta: float):
	match _state:
		"idle":
			_owner.velocity = Vector3.ZERO
		
		"patrol":
			_move_to(_navigation.get_next_path_position(), patrol_speed)
		
		"chase":
			if _target:
				_last_known_target_pos = _target.global_position
				_move_to(_target.global_position, chase_speed)
		
		"attack":
			_owner.velocity = Vector3.ZERO
			_rotate_towards(_target.global_position)
			_perform_attack()
		
		"retreat":
			var retreat_pos = _owner.global_position + (_owner.global_position - _target.global_position).normalized() * 5.0
			_move_to(retreat_pos, patrol_speed)
		
		"staggered":
			_owner.velocity = Vector3.ZERO
		
		_:
			pass

func _move_to(target_pos: Vector3, speed: float):
	var direction = (target_pos - _owner.global_position).normalized()
	direction.y = 0
	
	if direction.length() > 0.1:
		_owner.velocity = direction * speed
		_rotate_towards(target_pos)
	else:
		_owner.velocity = Vector3.ZERO
	
	_owner.move_and_slide()

func _rotate_towards(target_pos: Vector3):
	var direction = (target_pos - _owner.global_position).normalized()
	direction.y = 0
	
	if direction.length() > 0.01:
		var target_rot = atan2(direction.x, direction.z)
		_owner.rotation.y = lerp_angle(_owner.rotation.y, target_rot, turn_speed * (1.0 / 60.0))

func _perform_attack():
	# Override in archetype scripts
	pass

func _get_distance_to_target() -> float:
	if not _target:
		return disengage_range + 1.0
	return _owner.global_position.distance_to(_target.global_position)

func _advance_patrol():
	_current_patrol_index = (_current_patrol_index + 1) % _patrol_points.size()
	_navigation.target_position = _patrol_points[_current_patrol_index]

func _set_state(new_state: String):
	if _state != new_state:
		_state = new_state
		_state_timer = _get_state_duration(new_state)
		state_changed.emit(new_state)

func _get_state_duration(state: String) -> float:
	match state:
		"attack": return 2.0
		"staggered": return 1.5
		"retreat": return 3.0
		_: return 0.0

func aggro(target: Node):
	if _target != target:
		_target = target
		_aggro_timer = 0.0
		aggro_gained.emit(target)
		if _state == "idle" or _state == "patrol":
			_set_state("chase")

func lose_aggro():
	_target = null
	aggro_lost.emit()
	if _state == "chase" or _state == "attack":
		_set_state("idle")

func _lose_aggro():
	lose_aggro()

func stagger(duration: float = 1.5):
	_set_state("staggered")
	_state_timer = duration

func die():
	_state = "dead"
	_state_timer = 0.0
	died.emit()
	_owner.queue_free()

func take_damage(amount: float, damage_type: int, source: Node):
	if _state == "dead":
		return
	
	_owner.health -= amount
	if _owner.health <= 0:
		die()
	elif _state != "staggered":
		stagger()
	
	if not _target:
		aggro(source)