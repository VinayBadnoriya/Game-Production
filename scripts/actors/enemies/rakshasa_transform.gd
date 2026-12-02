class_name RakshasaTransform
extends Node

signal transformation_started(is_night: bool)
signal transformation_completed(is_night: bool)

@export var morph_duration: float = 2.0
@export var night_material: ShaderMaterial
@export var day_material: ShaderMaterial

var _owner: Node
var _mesh_instance: MeshInstance3D
var _animation_player: AnimationPlayer
var _enemy_data: Dictionary
var _is_night_form: bool = false
var _is_transforming: bool = false
var _transform_progress: float = 0.0
var _target_morph: float = 0.0
var _horror_director: HorrorDirector

func _init():
	_horror_director = HorrorDirector.get_instance()

func setup(owner: Node, enemy_data: Dictionary):
	_owner = owner
	_enemy_data = enemy_data
	_mesh_instance = owner.get_node_or_null("MeshInstance3D")
	_animation_player = owner.get_node_or_null("AnimationPlayer")
	
	_is_night_form = _horror_director.is_night()
	_apply_form(_is_night_form, false)

func _process(delta: float):
	if _is_transforming:
		_update_transform(delta)
	
	_check_time_transition()

func _check_time_transition():
	var should_be_night = _horror_director.is_night()
	if should_be_night != _is_night_form and not _is_transforming:
		_start_transformation(should_be_night)

func _start_transformation(to_night: bool):
	_is_transforming = true
	_transform_progress = 0.0
	_target_morph = 1.0 if to_night else 0.0
	
	transformation_started.emit(to_night)
	
	# Play transformation animation
	if _animation_player and _animation_player.has_animation("transform"):
		_animation_player.play("transform")

func _update_transform(delta: float):
	_transform_progress += delta / morph_duration
	
	if _transform_progress >= 1.0:
		_transform_progress = 1.0
		_is_transforming = false
		_is_night_form = _target_morph > 0.5
		_apply_form(_is_night_form, true)
		transformation_completed.emit(_is_night_form)
	else:
		_update_visual_morph(_transform_progress * _target_morph)

func _update_visual_morph(progress: float):
	# Shader-based morphing between day/night forms
	if _mesh_instance and _mesh_instance.material_override:
		var mat = _mesh_instance.material_override
		if mat is ShaderMaterial:
			mat.set_shader_parameter("morph_progress", progress)

func _apply_form(is_night: bool, instant: bool):
	if not _enemy_data.has("night_form") or not _enemy_data.has("day_form"):
		return
	
	var form_data = _enemy_data.night_form if is_night else _enemy_data.day_form
	
	# Swap mesh if specified
	if form_data.has("mesh") and _mesh_instance:
		var mesh = ResourceLoader.load(form_data.mesh)
		if mesh:
			if instant:
				_mesh_instance.mesh = mesh
			else:
				# Queue for morph transition
				pass
	
	# Apply material
	if form_data.has("material_override") and _mesh_instance:
		var mat = ResourceLoader.load(form_data.material_override)
		if mat:
			_mesh_instance.material_override = mat
	
	# Update AI behavior
	# This would notify the EnemyAI to swap behavior trees

func is_night_form() -> bool:
	return _is_night_form

func force_transformation(to_night: bool):
	if to_night != _is_night_form:
		_start_transformation(to_night)