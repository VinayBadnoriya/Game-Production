class_name PlayerController
extends CharacterBody3D

signal health_changed(current: float, max: float)
signal sanity_changed(current: float, max: float)
signal died()
signal astra_used(index: int)
signal equipment_changed()

@export var max_health: float = 100.0
@export var max_sanity: float = 100.0
@export var base_damage: float = 25.0
@export var interaction_range: float = 2.5

var health: float = 100.0
var sanity: float = 100.0
var equipped_weapon_id: String = "kodanda_bow"
var equipped_armor_id: String = "standard_armor"
var equipped_accessory_id: String = ""
var inventory: Dictionary = {}
var active_astra_index: int = 0
var available_astras: Array[String] = ["astra_agni", "astra_vayu", "astra_varuna", "astra_surya"]
var astras_on_cooldown: Dictionary = {}
var is_blocking: bool = false
var is_parrying: bool = false
var parry_window_open: bool = false
var last_damage_time: float = 0.0

var _movement: PlayerMovement
var _camera: Node3D
var _weapon_mesh: Node3D
var _raycast_interact: RayCast3D
var _hitbox_area: Area3D
var _hurtbox_area: Area3D
var _combat_component: Node
var _horror_director: HorrorDirector
var _mythology_db: MythologyDatabase
var _settings: SettingsManager

func _ready():
	_movement = PlayerMovement.new()
	_movement.setup(self, get_node_or_null("AnimationTree"))
	_movement.movement_state_changed.connect(_on_movement_state_changed)
	_movement.dodge_started.connect(_on_dodge_started)
	_movement.dodge_ended.connect(_on_dodge_ended)
	_movement.stamina_changed.connect(_on_stamina_changed)
	
	_camera = get_node_or_null("Camera3D")
	_weapon_mesh = get_node_or_null("WeaponMesh")
	_raycast_interact = get_node_or_null("RayCastInteract")
	_hitbox_area = get_node_or_null("HitboxArea")
	_hurtbox_area = get_node_or_null("HurtboxArea")
	
	_combat_component = get_node_or_null("CombatComponent")
	_horror_director = HorrorDirector.get_instance()
	_mythology_db = MythologyDatabase.get_instance()
	_settings = SettingsManager.get_instance()
	
	health = max_health
	sanity = max_sanity
	
	add_to_group("player")
	
	_refresh_equipment()

func _physics_process(delta: float):
	var input_dir = _get_input_direction()
	var sprint = Input.is_action_pressed("action_sprint")
	var dodge = Input.is_action_just_pressed("action_dodge")
	var jump = Input.is_action_just_pressed("action_jump")
	
	_movement.process_movement(delta, input_dir, sprint, dodge, jump)
	
	_update_astra_cooldowns(delta)
	_check_sanity_effects(delta)

func _process(delta: float):
	_handle_combat_input()
	_handle_interaction()

func _get_input_direction() -> Vector2:
	var x = 0.0
	var y = 0.0
	if Input.is_action_pressed("action_move_right"):
		x += 1.0
	if Input.is_action_pressed("action_move_left"):
		x -= 1.0
	if Input.is_action_pressed("action_move_down"):
		y += 1.0
	if Input.is_action_pressed("action_move_up"):
		y -= 1.0
	return Vector2(x, y).clamp(1.0)

func _handle_combat_input():
	if Input.is_action_just_pressed("action_light_attack"):
		_attack("light")
	elif Input.is_action_just_pressed("action_heavy_attack"):
		_attack("heavy")
	
	if Input.is_action_just_pressed("action_parry"):
		_start_parry()
	elif Input.is_action_just_released("action_parry"):
		_end_parry()
	
	if Input.is_action_pressed("action_block"):
		_start_block()
	else:
		_end_block()
	
	for i in range(4):
		if Input.is_action_just_pressed("action_astra_%d" % (i + 1)):
			_use_astra(i)

func _handle_interaction():
	if Input.is_action_just_pressed("action_interact"):
		_raycast_interact.force_raycast_update()
		if _raycast_interact.is_colliding():
			var collider = _raycast_interact.get_collider()
			if collider and collider.has_method("interact"):
				collider.interact(self)

func _attack(attack_type: String):
	if _combat_component and _combat_component.has_method("attack"):
		_combat_component.attack(attack_type)

func _start_parry():
	is_parrying = true
	parry_window_open = true
	# Parry window handled by CombatComponent

func _end_parry():
	is_parrying = false
	parry_window_open = false

func _start_block():
	is_blocking = true

func _end_block():
	is_blocking = false

func _use_astra(index: int):
	if index >= available_astras.size():
		return
	
	var astra_id = available_astras[index]
	if astras_on_cooldown.has(astra_id):
		return
	
	var astra_data = _mythology_db.get_skill(astra_id)
	if not astra_data:
		return
	
	var cooldown = astra_data.get("cooldown", 30.0)
	astras_on_cooldown[astra_id] = cooldown
	active_astra_index = index
	
	if _combat_component and _combat_component.has_method("use_astra"):
		_combat_component.use_astra(astra_id)
	
	astra_used.emit(index)

func _update_astra_cooldowns(delta: float):
	var keys_to_remove = []
	for astra_id in astras_on_cooldown:
		astras_on_cooldown[astra_id] -= delta
		if astras_on_cooldown[astra_id] <= 0.0:
			keys_to_remove.append(astra_id)
	
	for key in keys_to_remove:
		astras_on_cooldown.erase(key)

func _check_sanity_effects(delta: float):
	if sanity <= 0:
		# Hallucinations, distorted controls, etc.
		pass

func take_damage(amount: float, damage_type: int, source: Node):
	if _movement.has_iframes:
		return
	
	var final_damage = amount
	# Apply armor/resistance calculations here
	
	health -= final_damage
	health = max(health, 0.0)
	last_damage_time = Time.get_ticks_msec() / 1000.0
	
	health_changed.emit(health, max_health)
	
	if health <= 0.0:
		die()

func heal(amount: float):
	health = min(health + amount, max_health)
	health_changed.emit(health, max_health)

func drain_sanity(amount: float):
	sanity = max(sanity - amount, 0.0)
	sanity_changed.emit(sanity, max_sanity)
	
	if sanity <= 25.0:
		_trigger_hallucinations()

func restore_sanity(amount: float):
	sanity = min(sanity + amount, max_sanity)
	sanity_changed.emit(sanity, max_sanity)

func _trigger_hallucinations():
	# Visual/audio distortions, fake enemies, etc.
	pass

func die():
	died.emit()
	# Handle death: respawn at last shrine, lose progress, etc.

func _on_movement_state_changed(state: String):
	# Update animation, sounds, etc.
	pass

func _on_dodge_started(direction: Vector3):
	# Visual effects, sound
	pass

func _on_dodge_ended():
	pass

func _on_stamina_changed(current: float, max: float):
	# Update UI
	pass

func refresh_equipment():
	_refresh_equipment()
	equipment_changed.emit()

func _refresh_equipment():
	var weapon_data = _mythology_db.get_weapon(equipped_weapon_id)
	var armor_data = _mythology_db.get_weapon(equipped_armor_id) # Reusing weapon structure
	
	if weapon_data and _weapon_mesh:
		# Update weapon mesh
		pass
	
	# Update stats based on equipment
	pass

func add_to_inventory(item_id: String, amount: int = 1):
	var current = inventory.get(item_id, 0)
	inventory[item_id] = current + amount

func remove_from_inventory(item_id: String, amount: int = 1) -> bool:
	var current = inventory.get(item_id, 0)
	if current >= amount:
		inventory[item_id] = current - amount
		if inventory[item_id] <= 0:
			inventory.erase(item_id)
		return true
	return false

func has_item(item_id: String, amount: int = 1) -> bool:
	return inventory.get(item_id, 0) >= amount

func get_astra_cooldown(astra_id: String) -> float:
	return astras_on_cooldown.get(astra_id, 0.0)

func is_astra_ready(astra_id: String) -> bool:
	return not astras_on_cooldown.has(astra_id)

func get_save_data() -> Dictionary:
	return {
		"position": global_position,
		"rotation": global_rotation,
		"health": health,
		"max_health": max_health,
		"stamina": _movement.current_stamina,
		"max_stamina": _movement.max_stamina,
		"sanity": sanity,
		"equipped_weapon": equipped_weapon_id,
		"equipped_armor": equipped_armor_id,
		"equipped_accessory": equipped_accessory_id,
		"inventory": inventory,
		"active_astra": active_astra_index,
		"astras_cooldowns": astras_on_cooldown
	}

func load_save_data(data: Dictionary):
	global_position = data.get("position", global_position)
	global_rotation = data.get("rotation", global_rotation)
	health = data.get("health", health)
	max_health = data.get("max_health", max_health)
	_movement.set_stamina(data.get("stamina", _movement.current_stamina))
	_movement.max_stamina = data.get("max_stamina", _movement.max_stamina)
	sanity = data.get("sanity", sanity)
	equipped_weapon_id = data.get("equipped_weapon", equipped_weapon_id)
	equipped_armor_id = data.get("equipped_armor", equipped_armor_id)
	equipped_accessory_id = data.get("equipped_accessory", equipped_accessory_id)
	inventory = data.get("inventory", {})
	active_astra_index = data.get("active_astra", active_astra_index)
	astras_on_cooldown = data.get("astras_cooldowns", {})
	_refresh_equipment()