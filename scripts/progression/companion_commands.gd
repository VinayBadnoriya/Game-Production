class_name CompanionCommands
extends Node

signal command_unlocked(command_id: String)
signal command_used(command_id: String, target: Vector3)

static var _instance: CompanionCommands

var _commands: Dictionary = {}
var _unlocked_commands: Array[String] = []
var _command_cooldowns: Dictionary = {}
var _active_companions: Array[String] = []

func _enter_tree():
	_instance = self

func _ready():
	_load_commands()

func _load_commands():
	_commands = {
		"lakshmana_aggressive": {
			"name": {"en": "Lakshmana: Aggressive", "hi": "लक्ष्मण: आक्रामक"},
			"description": {"en": "Lakshmana focuses on offense, drawing enemy aggro."},
			"companion": "lakshmana",
			"type": "stance",
			"effect": "aggressive",
			"cooldown": 5.0,
			"unlock_condition": "act1_complete"
		},
		"lakshmana_defensive": {
			"name": {"en": "Lakshmana: Defensive", "hi": "लक्ष्मण: रक्षात्मक"},
			"description": {"en": "Lakshmana protects Rama, intercepting attacks."},
			"companion": "lakshmana",
			"type": "stance",
			"effect": "defensive",
			"cooldown": 5.0,
			"unlock_condition": "act1_complete"
		},
		"hanuman_scout": {
			"name": {"en": "Hanuman: Scout", "hi": "हनुमान: स्काउट"},
			"description": {"en": "Hanuman flies ahead, revealing enemies and secrets."},
			"companion": "hanuman",
			"type": "ability",
			"effect": "scout",
			"duration": 30.0,
			"cooldown": 60.0,
			"unlock_condition": "meet_hanuman"
		},
		"hanuman_smash": {
			"name": {"en": "Hanuman: Smash", "hi": "हनुमान: प्रहार"},
			"description": {"en": "Hanuman leaps and slams the ground, stunning enemies in radius."},
			"companion": "hanuman",
			"type": "ability",
			"effect": "ground_slam",
			"radius": 10.0,
			"damage": 200,
			"stun_duration": 3.0,
			"cooldown": 45.0,
			"unlock_condition": "act2_complete"
		},
		"hanuman_summon": {
			"name": {"en": "Hanuman: Summon", "hi": "हनुमान: आह्वान"},
			"description": {"en": "Hanuman joins combat directly for a duration."},
			"companion": "hanuman",
			"type": "ability",
			"effect": "summon",
			"duration": 20.0,
			"cooldown": 120.0,
			"unlock_condition": "act3_complete"
		},
		"vanara_flank": {
			"name": {"en": "Vanara Squad: Flank", "hi": "वानर दल: पार्श्व आक्रमण"},
			"description": {"en": "Vanaras attack enemies from behind, dealing bonus damage."},
			"companion": "vanara_squad",
			"type": "ability",
			"effect": "flank",
			"damage_mult": 2.0,
			"duration": 10.0,
			"cooldown": 30.0,
			"unlock_condition": "rescue_vanaras"
		},
		"vanara_distract": {
			"name": {"en": "Vanara Squad: Distract", "hi": "वानर दल: ध्यान भटकाओ"},
			"description": {"en": "Vanaras create noise and illusions, drawing enemy attention."},
			"companion": "vanara_squad",
			"type": "ability",
			"effect": "distract",
			"duration": 15.0,
			"cooldown": 40.0,
			"unlock_condition": "rescue_vanaras"
		}
	}

static func get_instance() -> CompanionCommands:
	return _instance

func unlock(command_id: String) -> bool:
	if not _commands.has(command_id):
		return false
	
	if command_id in _unlocked_commands:
		return true
	
	_unlocked_commands.append(command_id)
	command_unlocked.emit(command_id)
	
	# Auto-add companion if new
	var companion = _commands[command_id].get("companion", "")
	if companion != "" and companion not in _active_companions:
		_active_companions.append(companion)
	
	return true

func is_unlocked(command_id: String) -> bool:
	return command_id in _unlocked_commands

func get_unlocked_commands() -> Array[String]:
	return _unlocked_commands.duplicate()

func use_command(command_id: String, target: Vector3 = Vector3.ZERO) -> bool:
	if not is_unlocked(command_id):
		return false
	
	if _command_cooldowns.get(command_id, 0.0) > 0.0:
		return false
	
	var command = _commands[command_id]
	var cooldown = command.get("cooldown", 0.0)
	_command_cooldowns[command_id] = cooldown
	
	_execute_command(command_id, command, target)
	command_used.emit(command_id, target)
	return true

func _execute_command(command_id: String, command: Dictionary, target: Vector3):
	var companion = command.get("companion", "")
	var effect = command.get("effect", "")
	
	match effect:
		"aggressive":
			_set_companion_stance(companion, "aggressive")
		"defensive":
			_set_companion_stance(companion, "defensive")
		"scout":
			_activate_scout(companion, command.get("duration", 30.0))
		"ground_slam":
			_activate_ground_slam(companion, target, command.get("radius", 10.0), command.get("damage", 200), command.get("stun_duration", 3.0))
		"summon":
			_summon_companion(companion, command.get("duration", 20.0))
		"flank":
			_activate_flank(companion, command.get("damage_mult", 2.0), command.get("duration", 10.0))
		"distract":
			_activate_distract(companion, command.get("duration", 15.0))
		_:
			pass

func _set_companion_stance(companion: String, stance: String):
	# Set AI stance for companion
	pass

func _activate_scout(companion: String, duration: float):
	# Send companion to scout area
	pass

func _activate_ground_slam(companion: String, target: Vector3, radius: float, damage: float, stun: float):
	# Companion performs ground slam
	pass

func _summon_companion(companion: String, duration: float):
	# Companion joins player in combat
	pass

func _activate_flank(companion: String, damage_mult: float, duration: float):
	# Vanara squad flanks enemies
	pass

func _activate_distract(companion: String, duration: float):
	# Vanara squad distracts enemies
	pass

func get_command_data(command_id: String) -> Dictionary:
	var cmd = _commands.get(command_id, {}).duplicate()
	cmd.unlocked = command_id in _unlocked_commands
	cmd.cooldown_remaining = _command_cooldowns.get(command_id, 0.0)
	return cmd

func get_all_commands() -> Array[Dictionary]:
	var arr = []
	for id in _commands:
		arr.append(get_command_data(id))
	return arr

func get_commands_for_companion(companion: String) -> Array[Dictionary]:
	var arr = []
	for id in _commands:
		if _commands[id].get("companion") == companion:
			arr.append(get_command_data(id))
	return arr

func get_cooldown_remaining(command_id: String) -> float:
	return _command_cooldowns.get(command_id, 0.0)

func _process(delta: float):
	for id in _command_cooldowns:
		_command_cooldowns[id] -= delta
		if _command_cooldowns[id] <= 0.0:
			_command_cooldowns.erase(id)

func get_save_data() -> Dictionary:
	return {
		"unlocked_commands": _unlocked_commands,
		"active_companions": _active_companions,
		"command_cooldowns": _command_cooldowns
	}

func load_save_data(data: Dictionary):
	_unlocked_commands = data.get("unlocked_commands", [])
	_active_companions = data.get("active_companions", [])
	_command_cooldowns = data.get("command_cooldowns", {})