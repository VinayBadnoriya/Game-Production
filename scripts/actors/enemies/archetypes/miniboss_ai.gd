class_name MinibossAI
extends EnemyAI

var _phase: int = 1
var _phases: Array[Dictionary] = []
var _abilities: Array[String] = []
var _ability_cooldowns: Dictionary = {}
var _summon_cooldown: float = 0.0

func setup(owner: CharacterBody3D, enemy_data: Dictionary, navigation: NavigationAgent3D, patrol_points: Array[Vector3] = []):
	super.setup(owner, enemy_data, navigation, patrol_points)
	
	# Load phase data from enemy_data
	_phases = enemy_data.get("phases", [])
	if _phases.size() > 0:
		_apply_phase(1)

func _apply_phase(phase: int):
	if phase <= 0 or phase > _phases.size():
		return
	
	_phase = phase
	var phase_data = _phases[phase - 1]
	
	_abilities = phase_data.get("abilities", [])
	_ability_cooldowns.clear()
	for ability in _abilities:
		_ability_cooldowns[ability] = 0.0
	
	# Apply stat multiplier if specified
	var mult = phase_data.get("stat_mult", 1.0)
	if mult != 1.0:
		_owner.max_health *= mult
		_owner.health *= mult
	
	# Trigger phase change horror event
	var horror_event = phase_data.get("horror_event", "")
	if horror_event != "":
		HorrorDirector.get_instance().trigger_event(horror_event)

func _process(delta: float):
	super._process(delta)
	
	for ability in _ability_cooldowns:
		if _ability_cooldowns[ability] > 0.0:
			_ability_cooldowns[ability] -= delta
	
	if _summon_cooldown > 0.0:
		_summon_cooldown -= delta
	
	_check_phase_transition()

func _check_phase_transition():
	if _phase >= _phases.size():
		return
	
	var health_pct = _owner.health / _owner.max_health
	var next_phase = _phases[_phase] # 0-indexed
	var threshold = next_phase.get("threshold", 0.0)
	
	if health_pct <= threshold:
		_apply_phase(_phase + 1)

func _perform_attack():
	if _state != "attack":
		return
	
	var available = _get_available_abilities()
	if available.size() == 0:
		return
	
	var attack = _select_best_attack(available)
	_execute_attack(attack)

func _get_available_abilities() -> Array[String]:
	var available = []
	for ability in _abilities:
		if _ability_cooldowns.get(ability, 0.0) <= 0.0:
			available.append(ability)
	return available

func _select_best_attack(available: Array[String]) -> String:
	# Simple AI: prefer summon if off cooldown and few minions
	if "summon_scouts" in available and _summon_cooldown <= 0.0:
		return "summon_scouts"
	
	# Otherwise random
	return available[randi() % available.size()]

func _execute_attack(attack_name: String):
	if _owner.has_node("AnimationTree"):
		var anim_tree = _owner.get_node("AnimationTree")
		var state_machine = anim_tree.get("parameters/playback")
		if state_machine:
			state_machine.travel(attack_name)
	
	var cooldown = _get_attack_cooldown(attack_name)
	_ability_cooldowns[attack_name] = cooldown
	
	if attack_name == "summon_scouts":
		_summon_cooldown = 15.0
		_summon_minions()

func _summon_minions():
	# Spawn minions around the miniboss
	var num = randi_range(2, 4)
	for i in range(num):
		var angle = (360.0 / num) * i + randf_range(-15.0, 15.0)
		var pos = _owner.global_position + Vector3(cos(deg_to_rad(angle)), 0, sin(deg_to_rad(angle))) * 5.0
		_spawn_minion(pos, "rakshasa_scout")

func _spawn_minion(position: Vector3, enemy_id: String):
	# This would instance the enemy scene
	# For now, emit signal for spawner to handle
	pass

func _get_attack_cooldown(attack_name: String) -> float:
	match attack_name:
		"dual_wield_flurry": return 4.0
		"shadow_clone": return 8.0
		"darkness_aura": return 6.0
		"summon_scouts": return 15.0
		"teleport_strike": return 3.0
		_: return 3.0