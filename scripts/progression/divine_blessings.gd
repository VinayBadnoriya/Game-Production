class_name DivineBlessings
extends Node

signal blessing_activated(blessing_id: String)
signal blessing_unlocked(blessing_id: String)
signal blessing_swapped(old: String, new: String)

static var _instance: DivineBlessings

var _blessings: Dictionary = {}
var _unlocked_blessings: Array[String] = []
var _active_blessing: String = "surya"
var _swap_cooldown: float = 0.0
var _swap_cooldown_duration: float = 30.0
var _mythology_db: MythologyDatabase

func _enter_tree():
	_instance = self

func _ready():
	_mythology_db = MythologyDatabase.get_instance()
	_load_blessings()
	unlock("surya") # Start with Surya

func _load_blessings():
	_blessings = {
		"agni": {
			"name": {"en": "Agni's Blessing", "hi": "अग्नि का आशीर्वाद"},
			"description": {"en": "Fire damage +50%, attacks apply Burn. Immune to fire."},
			"effects": {
				"fire_damage_mult": 1.5,
				"burn_chance": 0.3,
				"fire_immunity": true,
				"light_radius": 1.5
			},
			"unlock_condition": "defeat_surasa",
			"icon": "res://assets/ui/icons/blessing_agni.png"
		},
		"vayu": {
			"name": {"en": "Vayu's Blessing", "hi": "वायु का आशीर्वाद"},
			"description": {"en": "Movement speed +30%, dodge distance +50%, fall damage immunity. Double jump."},
			"effects": {
				"move_speed_mult": 1.3,
				"dodge_distance_mult": 1.5,
				"fall_damage_immunity": true,
				"double_jump": true,
				"stamina_regen_mult": 1.2
			},
			"unlock_condition": "reach_city",
			"icon": "res://assets/ui/icons/blessing_vayu.png"
		},
		"varuna": {
			"name": {"en": "Varuna's Blessing", "hi": "वरुण का आशीर्वाद"},
			"description": {"en": "Water breathing, swim speed +100%, healing +50%, poison immunity. Sanity regen in water."},
			"effects": {
				"water_breathing": true,
				"swim_speed_mult": 2.0,
				"healing_received_mult": 1.5,
				"poison_immunity": true,
				"sanity_regen_in_water": 10.0
			},
			"unlock_condition": "complete_act2",
			"icon": "res://assets/ui/icons/blessing_varuna.png"
		},
		"surya": {
			"name": {"en": "Surya's Blessing", "hi": "सूर्य का आशीर्वाद"},
			"description": {"en": "Divine damage +100%, horror intensity -50%, sanity drain -75%. Reveals hidden enemies."},
			"effects": {
				"divine_damage_mult": 2.0,
				"horror_intensity_reduction": 0.5,
				"sanity_drain_reduction": 0.75,
				"reveal_hidden": true,
				"undead_damage_mult": 2.0
			},
			"unlock_condition": "start_game",
			"icon": "res://assets/ui/icons/blessing_surya.png"
		}
	}

static func get_instance() -> DivineBlessings:
	return _instance

func unlock(blessing_id: String) -> bool:
	if not _blessings.has(blessing_id):
		return false
	
	if blessing_id in _unlocked_blessings:
		return true
	
	_unlocked_blessings.append(blessing_id)
	blessing_unlocked.emit(blessing_id)
	
	# If first blessing, activate it
	if _active_blessing == "":
		set_active(blessing_id)
	
	return true

func is_unlocked(blessing_id: String) -> bool:
	return blessing_id in _unlocked_blessings

func get_unlocked_blessings() -> Array[String]:
	return _unlocked_blessings.duplicate()

func set_active(blessing_id: String) -> bool:
	if not is_unlocked(blessing_id):
		return false
	
	if _swap_cooldown > 0.0:
		return false
	
	if _active_blessing == blessing_id:
		return true
	
	var old = _active_blessing
	_active_blessing = blessing_id
	_swap_cooldown = _swap_cooldown_duration
	
	blessing_activated.emit(blessing_id)
	
	if old != "":
		blessing_swapped.emit(old, blessing_id)
	
	_apply_blessing_effects()
	return true

func get_active() -> String:
	return _active_blessing

func get_active_effects() -> Dictionary:
	if not _blessings.has(_active_blessing):
		return {}
	return _blessings[_active_blessing].get("effects", {})

func get_blessing_data(blessing_id: String) -> Dictionary:
	return _blessings.get(blessing_id, {})

func get_all_blessings() -> Array[Dictionary]:
	var arr = []
	for id in _blessings:
		var b = _blessings[id].duplicate()
		b.id = id
		b.unlocked = id in _unlocked_blessings
		b.active = id == _active_blessing
		b.can_swap = _swap_cooldown <= 0.0
		arr.append(b)
	return arr

func _apply_blessing_effects():
	var player = get_tree().get_first_node_in_group("player")
	if not player:
		return
	
	var effects = get_active_effects()
	
	# Apply effects to player
	# This would modify player stats, combat component, movement, etc.
	pass

func get_swap_cooldown() -> float:
	return _swap_cooldown

func _process(delta: float):
	if _swap_cooldown > 0.0:
		_swap_cooldown -= delta

func check_unlock_conditions():
	# Check conditions for unlocking blessings
	# This would be called on major game events
	pass

func get_save_data() -> Dictionary:
	return {
		"unlocked_blessings": _unlocked_blessings,
		"active_blessing": _active_blessing,
		"swap_cooldown": _swap_cooldown
	}

func load_save_data(data: Dictionary):
	_unlocked_blessings = data.get("unlocked_blessings", ["surya"])
	_active_blessing = data.get("active_blessing", "surya")
	_swap_cooldown = data.get("swap_cooldown", 0.0)
	
	_apply_blessing_effects()