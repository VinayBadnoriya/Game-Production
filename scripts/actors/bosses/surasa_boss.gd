class_name SurasaBoss
extends BossAI

var _water_body: Node3D
var _venom_projectiles: Array[Node3D] = []

func _ready():
	_water_body = get_tree().root.find_child("OceanWater", true, false)

func _process(delta: float):
	super._process(delta)
	
	if _phase == 2:
		_update_miasma(delta)
	elif _phase == 3:
		_update_desperate_ai(delta)

func _perform_attack():
	if _state != "attack":
		return
	
	var available = _get_available_abilities()
	if available.is_empty():
		return
	
	# Phase-specific attack selection
	var attack = _select_phase_attack(available)
	_execute_attack(attack)

func _select_phase_attack(available: Array[String]) -> String:
	var distance = _get_distance_to_target()
	
	match _phase:
		1:
			# Phase 1: Ranged and summoning
			if distance > 15.0:
				for a in ["venom_spit", "summon_nagas"]:
					if a in available:
						return a
			return "coil_crush"
		
		2:
			# Phase 2: Miasma and melee
			if distance > 10.0:
				for a in ["venom_spit", "miasma_cloud"]:
					if a in available:
						return a
			return "tail_sweep"
		
		3:
			# Phase 3: Desperate, all abilities
			if "devour" in available and distance < 8.0:
				return "devour"
			for a in ["coil_crush", "tail_sweep", "summon_nagas", "venom_spit"]:
				if a in available:
					return a
			return available[0]
		
		_:
			return available[0]

func _execute_attack(attack_name: String):
	if _owner.has_node("AnimationTree"):
		var anim_tree = _owner.get_node("AnimationTree")
		var state_machine = anim_tree.get("parameters/playback")
		if state_machine:
			state_machine.travel(attack_name)
	
	var cooldown = _get_attack_cooldown(attack_name)
	_ability_cooldowns[attack_name] = cooldown
	
	match attack_name:
		"venom_spit":
			_spawn_venom_projectiles()
		"summon_nagas":
			_summon_naga_minions()
		"miasma_cloud":
			_spawn_miasma_cloud()
		"devour":
			_attempt_devour()
		_:
			pass

func _spawn_venom_projectiles():
	# Spawn 3-5 venom projectiles in spread
	var count = randi_range(3, 5)
	for i in range(count):
		var angle = (_horizontal_angle + deg_to_rad(-30 + i * 15))
		var dir = Vector3(cos(angle), 0, sin(angle))
		_spawn_venom_projectile(dir)

func _spawn_venom_projectile(direction: Vector3):
	var projectile_scene = ResourceLoader.load("res://assets/projectiles/venom_spit.tscn")
	if not projectile_scene:
		return
	
	var projectile = projectile_scene.instantiate()
	get_tree().root.add_child(projectile)
	projectile.global_position = _owner.global_position + Vector3(0, 5, 0)
	projectile.apply_impulse(direction * 30.0)

func _summon_naga_minions():
	var count = randi_range(2, 4)
	for i in range(count):
		var angle = (360.0 / count) * i
		var pos = _owner.global_position + Vector3(cos(deg_to_rad(angle)), 0, sin(deg_to_rad(angle))) * 10.0
		# Spawn naga enemy
		pass

func _spawn_miasma_cloud():
	# Create poison cloud around Surasa
	var cloud_scene = ResourceLoader.load("res://assets/effects/miasma_cloud.tscn")
	if not cloud_scene:
		return
	
	var cloud = cloud_scene.instantiate()
	get_tree().root.add_child(cloud)
	cloud.global_position = _owner.global_position
	# Cloud damages and applies poison over time

func _attempt_devour():
	# Lunge at player, instant kill if caught at low health
	var player = get_tree().get_first_node_in_group("player")
	if not player:
		return
	
	var distance = _owner.global_position.distance_to(player.global_position)
	if distance < 6.0:
		# Devour attack
		player.take_damage(9999, Globals.DamageType.PHYSICAL, _owner)

func _update_miasma(delta: float):
	# Miasma cloud follows Surasa
	pass

func _update_desperate_ai(delta: float):
	# More aggressive, less predictable
	pass

func _get_attack_cooldown(attack_name: String) -> float:
	match attack_name:
		"venom_spit": return 4.0
		"coil_crush": return 6.0
		"summon_nagas": return 12.0
		"miasma_cloud": return 10.0
		"tail_sweep": return 5.0
		"devour": return 8.0
		_: return 5.0

func on_phase_transition(new_phase: int):
	match new_phase:
		2:
			# Phase 2: Grow larger, more aggressive
			_owner.global_scale *= 1.2
			_trigger_transformation_effects()
		3:
			# Phase 3: Enraged
			_owner.global_scale *= 1.1
			_trigger_enrage_effects()
		_:
			pass

func _trigger_transformation_effects():
	# Screen shake, roar, visual morph
	HorrorDirector.get_instance().trigger_event("surasa_transformation")
	Camera3D.get_viewport().get_camera_3d().add_shake(2.0, 1.0)

func _trigger_enrage_effects():
	# Red glow, speed increase, screen effects
	pass