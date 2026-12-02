extends GutTest

var game_manager

func before_each():
	game_manager = GameManager.get_instance()
	game_manager.current_act = 1
	game_manager.completed_acts = []
	game_manager.unlocked_acts = [1]
	game_manager.game_flags = {}
	game_manager.playtime = 0.0

func test_game_manager_singleton_exists():
	assert_not_null(game_manager)
	assert_true(game_manager.is_instance_valid())

func test_new_game_initializes_state():
	var err = game_manager.new_game(0)
	assert_eq(err, Error.OK)
	assert_eq(game_manager.current_act, 1)
	assert_eq(game_manager.completed_acts.size(), 0)
	assert_eq(game_manager.unlocked_acts, [1])
	assert_eq(game_manager.playtime, 0.0)

func test_complete_act_unlocks_next():
	game_manager.complete_act(1)
	assert_true(game_manager.is_act_completed(1))
	assert_true(game_manager.is_act_unlocked(2))
	assert_false(game_manager.is_act_unlocked(3))

func test_complete_act_multiple():
	game_manager.complete_act(1)
	game_manager.complete_act(2)
	assert_true(game_manager.is_act_completed(1))
	assert_true(game_manager.is_act_completed(2))
	assert_true(game_manager.is_act_unlocked(3))

func test_flags():
	game_manager.set_flag("test_flag", true)
	assert_true(game_manager.get_flag("test_flag"))
	assert_false(game_manager.get_flag("nonexistent", false))
	assert_true(game_manager.has_flag("test_flag"))
	assert_false(game_manager.has_flag("nonexistent"))

func test_playtime_accumulates():
	game_manager.is_paused = false
	game_manager.playtime = 0.0
	# Simulate process ticks
	game_manager._process(1.0)
	game_manager._process(2.0)
	assert_eq(game_manager.playtime, 3.0)

func test_pause_toggles():
	assert_false(game_manager.is_paused)
	game_manager.toggle_pause()
	assert_true(game_manager.is_paused)
	game_manager.toggle_pause()
	assert_false(game_manager.is_paused)