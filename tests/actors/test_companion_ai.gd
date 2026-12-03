extends GutTest

var companion_ai
var mock_owner
var mock_player

func before_each():
	companion_ai = CompanionAI.new()
	
	# Create mock owner (CharacterBody3D)
	mock_owner = CharacterBody3D.new()
	mock_owner.name = "Lakshmana"
	
	# Add NavigationAgent3D
	var nav = NavigationAgent3D.new()
	mock_owner.add_child(nav)
	
	# Add AnimationTree
	var anim = AnimationTree.new()
	mock_owner.add_child(anim)
	
	# Add HitboxArea
	var hitbox = Area3D.new()
	hitbox.name = "HitboxArea"
	mock_owner.add_child(hitbox)
	
	# Create mock player
	mock_player = CharacterBody3D.new()
	mock_player.name = "Player"
	mock_player.add_to_group("player")
	mock_player.global_position = Vector3(10, 0, 10)
	
	# Setup companion
	companion_ai.setup(mock_owner, "lakshmana", mock_player)

func after_each():
	companion_ai = null
	mock_owner.queue_free()
	mock_player.queue_free()

func test_companion_initialization():
	assert_not_null(companion_ai)
	assert_not_null(companion_ai._owner)
	assert_not_null(companion_ai._navigation)
	assert_not_null(companion_ai._player)
	assert_eq(companion_ai.get_state(), "idle")

func test_companion_follows_player():
	mock_player.global_position = Vector3(10, 0, 10)
	mock_owner.global_position = Vector3.ZERO
	
	companion_ai._set_state("follow")
	companion_ai._follow_player(0.1)
	
	# Should move toward player
	assert_gt(mock_owner.velocity.length(), 0)

func test_companion_stops_when_close():
	mock_player.global_position = Vector3(10, 0, 10)
	mock_owner.global_position = Vector3(8, 0, 10) # Within follow_distance
	
	companion_ai._set_state("follow")
	companion_ai._follow_player(0.1)
	
	# Should stop moving
	assert_eq(mock_owner.velocity.length(), 0)

func test_stance_aggressive():
	companion_ai.set_stance("aggressive")
	assert_eq(companion_ai.follow_distance, 2.0)
	assert_eq(companion_ai.attack_distance, 6.0)
	assert_eq(companion_ai.attack_cooldown, 1.0)

func test_stance_defensive():
	companion_ai.set_stance("defensive")
	assert_eq(companion_ai.follow_distance, 5.0)
	assert_eq(companion_ai.attack_distance, 3.0)
	assert_eq(companion_ai.attack_cooldown, 2.0)

func test_state_transitions():
	companion_ai._set_state("follow")
	assert_eq(companion_ai.get_state(), "follow")
	
	companion_ai._set_state("attack")
	assert_eq(companion_ai.get_state(), "attack")
	
	companion_ai._set_state("retreat")
	assert_eq(companion_ai.get_state(), "retreat")