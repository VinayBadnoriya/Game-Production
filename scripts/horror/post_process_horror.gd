class_name PostProcessHorror
extends Node

@export var vignette_shader: ShaderMaterial
@export var chromatic_aberration_shader: ShaderMaterial
@export var noise_shader: ShaderMaterial
@export var hallucination_shader: ShaderMaterial

var _horror_director: HorrorDirector
var _sanity_system: SanitySystem
var _camera: Camera3D
var _compositor: Compositor
var _vignette_intensity: float = 0.0
var _chromatic_intensity: float = 0.0
var _noise_intensity: float = 0.0
var _hallucination_intensity: float = 0.0

func _ready():
	_horror_director = HorrorDirector.get_instance()
	_sanity_system = SanitySystem.new() # Would be singleton in practice
	_camera = get_viewport().get_camera_3d()
	
	# Set up compositor effects
	_setup_compositor()

func _setup_compositor():
	_compositor = _camera.get_camera_attributes().get_compositor()
	if not _compositor:
		return
	
	# Add effect layers
	# This would be configured in the camera attributes in the editor
	pass

func _process(delta: float):
	_update_effects(delta)

func _update_effects(delta: float):
	var horror_intensity = _horror_director.get_horror_intensity()
	var sanity_pct = _sanity_system.get_sanity_percent()
	
	# Vignette - increases with horror and low sanity
	var target_vignette = horror_intensity * 0.6 + (1.0 - sanity_pct) * 0.4
	_vignette_intensity = lerp(_vignette_intensity, target_vignette, 3.0 * delta)
	
	# Chromatic aberration - horror intensity + sanity
	var target_chromatic = horror_intensity * 0.4 + (1.0 - sanity_pct) * 0.6
	_chromatic_intensity = lerp(_chromatic_intensity, target_chromatic, 4.0 * delta)
	
	# Film grain/noise - low sanity
	var target_noise = (1.0 - sanity_pct) * 0.5
	_noise_intensity = lerp(_noise_intensity, target_noise, 2.0 * delta)
	
	# Hallucination effects - very low sanity
	if sanity_pct < 0.3:
		var target_hall = (1.0 - sanity_pct) * 0.7
		_hallucination_intensity = lerp(_hallucination_intensity, target_hall, 2.0 * delta)
	else:
		_hallucination_intensity = lerp(_hallucination_intensity, 0.0, 3.0 * delta)
	
	_apply_shader_parameters()

func _apply_shader_parameters():
	if vignette_shader:
		vignette_shader.set_shader_parameter("intensity", _vignette_intensity)
		vignette_shader.set_shader_parameter("center", Vector2(0.5, 0.5))
		vignette_shader.set_shader_parameter("smoothness", 0.5)
	
	if chromatic_aberration_shader:
		chromatic_aberration_shader.set_shader_parameter("intensity", _chromatic_intensity)
		chromatic_aberration_shader.set_shader_parameter("direction", Vector2(1.0, 0.0))
	
	if noise_shader:
		noise_shader.set_shader_parameter("intensity", _noise_intensity)
		noise_shader.set_shader_parameter("speed", 10.0)
		noise_shader.set_shader_parameter("scale", 200.0)
	
	if hallucination_shader:
		hallucination_shader.set_shader_parameter("intensity", _hallucination_intensity)
		hallucination_shader.set_shader_parameter("time", Time.get_ticks_msec() / 1000.0)
		hallucination_shader.set_shader_parameter("distortion_scale", 0.02)

func trigger_hallucination(type: String, intensity: float):
	match type:
		"visual_noise":
			_noise_intensity = max(_noise_intensity, intensity)
		"audio_distortion":
			# Handled by AudioManager
			pass
		"false_enemies":
			_hallucination_intensity = max(_hallucination_intensity, intensity)
		"geometry_shift":
			# Would modify vertex shaders
			pass
		"whispers":
			# Audio
			pass
		"false_ui":
			# UI layer
			pass
		"control_reversal":
			# Input handling
			pass
		"memory_fragments":
			_hallucination_intensity = max(_hallucination_intensity, intensity * 1.5)
		"total_breakdown":
			_vignette_intensity = 1.0
			_chromatic_intensity = 1.0
			_noise_intensity = 1.0
			_hallucination_intensity = 1.0
		"false_game_over":
			# UI fake game over screen
			pass
		"save_corruption":
			# Fake save corruption UI
			pass
		_:
			pass

func set_vignette_enabled(enabled: bool):
	if vignette_shader:
		vignette_shader.set_shader_parameter("enabled", enabled)

func set_chromatic_aberration_enabled(enabled: bool):
	if chromatic_aberration_shader:
		chromatic_aberration_shader.set_shader_parameter("enabled", enabled)

func set_noise_enabled(enabled: bool):
	if noise_shader:
		noise_shader.set_shader_parameter("enabled", enabled)

func set_hallucination_enabled(enabled: bool):
	if hallucination_shader:
		hallucination_shader.set_shader_parameter("enabled", enabled)