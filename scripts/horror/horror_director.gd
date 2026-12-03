class_name HorrorDirectorImpl
extends Node

signal horror_intensity_changed(intensity: float)
signal time_of_day_changed(time: int)
signal horror_event_triggered(event_id: String)
signal script_triggered(event_id: String)
signal sanity_threshold_crossed(threshold: int)

static var _instance: HorrorDirector

enum TimeOfDay {
	DAY = 0,
	DUSK = 1,
	NIGHT = 2,
	DAWN = 3
}

var _time_of_day: TimeOfDay = TimeOfDay.DAY
var _time_progress: float = 0.0 # 0.0 to 1.0 within current period
var _day_duration: float = 720.0 # 12 minutes per period = 24 min full cycle
var _horror_intensity: float = 0.0
var _base_intensity: float = 0.1
var _night_intensity_bonus: float = 0.5
var _event_queue: Array[Dictionary] = []
var _active_events: Array[Dictionary] = []
var _event_cooldowns: Dictionary = {}
var _global_cooldown: float = 0.0
var _min_event_interval: float = 30.0
var _max_concurrent_events: int = 3
var _sanity_thresholds: Array[int] = [75, 50, 25, 0]
var _last_crossed_threshold: int = 100

@export var day_length_seconds: float = 720.0

func _enter_tree():
	_instance = self

func _ready():
	_day_duration = day_length_seconds

func _process(delta: float):
	_update_time_of_day(delta)
	_update_horror_intensity(delta)
	_process_event_queue(delta)
	_update_event_cooldowns(delta)

func _update_time_of_day(delta: float):
	_time_progress += delta / _day_duration
	
	if _time_progress >= 1.0:
		_time_progress -= 1.0
		_time_of_day = TimeOfDay((_time_of_day + 1) % 4)
		time_of_day_changed.emit(_time_of_day)
		
		# Trigger ambient changes
		_on_time_transition()

func _on_time_transition():
	match _time_of_day:
		TimeOfDay.DUSK:
			trigger_event("ambient_dusk")
		TimeOfDay.NIGHT:
			trigger_event("ambient_night")
			_increase_dynamic_horror()
		TimeOfDay.DAWN:
			trigger_event("ambient_dawn")
			_decrease_dynamic_horror()
		TimeOfDay.DAY:
			trigger_event("ambient_day")
		_:
			pass

func _update_horror_intensity(delta: float):
	var target_intensity = _base_intensity
	
	if _time_of_day == TimeOfDay.NIGHT:
		target_intensity += _night_intensity_bonus
	elif _time_of_day == TimeOfDay.DUSK:
		target_intensity += _night_intensity_bonus * 0.5
	elif _time_of_day == TimeOfDay.DAWN:
		target_intensity += _night_intensity_bonus * 0.3
	
	# Add dynamic horror from active events
	for event in _active_events:
		target_intensity += event.get("intensity_bonus", 0.0)
	
	target_intensity = clamp(target_intensity, 0.0, 1.0)
	_horror_intensity = lerp(_horror_intensity, target_intensity, 2.0 * delta)
	
	horror_intensity_changed.emit(_horror_intensity)

func _increase_dynamic_horror():
	# Increase chance of dynamic AI horror behaviors
	pass

func _decrease_dynamic_horror():
	# Decrease dynamic horror
	pass

func _process_event_queue(delta: float):
	if _global_cooldown > 0.0:
		_global_cooldown -= delta
		return
	
	if _active_events.size() >= _max_concurrent_events:
		return
	
	# Process scheduled events
	for event in _event_queue:
		if event.get("trigger_time", 0.0) <= Time.get_ticks_msec() / 1000.0:
			_activate_event(event)
			_event_queue.erase(event)
			break

func _activate_event(event: Dictionary):
	_active_events.append(event)
	_global_cooldown = _min_event_interval
	
	horror_event_triggered.emit(event.get("id", "unknown"))
	
	# Schedule event end
	var duration = event.get("duration", 10.0)
	call_deferred("_end_event", event.get("id", "unknown"), duration)

func _end_event(event_id: String, delay: float):
	await get_tree().create_timer(delay).timeout
	
	for i in range(_active_events.size()):
		if _active_events[i].get("id") == event_id:
			_active_events.remove_at(i)
			break

func _update_event_cooldowns(delta: float):
	for key in _event_cooldowns:
		_event_cooldowns[key] -= delta
		if _event_cooldowns[key] <= 0.0:
			_event_cooldowns.erase(key)

static func get_instance() -> HorrorDirectorImpl:
	return _instance

func trigger_event(event_id: String):
	if _event_cooldowns.has(event_id):
		return
	
	var event_data = _get_event_data(event_id)
	if not event_data:
		return
	
	var cooldown = event_data.get("cooldown", 60.0)
	_event_cooldowns[event_id] = cooldown
	
	if event_data.get("immediate", false):
		_activate_event(event_data)
	else:
		# Schedule for later
		event_data["trigger_time"] = Time.get_ticks_msec() / 1000.0 + randf_range(0.0, 5.0)
		_event_queue.append(event_data)

func _get_event_data(event_id: String) -> Dictionary:
	# In practice, load from data/horror/events.json
	var events = {
		"ambient_dusk": {"id": "ambient_dusk", "intensity_bonus": 0.1, "duration": 300.0, "immediate": true},
		"ambient_night": {"id": "ambient_night", "intensity_bonus": 0.2, "duration": 300.0, "immediate": true},
		"ambient_dawn": {"id": "ambient_dawn", "intensity_bonus": -0.1, "duration": 300.0, "immediate": true},
		"ambient_day": {"id": "ambient_day", "intensity_bonus": 0.0, "duration": 300.0, "immediate": true},
		"surasa_reveal": {"id": "surasa_reveal", "intensity_bonus": 0.3, "duration": 10.0, "cooldown": 300.0},
		"surasa_transformation": {"id": "surasa_transformation", "intensity_bonus": 0.4, "duration": 15.0, "cooldown": 300.0},
		"jumpscare_mirror": {"id": "jumpscare_mirror", "intensity_bonus": 0.5, "duration": 3.0, "cooldown": 120.0},
		"jumpscare_corpse": {"id": "jumpscare_corpse", "intensity_bonus": 0.4, "duration": 3.0, "cooldown": 180.0},
		"hallucination_whispers": {"id": "hallucination_whispers", "intensity_bonus": 0.2, "duration": 20.0, "cooldown": 60.0}
	}
	
	return events.get(event_id, {})

func get_horror_intensity() -> float:
	return _horror_intensity

func get_intensity_multiplier() -> float:
	return 1.0 + _horror_intensity

func get_time_of_day() -> int:
	return _time_of_day

func is_night() -> bool:
	return _time_of_day == TimeOfDay.NIGHT

func is_dusk_or_night() -> bool:
	return _time_of_day == TimeOfDay.DUSK or _time_of_day == TimeOfDay.NIGHT

func set_time_of_day(time: int):
	_time_of_day = TimeOfDay(clamp(time, 0, 3))
	_time_progress = 0.0

func set_intensity_override(intensity: float):
	_base_intensity = clamp(intensity, 0.0, 1.0)

func reset():
	_time_of_day = TimeOfDay.DAY
	_time_progress = 0.0
	_horror_intensity = _base_intensity
	_event_queue.clear()
	_active_events.clear()
	_event_cooldowns.clear()
	_global_cooldown = 0.0
	_last_crossed_threshold = 100

func get_save_data() -> Dictionary:
	return {
		"time_of_day": _time_of_day,
		"time_progress": _time_progress,
		"horror_intensity": _horror_intensity,
		"active_events": _active_events,
		"event_cooldowns": _event_cooldowns
	}

func load_save_data(data: Dictionary):
	_time_of_day = data.get("time_of_day", TimeOfDay.DAY)
	_time_progress = data.get("time_progress", 0.0)
	_horror_intensity = data.get("horror_intensity", _base_intensity)
	_active_events = data.get("active_events", [])
	_event_cooldowns = data.get("event_cooldowns", {})