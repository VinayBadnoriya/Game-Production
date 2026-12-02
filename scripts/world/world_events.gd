class_name WorldEvents
extends Node

signal event_spawned(event_id: String, position: Vector3)
signal event_completed(event_id: String, success: bool)
signal event_failed(event_id: String)

static var _instance: WorldEvents

var _active_events: Dictionary = {}
var _event_templates: Dictionary = {}
var _spawn_timer: float = 0.0
var _spawn_interval: float = 60.0
var _max_active_events: int = 5

func _enter_tree():
	_instance = self

func _ready():
	_load_event_templates()

func _load_event_templates():
	_event_templates = {
		"patrol_encounter": {
			"type": "combat",
			"enemies": ["rakshasa_scout", "rakshasa_scout", "rakshasa_warrior"],
			"spawn_radius": 10.0,
			"despawn_time": 300.0,
			"rewards": {"xp": 200, "items": ["dark_essence"]}
		},
		"civilian_rescue": {
			"type": "rescue",
			"civilians": 3,
			"enemies": ["rakshasa_warrior", "rakshasa_elite"],
			"spawn_radius": 15.0,
			"time_limit": 180.0,
			"rewards": {"xp": 500, "blessing_fragment": true}
		},
		"corrupted_zone": {
			"type": "environmental",
			"radius": 20.0,
			"effects": ["sanity_drain", "horror_intensity", "enemy_buff"],
			"duration": 600.0,
			"visual": "corrupted_ground"
		},
		"lore_echo": {
			"type": "lore",
			"lore_id": "lore_rakshasa_origin",
			"trigger_radius": 5.0,
			"cooldown": 300.0
		},
		"shrine_blessing": {
			"type": "blessing",
			"blessing": "varuna",
			"duration": 0.0,
			"one_time": true
		},
		"elite_patrol": {
			"type": "combat",
			"enemies": ["rakshasa_elite", "rakshasa_warrior", "rakshasa_warrior"],
			"spawn_radius": 15.0,
			"despawn_time": 300.0,
			"rewards": {"xp": 800, "items": ["rakshasa_heart", "dark_essence"]}
		}
	}

func _process(delta: float):
	_update_events(delta)
	_try_spawn_events(delta)

func _update_events(delta: float):
	var to_remove = []
	
	for event_id in _active_events:
		var event = _active_events[event_id]
		event.time_remaining -= delta
		
		if event.time_remaining <= 0:
			_end_event(event_id, false)
			to_remove.append(event_id)
	
	for id in to_remove:
		_active_events.erase(id)

func _try_spawn_events(delta: float):
	if _active_events.size() >= _max_active_events:
		return
	
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = _spawn_interval + randf_range(-10.0, 10.0)
		
		# Try to spawn an event near player
		var player = get_tree().get_first_node_in_group("player")
		if player:
			_spawn_random_event_near_player(player.global_position)

func _spawn_random_event_near_player(player_pos: Vector3):
	var biome = BiomeManager.get_instance().get_current_biome()
	var available = _get_available_events_for_biome(biome)
	
	if available.is_empty():
		return
	
	var event_type = available[randi() % available.size()]
	var template = _event_templates[event_type]
	
	var spawn_pos = player_pos + Vector3(randf_range(-30.0, 30.0), 0, randf_range(-30.0, 30.0))
	
	_spawn_event(event_type, template, spawn_pos)

func _get_available_events_for_biome(biome: String) -> Array[String]:
	match biome:
		"ocean": return ["patrol_encounter", "lore_echo"]
		"beach": return ["patrol_encounter", "civilian_rescue", "elite_patrol", "lore_echo"]
		"city": return ["patrol_encounter", "civilian_rescue", "elite_patrol", "corrupted_zone", "lore_echo"]
		"palace": return ["elite_patrol", "corrupted_zone", "shrine_blessing", "lore_echo"]
		"throne_room": return ["corrupted_zone"]
		_: return []

func _spawn_event(event_type: String, template: Dictionary, position: Vector3):
	var event_id = "%s_%d" % [event_type, Time.get_ticks_msec()]
	
	var event = {
		"id": event_id,
		"type": template.type,
		"template": template,
		"position": position,
		"time_remaining": template.get("despawn_time", template.get("duration", template.get("time_limit", 300.0))),
		"completed": false,
		"data": {}
	}
	
	_active_events[event_id] = event
	event_spawned.emit(event_id, position)
	
	# Actually spawn entities in world
	_spawn_event_entities(event_id, template, position)

func _spawn_event_entities(event_id: String, template: Dictionary, position: Vector3):
	match template.type:
		"combat":
			_spawn_enemies(template.enemies, position, template.spawn_radius)
		"rescue":
			_spawn_rescue(template.civilians, template.enemies, position, template.spawn_radius)
		"environmental":
			_spawn_environmental_effect(template, position)
		"lore":
			# Lore echo is just a trigger area
			pass
		"blessing":
			# Shrine blessing
			pass
		_:
			pass

func _spawn_enemies(enemy_ids: Array[String], center: Vector3, radius: float):
	for i in range(enemy_ids.size()):
		var angle = (360.0 / enemy_ids.size()) * i + randf_range(-20.0, 20.0)
		var pos = center + Vector3(cos(deg_to_rad(angle)), 0, sin(deg_to_rad(angle))) * radius * randf_range(0.3, 1.0)
		
		# Instance enemy
		# This would use the enemy spawner system
		pass

func _spawn_rescue(civilian_count: int, enemy_ids: Array[String], center: Vector3, radius: float):
	# Spawn civilians and guarding enemies
	pass

func _spawn_environmental_effect(template: Dictionary, position: Vector3):
	# Spawn visual effect for corrupted zone, etc.
	pass

func _end_event(event_id: String, success: bool):
	if not _active_events.has(event_id):
		return
	
	var event = _active_events[event_id]
	event.completed = true
	
	if success:
		event_completed.emit(event_id, true)
		_give_rewards(event.template.get("rewards", {}))
	else:
		event_failed.emit(event_id)
	
	# Clean up spawned entities
	_cleanup_event_entities(event_id)
	
	_active_events.erase(event_id)

func complete_event(event_id: String):
	_end_event(event_id, true)

func fail_event(event_id: String):
	_end_event(event_id, false)

func _give_rewards(rewards: Dictionary):
	var player = get_tree().get_first_node_in_group("player")
	if not player:
		return
	
	if rewards.has("xp"):
		# Grant XP
		pass
	if rewards.has("items"):
		for item in rewards.items:
			player.add_to_inventory(item)
	if rewards.has("blessing_fragment"):
		# Grant blessing fragment
		pass

func _cleanup_event_entities(event_id: String):
	# Despawn enemies, effects, etc.
	pass

static func get_instance() -> WorldEvents:
	return _instance

func get_active_events() -> Array[Dictionary]:
	var arr = []
	for event in _active_events.values():
		arr.append(event)
	return arr

func get_save_data() -> Dictionary:
	var data = {}
	for event_id in _active_events:
		data[event_id] = _active_events[event_id]
	return data

func load_save_data(data: Dictionary):
	_active_events = data