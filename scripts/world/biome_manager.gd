class_name BiomeManager
extends Node

signal biome_loaded(biome_id: String)
signal biome_unloaded(biome_id: String)
signal biome_loading_progress(biome_id: String, progress: float)

static var _instance: BiomeManager

var _current_biome: String = ""
var _loaded_biomes: Dictionary = {}
var _biome_data: Dictionary = {}
var _streaming_enabled: bool = true
var _load_distance: float = 100.0
var _unload_distance: float = 150.0

func _enter_tree():
	_instance = self

func _ready():
	_load_biome_index()

func _load_biome_index():
	# Load biome definitions from data/world/biomes.json
	_biome_data = {
		"ocean": {
			"scene": "res://scenes/world/biomes/ocean_biome.tscn",
			"bounds": {"min": Vector3(-500, -50, -500), "max": Vector3(500, 50, 500)},
			"ambient_light": Color(0.3, 0.4, 0.6),
			"fog_density": 0.02,
			"music": "res://assets/music/ocean.ogg",
			"horror_modifier": 0.2
		},
		"beach": {
			"scene": "res://scenes/world/biomes/beach_biome.tscn",
			"bounds": {"min": Vector3(-300, -10, -300), "max": Vector3(300, 50, 300)},
			"ambient_light": Color(0.8, 0.7, 0.5),
			"fog_density": 0.01,
			"music": "res://assets/music/beach.ogg",
			"horror_modifier": 0.3
		},
		"city": {
			"scene": "res://scenes/world/biomes/city_biome.tscn",
			"bounds": {"min": Vector3(-400, -20, -400), "max": Vector3(400, 100, 400)},
			"ambient_light": Color(0.4, 0.3, 0.3),
			"fog_density": 0.03,
			"music": "res://assets/music/city.ogg",
			"horror_modifier": 0.5
		},
		"palace": {
			"scene": "res://scenes/world/biomes/palace_biome.tscn",
			"bounds": {"min": Vector3(-200, -10, -200), "max": Vector3(200, 80, 200)},
			"ambient_light": Color(0.6, 0.4, 0.2),
			"fog_density": 0.02,
			"music": "res://assets/music/palace.ogg",
			"horror_modifier": 0.6
		},
		"throne_room": {
			"scene": "res://scenes/world/biomes/throne_room.tscn",
			"bounds": {"min": Vector3(-100, -10, -100), "max": Vector3(100, 50, 100)},
			"ambient_light": Color(0.2, 0.1, 0.1),
			"fog_density": 0.05,
			"music": "res://assets/music/throne.ogg",
			"horror_modifier": 1.0
		}
	}

static func get_instance() -> BiomeManager:
	return _instance

func load_biome(biome_id: String, additive: bool = false) -> bool:
	if not _biome_data.has(biome_id):
		push_error("BiomeManager: Unknown biome: %s" % biome_id)
		return false
	
	if _loaded_biomes.has(biome_id) and _loaded_biomes[biome_id].is_loaded:
		_current_biome = biome_id
		return true
	
	var biome_info = _biome_data[biome_id]
	var scene_path = biome_info.scene
	
	# Load scene asynchronously
	var loader = ResourceLoader.load_threaded_request(scene_path)
	
	# For now, load synchronously
	var scene = ResourceLoader.load(scene_path)
	if not scene:
		push_error("BiomeManager: Failed to load biome scene: %s" % scene_path)
		return false
	
	var instance = scene.instantiate()
	get_tree().root.add_child(instance)
	
	_loaded_biomes[biome_id] = {
		"instance": instance,
		"data": biome_info,
		"is_loaded": true,
		"load_time": Time.get_ticks_msec()
	}
	
	if not additive:
		_unload_other_biomes(biome_id)
	
	_current_biome = biome_id
	_apply_biome_settings(biome_info)
	
	biome_loaded.emit(biome_id)
	return true

func _unload_other_biomes(keep_biome: String):
	var to_unload = []
	for biome_id in _loaded_biomes:
		if biome_id != keep_biome:
			to_unload.append(biome_id)
	
	for biome_id in to_unload:
		unload_biome(biome_id)

func unload_biome(biome_id: String):
	if not _loaded_biomes.has(biome_id):
		return
	
	var biome = _loaded_biomes[biome_id]
	if biome.instance and biome.instance.is_inside_tree():
		biome.instance.queue_free()
	
	_loaded_biomes.erase(biome_id)
	biome_unloaded.emit(biome_id)

func _apply_biome_settings(biome_info: Dictionary):
	# Apply ambient light, fog, music, etc.
	var world_env = get_tree().root.get_world_3d().environment
	if world_env:
		if biome_info.has("ambient_light"):
			world_env.environment_ambient_light = biome_info.ambient_light
		if biome_info.has("fog_density"):
			world_env.environment_fog_density = biome_info.fog_density
	
	# Set horror modifier
	HorrorDirector.get_instance().set_intensity_override(biome_info.get("horror_modifier", 0.0))
	
	# Play biome music
	AudioManager.get_instance().play_music(biome_info.get("music", ""), 1.0)

func get_current_biome() -> String:
	return _current_biome

func get_biome_data(biome_id: String) -> Dictionary:
	return _biome_data.get(biome_id, {})

func is_biome_loaded(biome_id: String) -> bool:
	return _loaded_biomes.has(biome_id) and _loaded_biomes[biome_id].is_loaded

func update_streaming(player_position: Vector3):
	if not _streaming_enabled:
		return
	
	# Load nearby biomes, unload distant ones
	for biome_id in _biome_data:
		var biome = _biome_data[biome_id]
		var bounds = biome.get("bounds", {})
		if bounds.is_empty():
			continue
		
		var center = (bounds.min + bounds.max) * 0.5
		var distance = player_position.distance_to(center)
		var size = (bounds.max - bounds.min).length() * 0.5
		
		if distance < _load_distance + size and not is_biome_loaded(biome_id):
			load_biome(biome_id, true)
		elif distance > _unload_distance + size and is_biome_loaded(biome_id) and biome_id != _current_biome:
			unload_biome(biome_id)