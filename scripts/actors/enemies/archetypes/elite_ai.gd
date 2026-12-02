class_name EliteAI
extends EnemyAI

var _phase: int = 1
var _abilities: Array[String] = ["heavy_cleave", "ground_slam", "shield_bash"]
var _ability_cooldowns: Dictionary = {}
var _is_parrying: bool = false
var _parry_cooldown: float = 0.0

func _ready():
	for ability in _abilities:
		_ability_cooldowns[ability] = 0.0

func _process(delta: float):
	super._process(delta)
	
	for ability in _ability_cooldowns:
		if _ability_cooldowns[ability] > 0.0:
			_ability_cooldowns[ability] -= delta
	
	_check_phase_transition()

func _check_phase_transition():
	var health_pct = _owner.health / _owner.max_health
	
	if health_pct <= 0.5 and _phase == 1:
		_phase = 2
		_abilities.append("rage_mode")
		# Visual/audio cue for phase change
		_trigger_phase_change_effects()

func _trigger_phase_change_effects():
	# Screen shake, roar, particle effects
	pass

func _perform_attack():
	if _state != "attack":
		return
	
	var available = _get_available_abilities()
	if available.size() == 0:
		return
	
	var attack = available[randi() % available.size()]
	_execute_attack(attack)

func _get_available_abilities() -> Array[String]:
	var available = []
	for ability in _abilities:
		if _ability_cooldowns.get(ability, 0.0) <= 0.0:
			available.append(ability)
	return available

func _execute_attack(attack_name: String):
	if _owner.has_node("AnimationTree"):
		var anim_tree = _owner.get_node("AnimationTree")
		var state_machine = anim_tree.get("parameters/playback")
		if state_machine:
			state_machine.travel(attack_name)
	
	var cooldown = _get_attack_cooldown(attack_name)
	_ability_cooldowns[attack_name] = cooldown

func _get_attack_cooldown(attack_name: String) -> float:
	match attack_name:
		"heavy_cleave": return 3.0
		"ground_slam": return 4.0
		"shield_bash": return 2.0
		"rage_mode": return 10.0
		_: return 2.0

func try_parry() -> bool:
	if _parry_cooldown <= 0.0 and randf() < 0.3:
		_is_parrying = true
		_parry_cooldown = 2.0
		# Visual parry indicator
		return true
	return false

func _process(delta: float):
	super._process(delta)
	
	if _parry_cooldown > 0.0:
		_parry_cooldown -= delta
	
	if _is_parrying:
		# Parry window
		if _state_timer <= 0.0:
			_is_parrying = false