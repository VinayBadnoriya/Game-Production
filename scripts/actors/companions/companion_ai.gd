class_name CompanionAI
extends Node

signal state_changed(state: String)
signal target_acquired(target: Node)
signal target_lost()

@export var follow_distance: float = 3.0
@export var attack_distance: float = 4.0
@export var move_speed: float = 5.0
@export var turn_speed: float = 5.0
@export var attack_cooldown: float = 1.5

var _owner: CharacterBody3D
var _navigation: NavigationAgent3D
var _player: Node
var _companion_type: String = "lakshmana"
var _state: String = "idle"
var _target: Node = null
var _attack_timer: float = 0.0

enum State {
	IDLE,
	FOLLOW,
	ATTACK,
	RETREAT
}

func _init():
	pass

func setup(owner: CharacterBody3D, companion_type: String = "lakshmana", player: Node = null):
	_owner = owner
	_companion_type = companion_type
	_player = player or get_tree().get_first_node_in_group("player")
	_navigation = _owner.get_node_or_null("NavigationAgent3D")
	
	if not _navigation:
		_navigation = NavigationAgent3D.new()
		_owner.add_child(_navigation)
	
	_attack_timer = 0.0

func _process(delta: float):
	if _attack_timer > 0.0:
		_attack_timer -= delta
	
	match _state:
		"follow":
			_follow_player(delta)
		"attack":
			_attack_target(delta)
		"retreat":
			_retreat(delta)
		_:
			if _player:
				_set_state("follow")

func _follow_player(delta: float):
	if not _player:
		return
	
	var distance = _owner.global_position.distance_to(_player.global_position)
	
	if distance > follow_distance:
		_navigation.target_position = _player.global_position
		var next_pos = _navigation.get_next_path_position()
		var direction = (next_pos - _owner.global_position).normalized()
		direction.y = 0
		_owner.velocity = direction * move_speed
		_owner.move_and_slide()
		
		# Rotate toward movement
		if direction.length() > 0.1:
			var target_rot = atan2(direction.x, direction.z)
			_owner.rotation.y = lerp_angle(_owner.rotation.y, target_rot, turn_speed * delta)
	else:
		_owner.velocity = Vector3.ZERO
		_owner.move_and_slide()
		
		# Check for nearby enemies to attack
		_check_for_enemies()

func _check_for_enemies():
	var space_state = _owner.get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(_owner.global_position, _owner.global_position + Vector3(0, 0, -1), attack_distance)
	query.collision_mask = 2 # enemy layer
	query.exclude = [_owner.get_rid()]
	
	var result = _owner.get_world_3d().direct_space_state.intersect_ray(query)
	if result:
		var enemy = result.collider
		if enemy and enemy.is_in_group("enemies"):
			_set_state("attack")
			_target = enemy
			target_acquired.emit(enemy)

func _attack_target(delta: float):
	if not _target or not _target.is_inside_tree():
		_set_state("follow")
		return
	
	var distance = _owner.global_position.distance_to(_target.global_position)
	
	if distance > attack_distance * 1.5:
		_set_state("follow")
		return
	
	# Face target
	var direction = (_target.global_position - _owner.global_position).normalized()
	direction.y = 0
	if direction.length() > 0.1:
		var target_rot = atan2(direction.x, direction.z)
		_owner.rotation.y = lerp_angle(_owner.rotation.y, target_rot, turn_speed * delta)
	
	if _attack_timer <= 0.0:
		_perform_attack()
		_attack_timer = attack_cooldown

func _perform_attack():
	# Trigger attack animation
	if _owner.has_node("AnimationTree"):
		var anim_tree = _owner.get_node("AnimationTree")
		var state_machine = anim_tree.get("parameters/playback")
		if state_machine:
			state_machine.travel("attack")
	
	# Activate hitbox
	if _owner.has_node("HitboxArea"):
		var hitbox = _owner.get_node("HitboxArea")
		if hitbox.has_method("activate_hitbox"):
			hitbox.activate_hitbox({"damage": 25.0, "damage_type": 0, "knockback": Vector3(0, 0, 5)})

func _retreat(delta: float):
	if not _player:
		_set_state("follow")
		return
	
	var retreat_pos = _owner.global_position + (_owner.global_position - _player.global_position).normalized() * 5.0
	_navigation.target_position = retreat_pos
	var next_pos = _navigation.get_next_path_position()
	var direction = (next_pos - _owner.global_position).normalized()
	direction.y = 0
	_owner.velocity = direction * move_speed * 0.8
	_owner.move_and_slide()
	
	# Return to follow after retreat
	if _owner.global_position.distance_to(_player.global_position) < follow_distance * 0.5:
		_set_state("follow")

func _set_state(new_state: String):
	if _state != new_state:
		_state = new_state
		state_changed.emit(new_state)

func set_stance(stance: String):
	match stance:
		"aggressive":
			follow_distance = 2.0
			attack_distance = 6.0
			attack_cooldown = 1.0
		"defensive":
			follow_distance = 5.0
			attack_distance = 3.0
			attack_cooldown = 2.0
		_:
			follow_distance = 3.0
			attack_distance = 4.0
			attack_cooldown = 1.5

func get_state() -> String:
	return _state