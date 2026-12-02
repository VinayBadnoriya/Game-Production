class_name SaveSystem
extends Node

signal save_completed(slot: int, success: bool)
signal load_completed(slot: int, success: bool)
signal save_deleted(slot: int)

static var _instance: SaveSystem

const SAVE_DIR: String = "user://saves/"
const SAVE_PREFIX: String = "save_slot_"
const SAVE_EXT: String = ".sav"
const META_EXT: String = ".meta"
const MAX_SLOTS: int = 3

var _pending_save: Dictionary = {}
var _pending_slot: int = -1
var _is_saving: bool = false

func _enter_tree():
	_instance = self
	_process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_save_dir()

func _ready():
	_dir_changed = false

func _ensure_save_dir():
	var dir = DirAccess.open(SAVE_DIR)
	if not dir:
		DirAccess.make_dir_recursive_absolute(SAVE_DIR)

static func get_instance() -> SaveSystem:
	return _instance

func save(data: Dictionary, slot: int) -> Error:
	if slot < 0 or slot >= MAX_SLOTS:
		push_error("SaveSystem: Invalid slot %d" % slot)
		return Error.INVALID_PARAMETER
	
	if _is_saving:
		push_error("SaveSystem: Save already in progress")
		return Error.BUSY
	
	_is_saving = true
	_pending_save = data
	_pending_slot = slot
	
	call_deferred("_do_save")
	return Error.OK

func _do_save():
	var path = _get_save_path(_pending_slot)
	var meta_path = _get_meta_path(_pending_slot)
	
	var err = SecureSave.encrypt_to_file(_pending_save, path)
	
	if err == Error.OK:
		var meta = {
			"timestamp": Time.get_unix_time_from_datetime(Time.get_datetime_now()),
			"playtime": _pending_save.get("playtime", 0),
			"act": _pending_save.get("current_act", 1),
			"version": _pending_save.get("version", 1)
		}
		var meta_json = JSON.stringify(meta)
		var file = FileAccess.open(meta_path, FileAccess.WRITE)
		if file:
			file.store_string(meta_json)
		save_completed.emit(_pending_slot, true)
	else:
		save_completed.emit(_pending_slot, false)
	
	_is_saving = false
	_pending_save = {}
	_pending_slot = -1

func load(slot: int) -> Dictionary:
	if slot < 0 or slot >= MAX_SLOTS:
		push_error("SaveSystem: Invalid slot %d" % slot)
		return {}
	
	var path = _get_save_path(slot)
	if not FileAccess.file_exists(path):
		load_completed.emit(slot, false)
		return {}
	
	var data = SecureSave.decrypt_from_file(path)
	if data == null:
		load_completed.emit(slot, false)
		return {}
	
	load_completed.emit(slot, true)
	return data

func delete_save(slot: int) -> Error:
	if slot < 0 or slot >= MAX_SLOTS:
		return Error.INVALID_PARAMETER
	
	var path = _get_save_path(slot)
	var meta_path = _get_meta_path(slot)
	
	var err = Error.OK
	if FileAccess.file_exists(path):
		err = DirAccess.remove_absolute(path)
	if FileAccess.file_exists(meta_path):
		err = DirAccess.remove_absolute(meta_path)
	
	if err == Error.OK:
		save_deleted.emit(slot)
	return err

func get_save_metadata(slot: int) -> Dictionary:
	if slot < 0 or slot >= MAX_SLOTS:
		return {}
	
	var meta_path = _get_meta_path(slot)
	if not FileAccess.file_exists(meta_path):
		return {}
	
	var file = FileAccess.open(meta_path, FileAccess.READ)
	if not file:
		return {}
	
	var json_str = file.get_as_text()
	var result = JSON.parse_string(json_str)
	if result.error != Error.OK:
		return {}
	
	return result.value

func list_saves() -> Array[Dictionary]:
	var saves = []
	for i in range(MAX_SLOTS):
		var meta = get_save_metadata(i)
		if not meta.is_empty():
			meta.slot = i
			saves.append(meta)
	return saves

func has_save(slot: int) -> bool:
	var path = _get_save_path(slot)
	return FileAccess.file_exists(path)

func _get_save_path(slot: int) -> String:
	return "%s%s%d%s" % [SAVE_DIR, SAVE_PREFIX, slot, SAVE_EXT]

func _get_meta_path(slot: int) -> String:
	return "%s%s%d%s" % [SAVE_DIR, SAVE_PREFIX, slot, META_EXT]

func save_current_session():
	if GameManager.get_instance().current_save_slot >= 0:
		GameManager.get_instance().save_game()