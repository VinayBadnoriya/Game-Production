extends GutTest

var act1_ocean
var mock_game_manager
var mock_mythology_db

func before_each():
	act1_ocean = Act1Ocean.new()
	
	# Mock GameManager
	mock_game_manager = {
		complete_act: func(act_index: int):
			pass
	}
	GameManager._instance = mock_game_manager
	
	# Mock MythologyDatabase
	mock_mythology_db = MythologyDatabase.new()
	MythologyDatabase._instance = mock_mythology_db

func after_each():
	act1_ocean.queue_free()

func test_wave_progression_increments_progress():
	act1_ocean._total_waves = 3
	act1_ocean._bridge_progress = 0.0
	act1_ocean._current_wave = 1
	
	# Mock the signal emission
	var progress_emitted = []
	act1_ocean.bridge_building_progress.connect(func(progress):
		progress_emitted.append(progress)
	)
	
	# Call wave completion
	act1_ocean._on_wave_completed()
	
	# Progress should be 1/3 after first wave
	assert_gt(progress_emitted.size(), 0)
	assert_approx(progress_emitted[0], 1.0/3.0, 0.01)

func test_wave_progression_shows_next_segment():
	act1_ocean._bridge_segments = []
	var mock_segment = Node3D.new()
	mock_segment.visible = false
	act1_ocean._bridge_segments.append(mock_segment)
	
	act1_ocean._current_wave = 1
	act1_ocean._on_wave_completed()
	
	assert_true(mock_segment.visible)

func test_surasa_spawn_after_waves():
	act1_ocean._total_waves = 2
	act1_ocean._current_wave = 2
	act1_ocean._bridge_progress = 1.0
	
	# Mock DialogueSystem
	var dialogue_played = []
	DialogueSystem.play = func(id: String):
		dialogue_played.append(id)
	
	# Mock surasa spawn
	var surasa_spawned = false
	ResourceLoader.load = func(path: String):
		if path == "res://scenes/actors/bosses/surasa.tscn":
			return PackedScene.new()
		return null
	
	var original_find = get_tree().root.find_child
	get_tree().root.find_child = func(name: String, recursive: bool, owned: bool):
		if name == "surasa_spawn":
			var node = Node3D.new()
			return node
		return null
	
	act1_ocean._on_bridge_complete()
	await get_tree().create_timer(0.1).timeout
	
	# Should play bridge complete dialogue
	assert_true("dialogue_act1_bridge_complete" in dialogue_played)

func test_act_completion_on_surasa_defeat():
	var act_completed = false
	act1_ocean.act_completed.connect(func():
		act_completed = true
	)
	
	act1_ocean.on_surasa_defeated()
	await get_tree().create_timer(0.1).timeout
	
	assert_true(act_completed)

func test_save_load_data():
	act1_ocean._bridge_progress = 0.5
	act1_ocean._current_wave = 2
	act1_ocean._surasa_spawned = true
	
	var data = act1_ocean.get_save_data()
	assert_eq(data.bridge_progress, 0.5)
	assert_eq(data.current_wave, 2)
	assert_true(data.surasa_spawned)
	
	# Reset and load
	act1_ocean._bridge_progress = 0.0
	act1_ocean._current_wave = 0
	act1_ocean._surasa_spawned = false
	act1_ocean.load_save_data(data)
	
	assert_eq(act1_ocean._bridge_progress, 0.5)
	assert_eq(act1_ocean._current_wave, 2)
	assert_true(act1_ocean._surasa_spawned)