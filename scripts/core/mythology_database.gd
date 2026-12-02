class_name MythologyDatabase
extends Node

signal database_loaded()
signal data_error(source: String, message: String)

static var _instance: MythologyDatabase

var _enemies: Dictionary = {}
var _weapons: Dictionary = {}
var _skills: Dictionary = {}
var _dialogue: Dictionary = {}
var _lore: Dictionary = {}
var _current_locale: String = "en"
var _locales: Array[String] = ["en", "hi", "sa", "ta", "bn"]
var _load_count: int = 0
var _expected_loads: int = 5

func _enter_tree():
	_instance = self
	_process_mode = Node.PROCESS_MODE_ALWAYS
	_load_all_data()

func _load_all_data():
	_load_count = 0
	_load_resource("res://data/enemies/enemies_index.json", _on_enemies_loaded)
	_load_resource("res://data/weapons/weapons_index.json", _on_weapons_loaded)
	_load_resource("res://data/skills/skills_index.json", _on_skills_loaded)
	_load_resource("res://data/dialogue/dialogue_index.json", _on_dialogue_loaded)
	_load_resource("res://data/lore/lore_index.json", _on_lore_loaded)

func _load_resource(path: String, callback: Callable):
	var loader = ResourceLoader.load_threaded_request(path)
	_set_process(true)

func _process(delta):
	while ResourceLoader.load_threaded_get_status("") == ResourceLoader.THREAD_LOAD_LOADED:
		var resource = ResourceLoader.load_threaded_get("")
		# Handled by callbacks
	pass

func _on_enemies_loaded(resource: Resource):
	if resource:
		var index = resource as Dictionary
		for key in index:
			_load_resource("res://data/enemies/%s.json" % key, Callable(self, "_on_single_enemy_loaded").bind(key))
		else:
			_check_all_loaded()
	
func _on_single_enemy_loaded(resource: Resource, key: String):
	if resource:
		var data = _validate_enemy_data(resource as Dictionary, key)
		if data:
			_enemies[key] = data
	_check_all_loaded()

func _on_weapons_loaded(resource: Resource):
	if resource:
		var index = resource as Dictionary
		for key in index:
			_load_resource("res://data/weapons/%s.json" % key, Callable(self, "_on_single_weapon_loaded").bind(key))
		else:
			_check_all_loaded()

func _on_single_weapon_loaded(resource: Resource, key: String):
	if resource:
		var data = _validate_weapon_data(resource as Dictionary, key)
		if data:
			_weapons[key] = data
	_check_all_loaded()

func _on_skills_loaded(resource: Resource):
	if resource:
		var index = resource as Dictionary
		for key in index:
			_load_resource("res://data/skills/%s.json" % key, Callable(self, "_on_single_skill_loaded").bind(key))
		else:
			_check_all_loaded()

func _on_single_skill_loaded(resource: Resource, key: String):
	if resource:
		var data = _validate_skill_data(resource as Dictionary, key)
		if data:
			_skills[key] = data
	_check_all_loaded()

func _on_dialogue_loaded(resource: Resource):
	if resource:
		var index = resource as Dictionary
		for key in index:
			_load_resource("res://data/dialogue/%s.json" % key, Callable(self, "_on_single_dialogue_loaded").bind(key))
		else:
			_check_all_loaded()

func _on_single_dialogue_loaded(resource: Resource, key: String):
	if resource:
		_dialogue[key] = resource as Dictionary
	_check_all_loaded()

func _on_lore_loaded(resource: Resource):
	if resource:
		var index = resource as Dictionary
		for key in index:
			_load_resource("res://data/lore/%s.json" % key, Callable(self, "_on_single_lore_loaded").bind(key))
		else:
			_check_all_loaded()

func _on_single_lore_loaded(resource: Resource, key: String):
	if resource:
		_lore[key] = resource as Dictionary
	_check_all_loaded()

func _check_all_loaded():
	_load_count += 1
	if _load_count >= _expected_loads:
		_set_process(false)
		database_loaded.emit()

static func get_instance() -> MythologyDatabase:
	return _instance

func get_enemy(id: String) -> Dictionary:
	return _enemies.get(id, {})

func get_weapon(id: String) -> Dictionary:
	return _weapons.get(id, {})

func get_skill(id: String) -> Dictionary:
	return _skills.get(id, {})

func get_dialogue(id: String) -> Dictionary:
	return _dialogue.get(id, {})

func get_lore(id: String) -> Dictionary:
	return _lore.get(id, {})

func get_all_enemies() -> Array[Dictionary]:
	var arr = []
	for v in _enemies.values():
		arr.append(v)
	return arr

func get_all_weapons() -> Array[Dictionary]:
	var arr = []
	for v in _weapons.values():
		arr.append(v)
	return arr

func get_all_skills() -> Array[Dictionary]:
	var arr = []
	for v in _skills.values():
		arr.append(v)
	return arr

func get_enemies_by_archetype(archetype: String) -> Array[Dictionary]:
	var arr = []
	for enemy in _enemies.values():
		if enemy.get("archetype") == archetype:
			arr.append(enemy)
	return arr

func get_skills_by_branch(branch: String) -> Array[Dictionary]:
	var arr = []
	for skill in _skills.values():
		if skill.get("branch") == branch:
			arr.append(skill)
	return arr

func set_locale(locale: String):
	if locale in _locales:
		_current_locale = locale
		ProjectSettings.set_setting("locale/fallback", locale)

func get_locale() -> String:
	return _current_locale

func get_localized_text(category: String, key: String, locale: String = "") -> String:
	var target_locale = locale if locale != "" else _current_locale
	var data = _get_category_data(category)
	if not data:
		return key
	
	var entry = data.get(key)
	if not entry:
		return key
	
	if typeof(entry) == TYPE_STRING:
		return entry
	elif typeof(entry) == TYPE_DICTIONARY:
		return entry.get(target_locale, entry.get("en", key))
	return key

func _get_category_data(category: String) -> Dictionary:
	match category:
		"dialogue": return _dialogue
		"lore": return _lore
		"enemies": return _enemies
		"weapons": return _weapons
		"skills": return _skills
	_: return {}

func _validate_enemy_data(data: Dictionary, id: String) -> Dictionary:
	var required = ["id", "name", "archetype", "base_stats", "day_form", "night_form", "abilities"]
	for field in required:
		if not data.has(field):
			data_error.emit("enemy:%s" % id, "Missing required field: %s" % field)
			return {}
	
	if not data.id == id:
		data_error.emit("enemy:%s" % id, "ID mismatch in file")
	
	var stats = data.base_stats
	if not stats.has("health") or not stats.has("posture") or not stats.has("stamina"):
		data_error.emit("enemy:%s" % id, "base_stats missing health/posture/stamina")
		return {}
	
	return data

func _validate_weapon_data(data: Dictionary, id: String) -> Dictionary:
	var required = ["id", "name", "type", "damage", "attack_speed"]
	for field in required:
		if not data.has(field):
			data_error.emit("weapon:%s" % id, "Missing required field: %s" % field)
			return {}
	
	if not data.id == id:
		data_error.emit("weapon:%s" % id, "ID mismatch in file")
	
	var dmg = data.damage
	if typeof(dmg) != TYPE_DICTIONARY:
		data_error.emit("weapon:%s" % id, "damage must be a dictionary")
		return {}
	
	return data

func _validate_skill_data(data: Dictionary, id: String) -> Dictionary:
	var required = ["id", "name", "branch", "tier", "prerequisites", "effects"]
	for field in required:
		if not data.has(field):
			data_error.emit("skill:%s" % id, "Missing required field: %s" % field)
			return {}
	
	if not data.id == id:
		data_error.emit("skill:%s" % id, "ID mismatch in file")
	
	if data.branch not in ["dharma", "kshatra", "yoga"]:
		data_error.emit("skill:%s" % id, "Invalid branch: %s" % data.branch)
		return {}
	
	return data