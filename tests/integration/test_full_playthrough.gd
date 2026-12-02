extends GutTest

var game_manager
var horror_director
var save_system

func before_each():
	game_manager = GameManager.get_instance()
	horror_director = HorrorDirector.get_instance()
	save_system = SaveSystem.get_instance()
	
	# Reset to clean state
	game_manager.new_game(0)
	horror_director.reset()

func test_new_game_initializes():
	assert_eq(game_manager.current_act, 1)
	assert_true(game_manager.is_act_unlocked(1))
	assert_false(game_manager.is_act_unlocked(2))
	assert_eq(game_manager.playtime, 0.0)

func test_complete_act1_unlocks_act2():
	game_manager.complete_act(1)
	assert_true(game_manager.is_act_completed(1))
	assert_true(game_manager.is_act_unlocked(2))
	assert_false(game_manager.is_act_unlocked(3))

func test_save_load_roundtrip():
	# Modify some state
	game_manager.current_act = 2
	game_manager.set_flag("test_flag", "test_value")
	game_manager.complete_act(1)
	
	# Save
	var err = game_manager.save_game(0)
	assert_eq(err, Error.OK)
	assert_true(save_system.has_save(0))
	
	# New game to reset
	game_manager.new_game(1)
	assert_eq(game_manager.current_act, 1)
	
	# Load
	err = game_manager.load_game(0)
	assert_eq(err, Error.OK)
	assert_eq(game_manager.current_act, 2)
	assert_true(game_manager.has_flag("test_flag"))
	assert_eq(game_manager.get_flag("test_flag"), "test_value")
	assert_true(game_manager.is_act_completed(1))

func test_horror_director_time_cycle():
	# Start at day
	horror_director.set_time_of_day(HorrorDirector.TimeOfDay.DAY)
	assert_false(horror_director.is_night())
	
	# Advance to night
	horror_director.set_time_of_day(HorrorDirector.TimeOfDay.NIGHT)
	assert_true(horror_director.is_night())
	
	# Intensity should be higher at night
	var day_intensity = 0.0
	horror_director.set_time_of_day(HorrorDirector.TimeOfDay.DAY)
	for i in range(10):
		horror_director._process(0.1)
	day_intensity = horror_director.get_horror_intensity()
	
	var night_intensity = 0.0
	horror_director.set_time_of_day(HorrorDirector.TimeOfDay.NIGHT)
	for i in range(10):
		horror_director._process(0.1)
	night_intensity = horror_director.get_horror_intensity()
	
	assert_gt(night_intensity, day_intensity)

func test_sanity_drain_and_restore():
	var sanity_system = SanitySystem.new()
	sanity_system.max_sanity = 100.0
	sanity_system._current_sanity = 100.0
	
	# Drain
	sanity_system.drain(30)
	assert_eq(sanity_system.get_sanity(), 70)
	
	# Restore
	sanity_system.restore(20)
	assert_eq(sanity_system.get_sanity(), 90)
	
	# Clamp
	sanity_system.drain(200)
	assert_eq(sanity_system.get_sanity(), 0)
	sanity_system.restore(200)
	assert_eq(sanity_system.get_sanity(), 100)

func test_skill_tree_progression():
	var skill_tree = SkillTree.get_instance()
	skill_tree._unlocked_skills.clear()
	skill_tree._available_points = 3
	
	# Unlock first skill
	assert_true(skill_tree.can_unlock("perfect_parry"))
	assert_true(skill_tree.unlock("perfect_parry"))
	assert_true(skill_tree.is_unlocked("perfect_parry"))
	assert_eq(skill_tree.get_available_points(), 2)
	
	# Unlock dependent skill
	assert_true(skill_tree.can_unlock("parry_master"))
	assert_true(skill_tree.unlock("parry_master"))
	assert_true(skill_tree.is_unlocked("parry_master"))

func test_equipment_system():
	var equip = EquipmentSystem.get_instance()
	equip._equipped = {"bow": "", "armor": "", "accessory": ""}
	equip._inventory.clear()
	
	# Add to inventory
	equip.add_to_inventory("kodanda_bow", 1)
	assert_eq(equip.get_inventory_count("kodanda_bow"), 1)
	
	# Equip
	assert_true(equip.equip("bow", "kodanda_bow"))
	assert_eq(equip.get_equipped("bow"), "kodanda_bow")
	
	# Unequip
	assert_true(equip.unequip("bow"))
	assert_eq(equip.get_equipped("bow"), "")

func test_divine_blessings():
	var blessings = DivineBlessings.get_instance()
	blessings._unlocked_blessings.clear()
	blessings._active_blessing = ""
	
	# Unlock and activate
	assert_true(blessings.unlock("agni"))
	assert_true(blessings.is_unlocked("agni"))
	
	assert_true(blessings.set_active("agni"))
	assert_eq(blessings.get_active(), "agni")
	
	# Swap cooldown
	assert_false(blessings.set_active("vayu")) # Not unlocked
	blessings.unlock("vayu")
	assert_false(blessings.set_active("vayu")) # Cooldown active

func test_companion_commands():
	var commands = CompanionCommands.get_instance()
	commands._unlocked_commands.clear()
	commands._command_cooldowns.clear()
	
	# Unlock
	assert_true(commands.unlock("lakshmana_aggressive"))
	assert_true(commands.is_unlocked("lakshmana_aggressive"))
	
	# Use
	assert_true(commands.use_command("lakshmana_aggressive"))
	assert_gt(commands.get_cooldown_remaining("lakshmana_aggressive"), 0.0)
	
	# On cooldown
	assert_false(commands.use_command("lakshmana_aggressive"))

func test_fast_travel():
	var ft = FastTravel.get_instance()
	ft._unlocked_shrines.clear()
	
	# Start with only first shrine
	assert_true(ft.can_travel_to("shrine_ocean_start"))
	assert_false(ft.can_travel_to("shrine_beach_landing"))
	
	# Unlock
	assert_true(ft.unlock("shrine_beach_landing"))
	assert_true(ft.can_travel_to("shrine_beach_landing"))

func test_secure_save_encryption():
	var data = {"test": "encryption", "value": 42, "nested": {"a": 1}}
	var encrypted = SecureSave.encrypt(data)
	assert_not_null(encrypted)
	assert_gt(encrypted.size(), 0)
	
	var decrypted = SecureSave.decrypt(encrypted)
	assert_not_null(decrypted)
	assert_eq(decrypted.test, "encryption")
	assert_eq(decrypted.value, 42)
	assert_eq(decrypted.nested.a, 1)
	
	# Tamper detection
	encrypted[0] = encrypted[0] ^ 0xFF
	var tampered = SecureSave.decrypt(encrypted)
	assert_null(tampered)