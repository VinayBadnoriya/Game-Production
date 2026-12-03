extends GutTest

var surasa_boss
var mock_owner
var mock_player

func before_each():
	surasa_boss = SurasaBoss.new()
	
	# Create mock owner
	mock_owner = CharacterBody3D.new()
	mock_owner.name = "Surasa"
	mock_owner.max_health = 5000
	mock_owner.health = 5000
	mock_owner.global_position = Vector3.ZERO
	
	# Add required nodes
	var nav = NavigationAgent3D.new()
	mock_owner.add_child(nav)
	
	var anim = AnimationTree.new()
	mock_owner.add_child(anim)
	
	# Create mock player
	mock_player = CharacterBody3D.new()
	mock_player.name = "Player"
	mock_player.add_to_group("player")
	mock_player.global_position = Vector3(20, 0, 0)
	
	# Setup boss
	surasa_boss.setup(mock_owner, {}, nav)

func after_each():
	surasa_boss = null
	mock_owner.queue_free()

func test_surasa_phase_transition_on_health_drop():
	# Start at phase 1
	assert_eq(surasa_boss._phase, 1)
	
	# Drop health to trigger phase 2 (60% = 3000/5000)
	surasa_boss.health = 2500
	mock_owner.health = 2500
	
	surasa_boss._check_phase_transitions()
	
	# Should transition to phase 2
	assert_eq(surasa_boss._phase, 2)

func test_surasa_phase_3_transition():
	# Start at phase 2
	surasa_boss._phase = 2
	surasa_boss.health = 1000
	mock_owner.health = 1000
	
	surasa_boss._check_phase_transitions()
	
	# Should transition to phase 3
	assert_eq(surasa_boss._phase, 3)

func test_phase_1_attack_selection():
	surasa_boss._phase = 1
	mock_player.global_position = Vector3(20, 0, 0)
	mock_owner.global_position = Vector3.ZERO
	
	# At distance > 15, should prefer ranged
	var attack = surasa_boss._select_phase_attack(["venom_spit", "summon_nagas", "coil_crush"])
	assert_true(attack in ["venom_spit", "summon_nagas"])
	
	# At close distance, should melee
	mock_player.global_position = Vector3(5, 0, 0)
	attack = surasa_boss._select_phase_attack(["venom_spit", "summon_nagas", "coil_crush"])
	assert_eq(attack, "coil_crush")

func test_phase_2_attack_selection():
	surasa_boss._phase = 2
	mock_player.global_position = Vector3(12, 0, 0)
	mock_owner.global_position = Vector3.ZERO
	
	# At distance > 10, should prefer ranged/miasma
	var attack = surasa_boss._select_phase_attack(["venom_spit", "miasma_cloud", "tail_sweep"])
	assert_true(attack in ["venom_spit", "miasma_cloud"])
	
	# At close distance, should melee
	mock_player.global_position = Vector3(5, 0, 0)
	attack = surasa_boss._select_phase_attack(["venom_spit", "miasma_cloud", "tail_sweep"])
	assert_eq(attack, "tail_sweep")

func test_phase_3_devour_when_close():
	surasa_boss._phase = 3
	mock_player.global_position = Vector3(4, 0, 0)
	mock_owner.global_position = Vector3.ZERO
	
	var attack = surasa_boss._select_phase_attack(["devour", "coil_crush", "summon_nagas", "venom_spit"])
	assert_eq(attack, "devour")

func test_attack_cooldowns():
	var cooldown = surasa_boss._get_attack_cooldown("venom_spit")
	assert_eq(cooldown, 4.0)
	
	cooldown = surasa_boss._get_attack_cooldown("devour")
	assert_eq(cooldown, 8.0)