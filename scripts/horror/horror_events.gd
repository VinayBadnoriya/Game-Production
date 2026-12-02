class_name HorrorEvents
extends Node

signal event_triggered(event_id: String)
signal jumpscare_triggered(jumpscare_type: String)

var _triggered_events: Dictionary = {}
var _player: Node
var _horror_director: HorrorDirector

func _ready():
	_horror_director = HorrorDirector.get_instance()
	_player = get_tree().get_first_node_in_group("player")

func check_triggers(player_position: Vector3, sanity: float, is_night: bool):
	# Scripted jumpscare triggers based on location, sanity, time
	
	# Mirror jumpscare - Act 3 city
	if _check_area_trigger("mirror_hall", player_position) and sanity < 60:
		_trigger_once("jumpscare_mirror", "_trigger_mirror_jumpscare")
	
	# Corpse sits up - Act 2 beach
	if _check_area_trigger("mass_grave", player_position) and is_night:
		_trigger_once("jumpscare_corpse", "_trigger_corpse_jumpscare")
	
	# False ally - Act 4 palace
	if _check_area_trigger("illusion_garden", player_position) and sanity < 40:
		_trigger_once("hallucination_false_ally", "_trigger_false_ally")
	
	# Reflection horror - Act 4 palace
	if _check_area_trigger("reflection_pool", player_position):
		_trigger_once("hallucination_reflection", "_trigger_reflection_horror")

func _check_area_trigger(area_id: String, position: Vector3) -> bool:
	# In practice, check against Area3D nodes in the scene
	# For now, return false
	return false

func _trigger_once(event_id: String, method_name: String):
	if _triggered_events.has(event_id):
		return
	
	_triggered_events[event_id] = true
	call(method_name)
	_horror_director.trigger_event(event_id)

func _trigger_mirror_jumpscare():
	jumpscare_triggered.emit("mirror")
	# Visual: mirror reflection moves independently
	# Audio: sudden loud noise
	# Sanity hit
	
	var player = _player
	if player and player.has_method("drain_sanity"):
		player.drain_sanity(15.0)

func _trigger_corpse_jumpscare():
	jumpscare_triggered.emit("corpse")
	# Visual: corpse animation
	# Audio: wet tearing sound + scream
	
	var player = _player
	if player and player.has_method("drain_sanity"):
		player.drain_sanity(20.0)

func _trigger_false_ally():
	# Visual: Lakshmana/Hanuman appears but distorted
	# Audio: corrupted voice lines
	# Sanity hit
	
	var player = _player
	if player and player.has_method("drain_sanity"):
		player.drain_sanity(25.0)

func _trigger_reflection_horror():
	# Visual: reflection shows true rakshasa form
	# Audio: layered whispers
	
	var player = _player
	if player and player.has_method("drain_sanity"):
		player.drain_sanity(10.0)

func trigger_scripted_event(event_id: String):
	# For cutscene-integrated horror events
	match event_id:
		"surasa_reveal":
			_trigger_surasa_reveal()
		"surasa_transformation":
			_trigger_surasa_transformation()
		"kumbhakarna_awakening":
			_trigger_kumbhakarna_awakening()
		"indrajit_illusion":
			_trigger_indrajit_illusion()
		"ravana_true_form":
			_trigger_ravana_true_form()
		_:
			pass

func _trigger_surasa_reveal():
	# Water churns, massive serpent emerges
	# Screen shake, audio swell
	HorrorDirector.get_instance().trigger_event("surasa_reveal")

func _trigger_surasa_transformation():
	# Surasa sheds skin, reveals true multi-headed form
	# Intense visual morph, bone-crunching sounds
	HorrorDirector.get_instance().trigger_event("surasa_transformation")

func _trigger_kumbhakarna_awakening():
	# Ground shakes, massive form rises
	# Slow-motion sequence, heavy breathing
	HorrorDirector.get_instance().trigger_event("kumbhakarna_awakening")

func _trigger_indrajit_illusion():
	# Multiple Indrajits appear, player must find real one
	# Visual glitches, conflicting audio cues
	HorrorDirector.get_instance().trigger_event("indrajit_illusion")

func _trigger_ravana_true_form():
	# Ten heads manifest, reality distorts
	# Maximum horror intensity, sanity drain
	HorrorDirector.get_instance().trigger_event("ravana_true_form")

func reset():
	_triggered_events.clear()