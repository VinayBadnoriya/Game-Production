class_name Act1Ocean
extends Node

signal act_completed()
signal bridge_building_progress(progress: float)
signal wave_completed(wave: int)
signal surasa_defeated()

var _bridge_progress: float = 0.0
var _current_wave: int = 0
var _total_waves: int = 3
var _wave_enemies: Array[Dictionary] = []
var _surasa_spawned: bool = false
var _bridge_segments: Array[Node3D] = []
var _spawned_enemies: Array[Node] = []

func _ready():
	_setup_bridge_building()
	_setup_waves()
	_setup_surasa_trigger()

func _setup_bridge_building():
	# Bridge building is a timed defense sequence
	# Player must protect Vanaras building the bridge
	_bridge_progress = 0.0
	_bridge_segments = []
	
	# Find bridge segment markers in scene
	var bridge_root = get_tree().root.find_child("BridgeSegments", true, false)
	if bridge_root:
		for child in bridge_root.get_children():
			if child is Node3D:
				_bridge_segments.append(child)
				child.visible = false

func _setup_waves():
	_wave_enemies = [
		{"enemies": ["rakshasa_scout", "rakshasa_scout"], "spawn_points": ["spawn_left", "spawn_right"]},
		{"enemies": ["rakshasa_scout", "rakshasa_scout", "rakshasa_warrior"], "spawn_points": ["spawn_left", "spawn_center", "spawn_right"]},
		{"enemies": ["rakshasa_warrior", "rakshasa_warrior", "rakshasa_elite"], "spawn_points": ["spawn_left", "spawn_center", "spawn_right"]}
	]

func _setup_surasa_trigger():
	# Surasa appears after all waves defeated and bridge complete
	pass

func start_act():
	_start_bridge_building()

func _start_bridge_building():
	# Show bridge building UI
	get_tree().call_group("ui", "show_bridge_ui", true)
	
	# Start first wave after delay
	await get_tree().create_timer(5.0).timeout
	
	_start_wave(1)

func _start_wave(wave: int):
	_current_wave = wave
	var wave_data = _wave_enemies[wave - 1]
	
	# Clear previous wave enemies
	_clear_spawned_enemies()
	
	# Spawn enemies
	for i in range(wave_data.enemies.size()):
		var enemy_id = wave_data.enemies[i]
		var spawn_point = wave_data.spawn_points[i % wave_data.spawn_points.size()]
		_spawn_enemy(enemy_id, spawn_point)
	
	# Update UI
	get_tree().call_group("ui", "show_wave_banner", "Wave %d / %d" % [wave, _total_waves])

func _spawn_enemy(enemy_id: String, spawn_point_name: String):
	var spawn_point = get_tree().root.find_child(spawn_point_name, true, false)
	if not spawn_point:
		return
	
	var enemy_scene = ResourceLoader.load("res://scenes/actors/enemies/base_enemy.tscn")
	if not enemy_scene:
		return
	
	var enemy = enemy_scene.instantiate()
	get_tree().root.add_child(enemy)
	enemy.global_position = spawn_point.global_position
	
	# Setup enemy AI
	var enemy_data = MythologyDatabase.get_instance().get_enemy(enemy_id)
	if enemy_data:
		enemy.setup(enemy_data)
	
	# Track enemy for wave completion
	_spawned_enemies.append(enemy)
	enemy.died.connect(func(): _on_enemy_died(enemy))

func _clear_spawned_enemies():
	for enemy in _spawned_enemies:
		if enemy and enemy.is_inside_tree():
			enemy.queue_free()
	_spawned_enemies.clear()

func _on_enemy_died(enemy):
	_spawned_enemies.erase(enemy)
	_check_wave_completion()

func on_enemy_defeated(enemy_id: String):
	# Legacy method - kept for compatibility
	_check_wave_completion()

func _check_wave_completion():
	if _spawned_enemies.size() == 0 and _current_wave > 0:
		_on_wave_completed()

func _on_wave_completed():
	wave_completed.emit(_current_wave)
	
	# Advance bridge progress
	_bridge_progress += 1.0 / _total_waves
	bridge_building_progress.emit(_bridge_progress)
	
	# Show next bridge segment
	if _current_wave - 1 < _bridge_segments.size():
		_bridge_segments[_current_wave - 1].visible = true
	
	if _current_wave >= _total_waves:
		_on_bridge_complete()
	else:
		# Start next wave after delay
		await get_tree().create_timer(8.0).timeout
		_start_wave(_current_wave + 1)

func _on_bridge_complete():
	get_tree().call_group("ui", "show_bridge_ui", false)
	get_tree().call_group("ui", "show_cinematic", "bridge_complete")
	
	# Play dialogue - use DialogueManager if available
	# if DialogueManager.has_method("play"):
	# 	DialogueManager.play("dialogue_act1_bridge_complete")
	
	# Trigger Surasa encounter after cinematic
	await get_tree().create_timer(3.0).timeout
	
	_spawn_surasa()

func _spawn_surasa():
	var surasa_data = MythologyDatabase.get_instance().get_enemy("surasa")
	if not surasa_data:
		return
	
	var spawn_point = get_tree().root.find_child("surasa_spawn", true, false)
	if not spawn_point:
		return
	
	var surasa_scene = ResourceLoader.load("res://scenes/actors/bosses/surasa.tscn")
	if not surasa_scene:
		return
	
	var surasa = surasa_scene.instantiate()
	get_tree().root.add_child(surasa)
	surasa.global_position = spawn_point.global_position
	surasa.setup(surasa_data)
	
	_surasa_spawned = true
	
	# Play boss intro dialogue - commented out as DialogueManager not implemented
	# if DialogueManager.has_method("play"):
	# 	DialogueManager.play("dialogue_surasa_intro")

func on_surasa_defeated():
	surasa_defeated.emit()
	
	# Complete act
	await get_tree().create_timer(2.0).timeout
	
	act_completed.emit()
	GameManager.get_instance().complete_act(1)

func get_save_data() -> Dictionary:
	return {
		"bridge_progress": _bridge_progress,
		"current_wave": _current_wave,
		"surasa_spawned": _surasa_spawned,
		"surasa_defeated": _surasa_spawned # Would track separately
	}

func load_save_data(data: Dictionary):
	_bridge_progress = data.get("bridge_progress", 0.0)
	_current_wave = data.get("current_wave", 0)
	_surasa_spawned = data.get("surasa_spawned", false)