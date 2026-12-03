class_name AudioManager
extends Node

signal music_changed(track: String)
signal ambience_changed(layer: String)

static var _instance: AudioManager

var _music_player: AudioStreamPlayer
var _ambience_players: Dictionary = {}
var _sfx_pool: Array[AudioStreamPlayer3D] = []
var _pool_size: int = 32
var _current_music: String = ""
var _target_music_volume: float = 1.0
var _current_music_volume: float = 0.0
var _crossfade_speed: float = 0.5
var _ambience_layers: Dictionary = {
	"base": {"stream": null, "volume": 1.0, "target_volume": 1.0},
	"weather": {"stream": null, "volume": 0.0, "target_volume": 0.0},
	"horror": {"stream": null, "volume": 0.0, "target_volume": 0.0},
	"music": {"stream": null, "volume": 0.0, "target_volume": 0.0}
}
var _horror_director: HorrorDirector
var _settings: SettingsManagerNode

func _enter_tree():
	_instance = self

func _ready():
	_horror_director = HorrorDirector.get_instance()
	_settings = SettingsManagerNode.get_instance()
	
	_setup_music_player()
	_setup_ambience_players()
	_setup_sfx_pool()
	
	_settings.setting_changed.connect(_on_setting_changed)

func _setup_music_player():
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	_music_player.autoplay = false
	add_child(_music_player)

func _setup_ambience_players():
	for layer in _ambience_layers:
		var player = AudioStreamPlayer.new()
		player.bus = "Ambience"
		player.autoplay = false
		add_child(player)
		_ambience_layers[layer].player = player

func _setup_sfx_pool():
	for i in range(_pool_size):
		var sfx = AudioStreamPlayer3D.new()
		sfx.bus = "SFX"
		sfx.autoplay = false
		add_child(sfx)
		_sfx_pool.append(sfx)

func _on_setting_changed(key: String, value: Variant):
	if key.begins_with("audio/"):
		_apply_audio_settings()

func _apply_audio_settings():
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), SettingsManagerNode.linear_to_db(_settings.get_setting("audio/master_volume")))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), SettingsManagerNode.linear_to_db(_settings.get_setting("audio/music_volume")))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), SettingsManagerNode.linear_to_db(_settings.get_setting("audio/sfx_volume")))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Voice"), SettingsManagerNode.linear_to_db(_settings.get_setting("audio/voice_volume")))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambience"), SettingsManagerNode.linear_to_db(_settings.get_setting("audio/ambience_volume")))

func _process(delta: float):
	_update_music_crossfade(delta)
	_update_ambience_layers(delta)
	_update_horror_audio(delta)

func _update_music_crossfade(delta: float):
	_current_music_volume = lerp(_current_music_volume, _target_music_volume, _crossfade_speed * delta)
	_music_player.volume_db = SettingsManagerNode.linear_to_db(_current_music_volume)

func _update_ambience_layers(delta: float):
	for layer in _ambience_layers:
		var data = _ambience_layers[layer]
		data.volume = lerp(data.volume, data.target_volume, 2.0 * delta)
		if data.player:
			data.player.volume_db = SettingsManagerNode.linear_to_db(data.volume)

func _update_horror_audio(delta: float):
	var horror_intensity = _horror_director.get_horror_intensity()
	var sanity_pct = 1.0 # Would get from SanitySystem
	
	# Horror ambience layer
	var horror_target = horror_intensity * 0.8
	_ambience_layers["horror"].target_volume = horror_target
	
	# Distort music at low sanity
	if sanity_pct < 0.3:
		var distortion = (1.0 - sanity_pct) * 0.5
		# Would apply pitch/speed modulation to music
		pass

func play_music(track_path: String, fade_time: float = 2.0):
	if _current_music == track_path:
		return
	
	var new_stream = ResourceLoader.load(track_path)
	if not new_stream:
		push_error("AudioManager: Failed to load music: %s" % track_path)
		return
	
	_crossfade_speed = 1.0 / max(fade_time, 0.1)
	_target_music_volume = 1.0
	
	# Start crossfade
	_music_player.stream = new_stream
	_music_player.play()
	_current_music = track_path
	
	music_changed.emit(track_path)

func stop_music(fade_time: float = 2.0):
	_crossfade_speed = 1.0 / max(fade_time, 0.1)
	_target_music_volume = 0.0
	_current_music = ""

func set_ambience(layer: String, stream_path: String, volume: float = 1.0, fade_time: float = 3.0):
	if not _ambience_layers.has(layer):
		return
	
	var stream = ResourceLoader.load(stream_path)
	if not stream:
		push_error("AudioManager: Failed to load ambience: %s" % stream_path)
		return
	
	var data = _ambience_layers[layer]
	data.stream = stream
	data.target_volume = volume
	
	if not data.player.playing:
		data.player.stream = stream
		data.player.play()

func stop_ambience(layer: String, fade_time: float = 3.0):
	if not _ambience_layers.has(layer):
		return
	
	_ambience_layers[layer].target_volume = 0.0

func play_sfx(sfx_id: String, position: Vector3 = Vector3.ZERO, volume: float = 1.0, pitch: float = 1.0):
	var stream = _get_sfx_stream(sfx_id)
	if not stream:
		return
	
	var player = _get_free_sfx_player()
	if not player:
		return
	
	player.global_position = position
	player.stream = stream
	player.volume_db = SettingsManagerNode.linear_to_db(volume * _settings.get_setting("audio/sfx_volume"))
	player.pitch_scale = pitch
	player.play()

func play_sfx_at_node(sfx_id: String, node: Node3D, volume: float = 1.0):
	play_sfx(sfx_id, node.global_position, volume)

func _get_sfx_stream(sfx_id: String) -> AudioStream:
	# In practice, load from data/audio/sfx_index.json
	var sfx_map = {
		"sword_swing": "res://assets/sfx/sword_swing.ogg",
		"sword_hit": "res://assets/sfx/sword_hit.ogg",
		"bow_draw": "res://assets/sfx/bow_draw.ogg",
		"bow_release": "res://assets/sfx/bow_release.ogg",
		"dodge": "res://assets/sfx/dodge.ogg",
		"parry": "res://assets/sfx/parry.ogg",
		"block": "res://assets/sfx/block.ogg",
		"enemy_hit": "res://assets/sfx/enemy_hit.ogg",
		"enemy_death": "res://assets/sfx/enemy_death.ogg",
		"horror_sting": "res://assets/sfx/horror_sting.ogg",
		"sanity_drain": "res://assets/sfx/sanity_drain.ogg",
		"blessing_activate": "res://assets/sfx/blessing_activate.ogg",
		"level_up": "res://assets/sfx/level_up.ogg"
	}
	
	var path = sfx_map.get(sfx_id, "")
	if path == "":
		return null
	
	return ResourceLoader.load(path)

func _get_free_sfx_player() -> AudioStreamPlayer3D:
	for player in _sfx_pool:
		if not player.playing:
			return player
	
	# All busy, steal oldest
	return _sfx_pool[0]

func set_master_volume(volume: float):
	_settings.set_setting("audio/master_volume", volume)

func get_master_volume() -> float:
	return _settings.get_setting("audio/master_volume")

static func get_instance() -> AudioManager:
	return _instance