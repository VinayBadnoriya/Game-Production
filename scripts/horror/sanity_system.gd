class_name SanitySystem
extends Node

signal sanity_changed(current: float, max: float)
signal threshold_crossed(threshold: int, is_descending: bool)
signal hallucination_triggered(type: String, intensity: float)

@export var max_sanity: float = 100.0
@export var base_drain_rate: float = 1.0 # per second at max horror
@export var combat_drain_multiplier: float = 2.0
@export var horror_drain_multiplier: float = 5.0
@export var sanity_regen_rate: float = 2.0
@export var regen_delay: float = 5.0
@export var thresholds: Array[int] = [75, 50, 25, 0]

var _current_sanity: float = 100.0
var _regen_timer: float = 0.0
var _is_draining: bool = false
var _horror_director: HorrorDirector
var _player: Node

func _ready():
	_horror_director = HorrorDirector.get_instance()
	_player = get_tree().get_first_node_in_group("player")
	_current_sanity = max_sanity

func _process(delta: float):
	_update_sanity(delta)

func _update_sanity(delta: float):
	if not _player:
		return
	
	var drain = 0.0
	
	# Base drain from horror intensity
	var horror_intensity = _horror_director.get_horror_intensity()
	if horror_intensity > 0.2:
		drain += base_drain_rate * horror_intensity * horror_drain_multiplier
	
	# Combat drain
	if _player.is_in_combat():
		drain *= combat_drain_multiplier
	
	# Environment drain (darkness, gore, etc.)
	drain += _calculate_environment_drain()
	
	if drain > 0.0:
		_drain_sanity(drain * delta)
		_regen_timer = regen_delay
	else:
		_regen_timer -= delta
		if _regen_timer <= 0.0:
			_regenerate_sanity(delta)

func _calculate_environment_drain() -> float:
	var drain = 0.0
	
	# Darkness
	if _horror_director.is_night():
		drain += 0.5
	
	# Proximity to corrupted zones
	# Proximity to dead bodies
	# Low light areas
	
	return drain

func _drain_sanity(amount: float):
	var old_sanity = _current_sanity
	_current_sanity = max(_current_sanity - amount, 0.0)
	
	sanity_changed.emit(_current_sanity, max_sanity)
	
	_check_thresholds(old_sanity, _current_sanity)

func _regenerate_sanity(delta: float):
	if _current_sanity >= max_sanity:
		return
	
	var old_sanity = _current_sanity
	_current_sanity = min(_current_sanity + sanity_regen_rate * delta, max_sanity)
	sanity_changed.emit(_current_sanity, max_sanity)
	
	_check_thresholds(old_sanity, _current_sanity)

func _check_thresholds(old: float, new: float):
	for threshold in thresholds:
		var old_above = old > threshold
		var new_above = new > threshold
		
		if old_above != new_above:
			threshold_crossed.emit(threshold, not new_above)
			
			if not new_above:
				_trigger_hallucination(threshold)

func _trigger_hallucination(threshold: int):
	var types = {
		75: ["visual_noise", "audio_distortion"],
		50: ["false_enemies", "geometry_shift", "whispers"],
		25: ["false_ui", "control_reversal", "memory_fragments"],
		0: ["total_breakdown", "false_game_over", "save_corruption"]
	}
	
	var available = types.get(threshold, ["visual_noise"])
	var type = available[randi() % available.size()]
	var intensity = 1.0 - (threshold / 100.0)
	
	hallucination_triggered.emit(type, intensity)

func drain(amount: float):
	_drain_sanity(amount)

func restore(amount: float):
	var old_sanity = _current_sanity
	_current_sanity = min(_current_sanity + amount, max_sanity)
	sanity_changed.emit(_current_sanity, max_sanity)
	_check_thresholds(old_sanity, _current_sanity)

func get_sanity() -> float:
	return _current_sanity

func get_sanity_percent() -> float:
	return _current_sanity / max_sanity

func set_sanity(value: float):
	_current_sanity = clamp(value, 0.0, max_sanity)
	sanity_changed.emit(_current_sanity, max_sanity)

func is_below_threshold(threshold: int) -> bool:
	return _current_sanity <= threshold

func get_current_threshold() -> int:
	for t in thresholds:
		if _current_sanity <= t:
			return t
	return thresholds[0]