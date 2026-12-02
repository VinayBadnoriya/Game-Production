class_name PlayerMovement
extends Node

signal movement_state_changed(state: String)
signal dodge_started(direction: Vector3)
signal dodge_ended()
signal stamina_changed(current: float, max: float)

@export var walk_speed: float = 4.0
@export var sprint_speed: float = 8.0
@export var dodge_speed: float = 15.0
@export var dodge_duration: float = 0.4
@export var dodge_iframe_duration: float = 0.3
@export var dodge_stamina_cost: float = 25.0
@export var sprint_stamina_drain: float = 15.0
@export var stamina_regen_rate: float = 20.0
@export var stamina_regen_delay: float = 0.5
@export var jump_velocity: float = 8.0
@export var gravity: float = 25.0
@export var air_control: float = 0.3
@export var climb_speed: float = 2.5
@export var swim_speed: float = 3.0

var max_stamina: float = 100.0
var current_stamina: float = 100.0
var has_iframes: bool = false
var is_dodging: bool = false
var is_sprinting: bool = false
var is_climbing: bool = false
var is_swimming: bool = false
var is_grounded: bool = false
var velocity: Vector3 = Vector3.ZERO
var input_direction: Vector2 = Vector2.ZERO
var last_grounded_position: Vector3 = Vector3.ZERO
var _dodge_timer: float = 0.0
var _iframe_timer: float = 0.0
var _stamina_regen_timer: float = 0.0
var _character_body: CharacterBody3D
var _animation_tree: AnimationTree
var _animation_state: AnimationNodeStateMachinePlayback

enum MovementState {
	IDLE,
	WALK,
	SPRINT,
	DODGE,
	JUMP,
	FALL,
	CLIMB,
	SWIM,
	STAGGERED
}

var current_state: MovementState = MovementState.IDLE

func _init():
	pass

func setup(character_body: CharacterBody3D, animation_tree: AnimationTree = null):
	_character_body = character_body
	_animation_tree = animation_tree
	if _animation_tree:
		_animation_state = _animation_tree.get("parameters/playback")
	current_stamina = max_stamina

func process_movement(delta: float, input_dir: Vector2, is_sprint_pressed: bool, is_dodge_pressed: bool, is_jump_pressed: bool):
	input_direction = input_dir
	
	_handle_stamina_regen(delta)
	_handle_dodge_timers(delta)
	
	if is_dodge_pressed and not is_dodging and current_stamina >= dodge_stamina_cost:
		_start_dodge()
	
	_match input_direction:
		Vector2.ZERO:
			if not is_dodging:
				_set_state(MovementState.IDLE)
		_:
			if is_sprint_pressed and current_stamina > 0 and not is_dodging:
				_set_state(MovementState.SPRINT)
			elif not is_dodging:
				_set_state(MovementState.WALK)
	
	_calculate_velocity(delta)
	_apply_gravity(delta)
	
	if is_jump_pressed and is_grounded and not is_dodging:
		_jump()
	
	_character_body.velocity = velocity
	_character_body.move_and_slide()
	
	is_grounded = _character_body.is_on_floor()
	if is_grounded:
		last_grounded_position = _character_body.global_position
	
	_update_animation()

func _calculate_velocity(delta: float):
	var target_speed = walk_speed
	var acceleration = 20.0
	
	match current_state:
		MovementState.SPRINT:
			target_speed = sprint_speed
			acceleration = 30.0
		MovementState.WALK:
			target_speed = walk_speed
			acceleration = 20.0
		MovementState.DODGE:
			target_speed = dodge_speed
			acceleration = 100.0
		MovementState.CLIMB:
			target_speed = climb_speed
			acceleration = 15.0
		MovementState.SWIM:
			target_speed = swim_speed
			acceleration = 10.0
		_:
			target_speed = 0.0
	
	var input_vec = Vector3(input_direction.x, 0, input_direction.y).normalized()
	var wish_dir = (_character_body.global_transform.basis * input_vec).normalized()
	
	if current_state == MovementState.DODGE:
		wish_dir = _dodge_direction
	
	var current_vel_xz = Vector3(velocity.x, 0, velocity.z)
	var target_vel_xz = wish_dir * target_speed
	
	velocity.x = lerp(velocity.x, target_vel_xz.x, acceleration * delta)
	velocity.z = lerp(velocity.z, target_vel_xz.z, acceleration * delta)

func _apply_gravity(delta: float):
	if not is_grounded:
		velocity.y -= gravity * delta
		if velocity.y < -40.0:
			velocity.y = -40.0
	else:
		velocity.y = 0.0

func _jump():
	velocity.y = jump_velocity
	_set_state(MovementState.JUMP)
	_stamina_regen_timer = stamina_regen_delay
	if _animation_state:
		_animation_state.travel("jump_start")

func _start_dodge():
	var input_vec = Vector3(input_direction.x, 0, input_direction.y)
	if input_vec.length() < 0.1:
		input_vec = -_character_body.global_transform.basis.z
	
	_dodge_direction = (_character_body.global_transform.basis * input_vec.normalized()).normalized()
	is_dodging = true
	has_iframes = true
	current_stamina -= dodge_stamina_cost
	_stamina_regen_timer = stamina_regen_delay
	_dodge_timer = dodge_duration
	_iframe_timer = dodge_iframe_duration
	
	_set_state(MovementState.DODGE)
	dodge_started.emit(_dodge_direction)
	
	if _animation_state:
		_animation_state.travel("dodge")

func _handle_dodge_timers(delta: float):
	if is_dodging:
		_dodge_timer -= delta
		_iframe_timer -= delta
		
		if _iframe_timer <= 0.0:
			has_iframes = false
		
		if _dodge_timer <= 0.0:
			is_dodging = false
			has_iframes = false
			_set_state(MovementState.IDLE)
			dodge_ended.emit()

func _handle_stamina_regen(delta: float):
	if current_stamina < max_stamina:
		_stamina_regen_timer -= delta
		if _stamina_regen_timer <= 0.0:
			var regen = stamina_regen_rate * delta
			if is_sprinting:
				regen *= 0.2
			current_stamina = min(current_stamina + regen, max_stamina)
			stamina_changed.emit(current_stamina, max_stamina)
	
	if is_sprinting and current_state == MovementState.SPRINT:
		current_stamina = max(current_stamina - sprint_stamina_drain * delta, 0.0)
		stamina_changed.emit(current_stamina, max_stamina)
		if current_stamina <= 0.0:
			_set_state(MovementState.WALK)

func _set_state(new_state: MovementState):
	if current_state != new_state:
		var old_state = current_state
		current_state = new_state
		is_sprinting = (new_state == MovementState.SPRINT)
		movement_state_changed.emit(_state_to_string(new_state))

func _state_to_string(state: MovementState) -> String:
	match state:
		MovementState.IDLE: return "idle"
		MovementState.WALK: return "walk"
		MovementState.SPRINT: return "sprint"
		MovementState.DODGE: return "dodge"
		MovementState.JUMP: return "jump"
		MovementState.FALL: return "fall"
		MovementState.CLIMB: return "climb"
		MovementState.SWIM: return "swim"
		MovementState.STAGGERED: return "staggered"
	_: return "idle"

func _update_animation():
	if not _animation_state:
		return
	
	match current_state:
		MovementState.IDLE:
			if velocity.length() < 0.1:
				_animation_state.travel("idle")
		MovementState.WALK:
			_animation_state.travel("walk")
		MovementState.SPRINT:
			_animation_state.travel("sprint")
		MovementState.JUMP:
			if velocity.y > 0:
				_animation_state.travel("jump_up")
			else:
				_animation_state.travel("jump_down")
		MovementState.FALL:
			_animation_state.travel("fall")
		MovementState.CLIMB:
			_animation_state.travel("climb")
		MovementState.SWIM:
			_animation_state.travel("swim")
		_:
			pass

func consume_stamina(amount: float) -> bool:
	if current_stamina >= amount:
		current_stamina -= amount
		_stamina_regen_timer = stamina_regen_delay
		stamina_changed.emit(current_stamina, max_stamina)
		return true
	return false

func restore_stamina(amount: float):
	current_stamina = min(current_stamina + amount, max_stamina)
	stamina_changed.emit(current_stamina, max_stamina)

func set_stamina(value: float):
	current_stamina = clamp(value, 0.0, max_stamina)
	stamina_changed.emit(current_stamina, max_stamina)

func get_stamina_percent() -> float:
	return current_stamina / max_stamina

var _dodge_direction: Vector3 = Vector3.ZERO