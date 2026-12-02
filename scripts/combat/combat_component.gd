class_name CombatComponent
extends Node

signal attack_started(attack_type: String)
signal attack_landed(target: Node, damage: float, damage_type: int)
signal attack_blocked(target: Node)
signal attack_parried(attacker: Node)
signal combo_updated(combo_count: int)
signal stagger_changed(is_staggered: bool)
signal astra_activated(astra_id: String)

@export var base_attack_speed: float = 1.0
@export var combo_window: float = 0.8
@export var parry_window: float = 0.3
@export var block_stamina_cost: float = 10.0
@export var perfect_parry_stamina_gain: float = 15.0

var _owner: Node
var _damage_calculator: DamageCalculator
var _combo_manager: ComboManager
var _mythology_db: MythologyDatabase

var current_weapon_id: String = ""
var weapon_data: Dictionary = {}

var is_attacking: bool = false
var is_combo_attack: bool = false
var combo_count: int = 0
var last_attack_time: float = 0.0
var attack_queue: Array[String] = []

var is_parrying: bool = false
var parry_timer: float = 0.0
var can_parry: bool = true

var is_blocking: bool = false
var block_stamina_drain: float = 0.0

var is_staggered: bool = false
var stagger_timer: float = 0.0
var posture: float = 100.0
var max_posture: float = 100.0

enum AttackType {
	LIGHT,
	HEAVY,
	ASTRA,
	DODGE_ATTACK
}

enum CombatState {
	IDLE,
	ATTACKING,
	COMBO,
	PARRY_WINDOW,
	BLOCKING,
	STAGGERED,
	RECOVERY
}

var current_state: CombatState = CombatState.IDLE

func _init():
	_damage_calculator = DamageCalculator.new()
	_combo_manager = ComboManager.new()
	_mythology_db = MythologyDatabase.get_instance()

func setup(owner: Node):
	_owner = owner
	_load_weapon_data()

func _load_weapon_data():
	weapon_data = _mythology_db.get_weapon(current_weapon_id)
	if weapon_data.is_empty():
		current_weapon_id = "kodanda_bow"
		weapon_data = _mythology_db.get_weapon(current_weapon_id)

func _process(delta: float):
	_update_combo_window(delta)
	_update_parry_window(delta)
	_update_stagger(delta)
	_process_attack_queue(delta)

func _update_combo_window(delta: float):
	if is_combo_attack and Time.get_ticks_msec() / 1000.0 - last_attack_time > combo_window:
		_reset_combo()

func _update_parry_window(delta: float):
	if is_parrying:
		parry_timer -= delta
		if parry_timer <= 0.0:
			is_parrying = false
			can_parry = false

func _update_stagger(delta: float):
	if is_staggered:
		stagger_timer -= delta
		if stagger_timer <= 0.0:
			is_staggered = false
			stagger_changed.emit(false)
			_set_state(CombatState.IDLE)

func _process_attack_queue(delta: float):
	if attack_queue.size() > 0 and not is_attacking and current_state == CombatState.IDLE:
		var next_attack = attack_queue.pop_front()
		_execute_attack(next_attack)

func attack(attack_type: String):
	if is_staggered:
		return
	
	if current_state == CombatState.IDLE or current_state == CombatState.RECOVERY:
		_execute_attack(attack_type)
	elif is_attacking and current_state == CombatState.ATTACKING:
		_queue_combo(attack_type)

func _execute_attack(attack_type: String):
	is_attacking = true
	current_state = CombatState.ATTACKING
	attack_started.emit(attack_type)
	
	var anim_name = _get_attack_animation(attack_type)
	# Trigger animation via AnimationTree
	
	last_attack_time = Time.get_ticks_msec() / 1000.0
	
	# Schedule hitbox activation
	var frame_data = _get_attack_frame_data(attack_type)
	if frame_data:
		call_deferred("_activate_hitbox", frame_data)

func _activate_hitbox(frame_data: Dictionary):
	# Hitbox activation handled by HitboxHurtbox component
	pass

func _queue_combo(attack_type: String):
	if _combo_manager.can_combo(combo_count, attack_type):
		attack_queue.append(attack_type)
		is_combo_attack = true

func _reset_combo():
	combo_count = 0
	is_combo_attack = false
	attack_queue.clear()
	combo_updated.emit(0)

func start_parry():
	if can_parry and not is_attacking and not is_staggered:
		is_parrying = true
		parry_timer = parry_window
		current_state = CombatState.PARRY_WINDOW
		can_parry = false

func end_parry():
	is_parrying = false

func start_block():
	if not is_attacking and not is_staggered:
		is_blocking = true
		current_state = CombatState.BLOCKING

func end_block():
	is_blocking = false
	if current_state == CombatState.BLOCKING:
		current_state = CombatState.IDLE

func try_parry(attacker: Node, damage: float, damage_type: int) -> bool:
	if is_parrying and parry_timer > parry_window * 0.5:
		# Perfect parry
		is_parrying = false
		attack_parried.emit(attacker)
		_owner.emit_signal("stamina_changed", _owner.get("stamina") + perfect_parry_stamina_gain, _owner.get("max_stamina"))
		return true
	elif is_blocking:
		# Block
		var stamina_cost = block_stamina_cost * _get_block_damage_multiplier(damage_type)
		_owner.emit_signal("stamina_changed", _owner.get("stamina") - stamina_cost, _owner.get("max_stamina"))
		attack_blocked.emit(attacker)
		return true
	return false

func _get_block_damage_multiplier(damage_type: int) -> float:
	match damage_type:
		Globals.DamageType.PHYSICAL: return 1.0
		Globals.DamageType.FIRE: return 1.5
		Globals.DamageType.DIVINE: return 0.5
		Globals.DamageType.POISON: return 2.0
		Globals.DamageType.PSYCHIC: return 3.0
	_: return 1.0

func take_damage(amount: float, damage_type: int, source: Node) -> float:
	if try_parry(source, amount, damage_type):
		return 0.0
	
	var final_damage = _damage_calculator.calculate(amount, damage_type, _get_defender_stats())
	
	# Apply posture damage
	var posture_damage = _damage_calculator.calculate_posture_damage(amount, damage_type)
	posture -= posture_damage
	
	if posture <= 0.0:
		_stagger()
	
	_owner.health -= final_damage
	_owner.emit_signal("health_changed", _owner.health, _owner.max_health)
	
	attack_landed.emit(source, final_damage, damage_type)
	
	return final_damage

func _get_defender_stats() -> Dictionary:
	return {
		"armor": _get_total_armor(),
		"resistances": _get_total_resistances()
	}

func _get_total_armor() -> float:
	var armor = 0.0
	var armor_data = _mythology_db.get_weapon(_owner.equipped_armor_id)
	if armor_data and armor_data.has("defense"):
		armor += armor_data.defense.get("physical", 0)
	return armor

func _get_total_resistances() -> Dictionary:
	var res = {
		"physical": 0.0,
		"fire": 0.0,
		"divine": 0.0,
		"poison": 0.0,
		"psychic": 0.0
	}
	
	var armor_data = _mythology_db.get_weapon(_owner.equipped_armor_id)
	if armor_data and armor_data.has("defense"):
		for key in res:
			if armor_data.defense.has(key):
				res[key] += armor_data.defense[key]
	
	var accessory_data = _mythology_db.get_weapon(_owner.equipped_accessory_id)
	if accessory_data and accessory_data.has("stats"):
		for key in res:
			if accessory_data.stats.has(key):
				res[key] += accessory_data.stats[key]
	
	return res

func _stagger():
	is_staggered = true
	stagger_timer = 2.0
	posture = max_posture
	stagger_changed.emit(true)
	current_state = CombatState.STAGGERED

func use_astra(astra_id: String):
	var astra_data = _mythology_db.get_skill(astra_id)
	if not astra_data:
		return
	
	current_state = CombatState.ATTACKING
	astra_activated.emit(astra_id)
	
	# Execute astra effect
	_execute_astra_effect(astra_data)

func _execute_astra_effect(astra_data: Dictionary):
	var effects = astra_data.get("effects", [])
	for effect in effects:
		_apply_astra_effect(effect)

func _apply_astra_effect(effect: Dictionary):
	var type = effect.get("type", "")
	match type:
		"damage":
			# Area damage around player
			pass
		"heal":
			_owner.heal(effect.get("value", 0))
		"buff":
			# Apply temporary buff
			pass
		"sanity_restore":
			_owner.restore_sanity(effect.get("value", 0))
		_:
			pass

func _get_attack_animation(attack_type: String) -> String:
	match attack_type:
		"light": return "attack_light"
		"heavy": return "attack_heavy"
		"dodge_attack": return "attack_dodge"
		_: return "attack_light"

func _get_attack_frame_data(attack_type: String) -> Dictionary:
	if not weapon_data.has("attacks"):
		return {}
	return weapon_data.attacks.get(attack_type, {})

func _set_state(state: CombatState):
	current_state = state

func on_animation_event(event: String):
	match event:
		"hitbox_start":
			_activate_hitbox(_get_current_attack_frame_data())
		"hitbox_end":
			_deactivate_hitbox()
		"attack_end":
			is_attacking = false
			if not is_combo_attack:
				current_state = CombatState.RECOVERY
				call_deferred("_reset_to_idle")
		"combo_window_open":
			is_combo_attack = true
		"combo_window_close":
			if not attack_queue:
				_reset_combo()
		_:
			pass

func _get_current_attack_frame_data() -> Dictionary:
	# Return current attack's frame data
	return {}

func _deactivate_hitbox():
	pass

func _reset_to_idle():
	current_state = CombatState.IDLE
	can_parry = true

func get_combo_count() -> int:
	return combo_count

func get_posture_percent() -> float:
	return posture / max_posture