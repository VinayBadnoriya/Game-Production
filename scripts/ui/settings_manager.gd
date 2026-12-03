class_name SettingsManagerNode
extends Node

signal setting_changed(key: String, value: Variant)
signal settings_reset()

static var _instance: SettingsManagerNode

var _settings: Dictionary = {}
var _defaults: Dictionary = {}
var _settings_file: String = "user://settings.cfg"

const SETTING_CATEGORIES = ["video", "audio", "gameplay", "accessibility", "controls"]

func _enter_tree():
	_instance = self

func _ready():
	_define_defaults()
	_load_settings()

func _define_defaults():
	_defaults = {
		# Video
		"video/resolution": Vector2i(1280, 720),
		"video/fullscreen": false,
		"video/vsync": true,
		"video/frame_rate_limit": 60,
		"video/texture_quality": 2, # 0=low, 1=medium, 2=high
		"video/shadow_quality": 2,
		"video/effects_quality": 2,
		"video/fov": 75,
		"video/motion_blur": false,
		"video/bloom": true,
		"video/film_grain": 0.0,
		
		# Audio
		"audio/master_volume": 1.0,
		"audio/music_volume": 0.8,
		"audio/sfx_volume": 1.0,
		"audio/voice_volume": 1.0,
		"audio/ambience_volume": 0.7,
		"audio/horror_volume": 1.0,
		"audio/dynamic_range": 1.0,
		
		# Gameplay
		"gameplay/difficulty": "normal", # easy, normal, hard, nightmare
		"gameplay/combat_difficulty": "normal",
		"gameplay/horror_difficulty": "normal",
		"gameplay/exploration_difficulty": "normal",
		"gameplay/auto_save": true,
		"gameplay/show_tutorials": true,
		"gameplay/hud_opacity": 1.0,
		"gameplay/camera_shake": 1.0,
		"gameplay/vibration": 1.0,
		
		# Accessibility
		"accessibility/horror_intensity": 1.0, # 0.0 to 1.0
		"accessibility/jumpscare_warning": true,
		"accessibility/arachnophobia_mode": false,
		"accessibility/high_contrast": false,
		"accessibility/colorblind_mode": "none", # none, protanopia, deuteranopia, tritanopia
		"accessibility/subtitles": true,
		"accessibility/subtitle_size": 1.0,
		"accessibility/subtitle_background": true,
		"accessibility/hold_to_sprint": false,
		"accessibility/hold_to_block": false,
		"accessibility/simplified_combat": false,
		"accessibility/invincibility": false,
		"accessibility/infinite_stamina": false,
		"accessibility/no_sanity_drain": false,
		
		# Controls (remappable)
		"controls/move_up": "W",
		"controls/move_down": "S",
		"controls/move_left": "A",
		"controls/move_right": "D",
		"controls/dodge": "Space",
		"controls/sprint": "Shift",
		"controls/light_attack": "Mouse1",
		"controls/heavy_attack": "Mouse2",
		"controls/parry": "Q",
		"controls/block": "F",
		"controls/astra_1": "1",
		"controls/astra_2": "2",
		"controls/astra_3": "3",
		"controls/astra_4": "4",
		"controls/interact": "E",
		"controls/jump": "Space",
		"controls/crouch": "Ctrl",
		"controls/camera_orbit": "Mouse3",
		"controls/controller_layout": "standard"
	}
	
	# Initialize with defaults
	for key in _defaults:
		_settings[key] = _defaults[key]

func _load_settings():
	if FileAccess.file_exists(_settings_file):
		var file = FileAccess.open(_settings_file, FileAccess.READ)
		if file:
			var content = file.get_as_text()
			var result = JSON.parse_string(content)
			if result.error == Error.OK:
				var loaded = result.value
				for key in loaded:
					if _defaults.has(key):
						_settings[key] = loaded[key]
			else:
				push_error("SettingsManager: Failed to parse settings file")

func save_settings():
	var file = FileAccess.open(_settings_file, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(_settings, "\t"))

func get_setting(key: String, default: Variant = null) -> Variant:
	if _settings.has(key):
		return _settings[key]
	return _defaults.get(key, default)

func set_setting(key: String, value: Variant) -> bool:
	if not _defaults.has(key):
		return false
	
	# Type validation
	var default_type = typeof(_defaults[key])
	if typeof(value) != default_type and not _can_convert(typeof(value), default_type):
		push_error("SettingsManager: Type mismatch for %s: expected %s, got %s" % [key, default_type, typeof(value)])
		return false
	
	# Range validation
	if not _validate_range(key, value):
		return false
	
	_settings[key] = value
	setting_changed.emit(key, value)
	return true

func _can_convert(from_type: int, to_type: int) -> bool:
	# Allow int -> float conversion
	return from_type == TYPE_INT and to_type == TYPE_FLOAT

func _validate_range(key: String, value: Variant) -> bool:
	match key:
		"video/fov":
			return value >= 60 and value <= 120
		"video/frame_rate_limit":
			return value >= 30 and value <= 144
		"audio/master_volume", "audio/music_volume", "audio/sfx_volume", "audio/voice_volume", "audio/ambience_volume", "audio/horror_volume", "audio/dynamic_range":
			return value >= 0.0 and value <= 1.0
		"gameplay/hud_opacity", "gameplay/camera_shake", "gameplay/vibration":
			return value >= 0.0 and value <= 1.0
		"accessibility/horror_intensity":
			return value >= 0.0 and value <= 1.0
		"accessibility/subtitle_size":
			return value >= 0.5 and value <= 2.0
		"gameplay/difficulty":
			return value in ["easy", "normal", "hard", "nightmare"]
		"gameplay/combat_difficulty", "gameplay/horror_difficulty", "gameplay/exploration_difficulty":
			return value in ["easy", "normal", "hard"]
		"accessibility/colorblind_mode":
			return value in ["none", "protanopia", "deuteranopia", "tritanopia"]
		"accessibility/controller_layout":
			return value in ["standard", "southpaw", "custom"]
		_:
			return true

func get_all_settings() -> Dictionary:
	return _settings.duplicate()

func apply_all_settings(settings: Dictionary):
	for key in settings:
		set_setting(key, settings[key])
	_apply_to_engine()

func _apply_to_engine():
	# Apply video settings
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if get_setting("video/vsync") else DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if get_setting("video/fullscreen") else DisplayServer.WINDOW_MODE_WINDOWED)
	
	var res = get_setting("video/resolution")
	DisplayServer.window_set_size(res)
	
	Engine.max_fps = get_setting("video/frame_rate_limit")
	
	# Apply audio settings
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(get_setting("audio/master_volume")))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(get_setting("audio/music_volume")))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(get_setting("audio/sfx_volume")))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Voice"), linear_to_db(get_setting("audio/voice_volume")))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambience"), linear_to_db(get_setting("audio/ambience_volume")))
	
	# Apply horror intensity to HorrorDirector
	HorrorDirector.get_instance().set_intensity_override(get_setting("accessibility/horror_intensity"))
	
	# Apply accessibility
	if get_setting("accessibility/high_contrast"):
		# Enable high contrast theme
		pass
	
	if get_setting("accessibility/arachnophobia_mode"):
		# Swap spider models
		pass

func reset_to_defaults():
	for key in _defaults:
		_settings[key] = _defaults[key]
	_apply_to_engine()
	settings_reset.emit()
	save_settings()

func get_category_settings(category: String) -> Dictionary:
	var result = {}
	for key in _settings:
		if key.begins_with(category + "/"):
			result[key] = _settings[key]
	return result

static func get_instance() -> SettingsManagerNode:
	return _instance

func linear_to_db(linear: float) -> float:
	if linear <= 0.0:
		return -80.0
	return 20.0 * (log(linear) / log(10.0))

func db_to_linear(db: float) -> float:
	return pow(10.0, db / 20.0)
