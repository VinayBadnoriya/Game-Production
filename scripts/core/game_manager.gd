class_name GameManager
extends Node

signal new_game_started()
signal game_loaded(slot: int)
signal game_saved(slot: int)
signal act_completed(act_index: int)
signal act_unlocked(act_index: int)
signal game_over()
signal quit_to_menu()

static var _instance: GameManager

var current_save_slot: int = -1
var current_act: int = 1
var completed_acts: Array[int] = []
var unlocked_acts: Array[int] = [1]
var game_flags: Dictionary = {}
var playtime: float = 0.0
var is_paused: bool = false
var is_new_game: bool = false

func _enter_tree():
	_instance = self
	_process_mode = Node.PROCESS_MODE_ALWAYS

func _ready():
	_save_system = SaveSystem.get_instance()
	_horror_director = HorrorDirector.get_instance()
	_mythology_db = MythologyDatabase.get_instance()
	_audio_manager = AudioManager.get_instance()
	_settings = SettingsManagerNode.get_instance()
	_localization = LocalizationManagerImpl.get_instance()

func _process(delta: float):
	if not is_paused and not is_new_game:
		playtime += delta

static func get_instance() -> GameManager:
	return _instance

func new_game(slot: int = 0) -> Error:
	is_new_game = true
	current_save_slot = slot
	current_act = 1
	completed_acts = []
	unlocked_acts = [1]
	game_flags = {}
	playtime = 0.0
	
	_horror_director.reset()
	_save_system.delete_save(slot)
	
	new_game_started.emit()
	is_new_game = false
	return save_game(slot)

func save_game(slot: int = -1) -> Error:
	var target_slot = slot if slot >= 0 else current_save_slot
	if target_slot < 0:
		return Error.FAILED
	
	var save_data = {
		"version": Globals.SAVE_VERSION,
		"timestamp": Time.get_unix_time_from_datetime(Time.get_datetime_now()),
		"playtime": playtime,
		"current_act": current_act,
		"completed_acts": completed_acts,
		"unlocked_acts": unlocked_acts,
		"game_flags": game_flags,
		"player_data": _get_player_save_data(),
		"world_state": _get_world_save_data(),
		"progression": _get_progression_save_data(),
		"horror_state": _horror_director.get_save_data(),
		"settings": _settings.get_all_settings()
	}
	
	var err = _save_system.save(save_data, target_slot)
	if err == Error.OK:
		current_save_slot = target_slot
		game_saved.emit(target_slot)
	return err

func load_game(slot: int) -> Error:
	var data = _save_system.load(slot)
	if not data:
		return Error.FILE_NOT_FOUND
	
	if data.version != Globals.SAVE_VERSION:
		data = _migrate_save(data)
	
	current_save_slot = slot
	current_act = data.current_act
	completed_acts = data.completed_acts
	unlocked_acts = data.unlocked_acts
	game_flags = data.game_flags
	playtime = data.playtime
	
	_apply_player_save_data(data.player_data)
	_apply_world_save_data(data.world_state)
	_apply_progression_save_data(data.progression)
	_horror_director.load_save_data(data.horror_state)
	_settings.apply_all_settings(data.settings)
	
	game_loaded.emit(slot)
	return Error.OK

func _migrate_save(data: Dictionary) -> Dictionary:
	# Future: handle save version migrations
	return data

func complete_act(act_index: int):
	if act_index not in completed_acts:
		completed_acts.append(act_index)
	
	var next_act = act_index + 1
	if next_act <= 5 and next_act not in unlocked_acts:
		unlocked_acts.append(next_act)
		act_unlocked.emit(next_act)
	
	act_completed.emit(act_index)
	save_game()

func is_act_completed(act_index: int) -> bool:
	return act_index in completed_acts

func is_act_unlocked(act_index: int) -> bool:
	return act_index in unlocked_acts

func set_flag(flag: String, value: Variant):
	game_flags[flag] = value

func get_flag(flag: String, default: Variant = null) -> Variant:
	return game_flags.get(flag, default)

func has_flag(flag: String) -> bool:
	return game_flags.has(flag)

func toggle_pause():
	is_paused = not is_paused
	if is_paused:
		game_paused.emit()
		_get_tree().paused = true
	else:
		game_resumed.emit()
		_get_tree().paused = false

func return_to_main_menu():
	_save_system.save_current_session()
	quit_to_menu.emit()
	_get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func quit_game():
	save_game()
	_get_tree().quit()

func get_playtime_formatted() -> String:
	var hours = int(playtime / 3600)
	var minutes = int((playtime % 3600) / 60)
	var seconds = int(playtime % 60)
	return "%02d:%02d:%02d" % [hours, minutes, seconds]

func _get_player_save_data() -> Dictionary:
	var player = _get_player_node()
	if not player:
		return {}
	return {
		"position": player.global_position,
		"rotation": player.global_rotation,
		"health": player.health,
		"max_health": player.max_health,
		"stamina": player.stamina,
		"max_stamina": player.max_stamina,
		"sanity": player.sanity,
		"equipped_weapon": player.equipped_weapon_id,
		"equipped_armor": player.equipped_armor_id,
		"equipped_accessory": player.equipped_accessory_id,
		"inventory": player.inventory,
		"active_astra": player.active_astra_index
	}

func _get_world_save_data() -> Dictionary:
	return {
		"current_biome": _get_current_biome_id(),
		"unlocked_shrines": _get_unlocked_shrines(),
		"world_events": _get_active_world_events(),
		"time_of_day": _horror_director.get_time_of_day(),
		"corrupted_zones": _get_corrupted_zones()
	}

func _get_progression_save_data() -> Dictionary:
	return {
		"skill_points": _get_available_skill_points(),
		"unlocked_skills": _get_unlocked_skills(),
		"unlocked_blessings": _get_unlocked_blessings(),
		"active_blessing": _get_active_blessing(),
		"companion_commands": _get_unlocked_companion_commands()
	}

func _apply_player_save_data(data: Dictionary):
	var player = _get_player_node()
	if not player or data.is_empty():
		return
	player.global_position = data.get("position", Vector3.ZERO)
	player.global_rotation = data.get("rotation", Vector3.ZERO)
	player.health = data.get("health", player.max_health)
	player.stamina = data.get("stamina", player.max_stamina)
	player.sanity = data.get("sanity", 100.0)
	player.equipped_weapon_id = data.get("equipped_weapon", "")
	player.equipped_armor_id = data.get("equipped_armor", "")
	player.equipped_accessory_id = data.get("equipped_accessory", "")
	player.inventory = data.get("inventory", {})
	player.active_astra_index = data.get("active_astra", 0)
	player.refresh_equipment_stats()

func _apply_world_save_data(data: Dictionary):
	_load_biome(data.get("current_biome", "ocean"))
	_horror_director.set_time_of_day(data.get("time_of_day", Globals.TimeOfDay.DAY))
	for shrine_id in data.get("unlocked_shrines", []):
		FastTravel.unlock(shrine_id)

func _apply_progression_save_data(data: Dictionary):
	SkillTree.set_available_points(data.get("skill_points", 0))
	for skill_id in data.get("unlocked_skills", []):
		SkillTree.unlock(skill_id, false)
	for blessing_id in data.get("unlocked_blessings", []):
		DivineBlessings.unlock(blessing_id)
	DivineBlessings.set_active(data.get("active_blessing", "surya"))
	for cmd_id in data.get("companion_commands", []):
		CompanionCommands.unlock(cmd_id)

func _get_player_node():
	return _get_tree().get_first_node_in_group("player")

func _get_current_biome_id() -> String:
	return "ocean"

func _get_unlocked_shrines() -> Array[String]:
	return []

func _get_active_world_events() -> Array[Dictionary]:
	return []

func _get_corrupted_zones() -> Array[Dictionary]:
	return []

func _get_available_skill_points() -> int:
	return 0

func _get_unlocked_skills() -> Array[String]:
	return []

func _get_unlocked_blessings() -> Array[String]:
	return ["surya"]

func _get_active_blessing() -> String:
	return "surya"

func _get_unlocked_companion_commands() -> Array[String]:
	return []

func _load_biome(biome_id: String):
	BiomeManager.load_biome(biome_id)

var _save_system: SaveSystem
var _horror_director: HorrorDirector
var _mythology_db: MythologyDatabase
var _audio_manager: AudioManager
var _settings: SettingsManagerNode
var _localization: LocalizationManagerImpl