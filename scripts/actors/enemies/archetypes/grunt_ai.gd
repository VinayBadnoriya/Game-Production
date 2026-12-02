class_name GruntAI
extends EnemyAI

var _attack_cooldown: float = 0.0
var _attack_pattern: Array[String] = ["claw_swipe", "claw_swipe", "leap_attack"]
var _pattern_index: int = 0

func _ready():
	_attack_cooldown = 1.5

func _process(delta: float):
	super._process(delta)
	
	if _attack_cooldown > 0.0:
		_attack_cooldown -= delta

func _perform_attack():
	if _attack_cooldown <= 0.0 and _state == "attack":
		var attack = _attack_pattern[_pattern_index]
		_pattern_index = (_pattern_index + 1) % _attack_pattern.size()
		
		_execute_attack(attack)
		_attack_cooldown = _get_attack_cooldown(attack)

func _execute_attack(attack_name: String):
	# Trigger attack animation
	if _owner.has_node("AnimationTree"):
		var anim_tree = _owner.get_node("AnimationTree")
		var state_machine = anim_tree.get("parameters/playback")
		if state_machine:
			state_machine.travel(attack_name)
	
	# Activate hitbox
	# This would be handled by HitboxHurtbox component

func _get_attack_cooldown(attack_name: String) -> float:
	match attack_name:
		"claw_swipe": return 1.0
		"leap_attack": return 2.5
		_: return 1.5

func _get_state_duration(state: String) -> float:
	match state:
		"attack": return 1.5
		_: return super._get_state_duration(state)