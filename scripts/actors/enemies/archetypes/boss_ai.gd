class_name BossAI
extends EnemyAI

var _phase: int = 1
var _phases: Array[Dictionary] = []
var _phase_health_thresholds: Array[float] = []
var _abilities: Array[String] = []
var _ability_cooldowns: Dictionary = {}
var _phase_transition_triggered: Array[bool] = []

func setup(owner: CharacterBody3D, enemy_data: Dictionary, navigation: NavigationAgent3D, patrol_points: Array[Vector3] = []):
	super.setup(owner, enemy_data, navigation, patrol_points)
	
	_phases = enemy_data.get("phases", [])
	
	for i in range(_phases.size()):
		var phase = _phases[i]
		var threshold = phase.get("threshold", 0.0)
		_phase_health_thresholds.append(threshold)
		_phase_transition_triggered.append(false)
	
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
	
	var mult = phase_data.get("stat_mult", 1.0)
	if mult != 1.0:
		_owner.max_health *= mult
		_owner.health *= mult
	
	var horror_event = phase_data.get("horror_event", "")
	if horror_event != "":
		HorrorDirector.get_instance().trigger_event(horror_event)
	
	var phase_name = phase_data.get("name", "Phase %d" % phase)
	AnnouncePhaseChange(phase_name)

func AnnouncePhaseChange(phase_name: String):
	# UI announcement, screen effect, voice line
	pass

func _process(delta: float):
	super._process(delta)
	
	for ability in _ability_cooldowns:
		if _ability_cooldowns[ability] > 0.0:
			_ability_cooldowns[ability] -= delta
	
	_check_phase_transitions()

func _check_phase_transitions():
	if _phase >= _phases.size():
		return
	
	var health_pct = _owner.health / _owner.max_health
	
	for i in range(_phase, _phases.size()):
		if not _phase_transition_triggered[i]:
			var threshold = _phase_health_thresholds[i]
			if health_pct <= threshold:
				_phase_transition_triggered[i] = true
				_apply_phase(i + 1)
				break

func _perform_attack():
	if _state != "attack":
		return
	
	var available = _get_available_abilities()
	if available.size() == 0:
		return
	
	var attack = _select_boss_attack(available)
	_execute_attack(attack)

func _get_available_abilities() -> Array[String]:
	var available = []
	for ability in _abilities:
		if _ability_cooldowns.get(ability, 0.0) <= 0.0:
			available.append(ability)
	return available

func _select_boss_attack(available: Array[String]) -> String:
	# Boss AI: more strategic
	var distance = _get_distance_to_target()
	
	# Prefer ranged attacks at distance
	if distance > 10.0:
		for a in ["venom_spit", "miasma_cloud", "summon_nagas"]:
			if a in available:
				return a
	
	# Prefer AoE when player is close and not moving
	if distance < 5.0:
		for a in ["coil_crush", "tail_sweep", "devour"]:
			if a in available:
				return a
	
	return available[randi() % available.size()]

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
		"venom_spit": return 3.0
		"coil_crush": return 5.0
		"summon_nagas": return 10.0
		"miasma_cloud": return 8.0
		"tail_sweep": return 4.0
		"devour": return 6.0
		_: return 4.0

func get_current_phase() -> int:
	return _phase

func get_phase_count() -> int:
	return _phases.size()