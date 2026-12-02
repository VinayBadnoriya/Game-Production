class_name FastTravel
extends Node

signal shrine_unlocked(shrine_id: String)
signal travel_started(from_shrine: String, to_shrine: String)
signal travel_completed(shrine_id: String)

static var _instance: FastTravel

var _shrines: Dictionary = {}
var _unlocked_shrines: Array[String] = []
var _current_shrine: String = ""
var _traveling: bool = false

func _enter_tree():
	_instance = self

func _ready():
	_load_shrine_data()

func _load_shrine_data():
	_shrines = {
		"shrine_ocean_start": {
			"name": {"en": "Ocean's Edge", "hi": "महासागर का किनारा"},
			"biome": "ocean",
			"position": Vector3(0, 5, 0),
			"connections": ["shrine_bridge_mid"],
			"unlocked": true
		},
		"shrine_bridge_mid": {
			"name": {"en": "Midway Shrine", "hi": "मध्य मार्ग तीर्थ"},
			"biome": "ocean",
			"position": Vector3(200, 10, 0),
			"connections": ["shrine_ocean_start", "shrine_beach_landing"],
			"unlocked": false
		},
		"shrine_beach_landing": {
			"name": {"en": "Beach Landing", "hi": "समुद्र तट लैंडिंग"},
			"biome": "beach",
			"position": Vector3(400, 5, 0),
			"connections": ["shrine_bridge_mid", "shrine_city_gate"],
			"unlocked": false
		},
		"shrine_city_gate": {
			"name": {"en": "City Gate", "hi": "नगर द्वार"},
			"biome": "city",
			"position": Vector3(500, 10, 100),
			"connections": ["shrine_beach_landing", "shrine_city_center", "shrine_palace_gate"],
			"unlocked": false
		},
		"shrine_city_center": {
			"name": {"en": "City Center", "hi": "नगर केंद्र"},
			"biome": "city",
			"position": Vector3(600, 15, 0),
			"connections": ["shrine_city_gate", "shrine_market", "shrine_temple"],
			"unlocked": false
		},
		"shrine_palace_gate": {
			"name": {"en": "Palace Gate", "hi": "महल द्वार"},
			"biome": "palace",
			"position": Vector3(700, 20, 0),
			"connections": ["shrine_city_gate", "shrine_palace_garden", "shrine_throne_room"],
			"unlocked": false
		},
		"shrine_throne_room": {
			"name": {"en": "Throne Room", "hi": "सिंहासन कक्ष"},
			"biome": "throne_room",
			"position": Vector3(800, 30, 0),
			"connections": ["shrine_palace_gate"],
			"unlocked": false
		}
	}
	
	# Unlock starting shrine
	unlock("shrine_ocean_start")

static func get_instance() -> FastTravel:
	return _instance

func unlock(shrine_id: String) -> bool:
	if not _shrines.has(shrine_id):
		return false
	
	if shrine_id in _unlocked_shrines:
		return true
	
	_unlocked_shrines.append(shrine_id)
	_shrines[shrine_id].unlocked = true
	
	shrine_unlocked.emit(shrine_id)
	return true

func can_travel_to(shrine_id: String) -> bool:
	return shrine_id in _unlocked_shrines

func get_unlocked_shrines() -> Array[String]:
	return _unlocked_shrines.duplicate()

func get_shrine_data(shrine_id: String) -> Dictionary:
	return _shrines.get(shrine_id, {})

func travel_to(shrine_id: String) -> bool:
	if not can_travel_to(shrine_id):
		return false
	
	if _traveling:
		return false
	
	var from_shrine = _current_shrine
	var to_shrine = shrine_id
	
	_traveling = true
	travel_started.emit(from_shrine, to_shrine)
	
	# Perform travel (fade out, move player, fade in)
	_perform_travel(from_shrine, to_shrine)
	
	return true

func _perform_travel(from_shrine: String, to_shrine: String):
	var to_data = _shrines[to_shrine]
	var player = get_tree().get_first_node_in_group("player")
	
	if not player:
		_traveling = false
		return
	
	# Fade out
	_get_tree().call_group("ui", "fade_out", 1.0)
	
	# Wait for fade
	var timer = SceneTreeTimer.new()
	timer.timeout = 1.0
	await timer
	
	# Move player
	player.global_position = to_data.position
	_current_shrine = to_shrine
	
	# Update biome
	BiomeManager.get_instance().load_biome(to_data.biome)
	
	# Fade in
	_get_tree().call_group("ui", "fade_in", 1.0)
	
	_traveling = false
	travel_completed.emit(to_shrine)

func set_current_shrine(shrine_id: String):
	if _shrines.has(shrine_id):
		_current_shrine = shrine_id
		if not can_travel_to(shrine_id):
			unlock(shrine_id)

func get_current_shrine() -> String:
	return _current_shrine

func is_traveling() -> bool:
	return _traveling

func get_save_data() -> Dictionary:
	return {
		"unlocked_shrines": _unlocked_shrines,
		"current_shrine": _current_shrine
	}

func load_save_data(data: Dictionary):
	_unlocked_shrines = data.get("unlocked_shrines", [])
	_current_shrine = data.get("current_shrine", "")
	
	for shrine_id in _unlocked_shrines:
		if _shrines.has(shrine_id):
			_shrines[shrine_id].unlocked = true