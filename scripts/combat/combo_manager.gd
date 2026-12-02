class_name ComboManager
extends RefCounted

var _combo_data: Dictionary = {}

func _init():
	_load_combo_data()

func _load_combo_data():
	# In practice, this would load from data/weapons/<weapon>_combos.json
	# For now, define base combos for each weapon type
	_combo_data = {
		"bow": {
			"light": {
				"max_combo": 4,
				"transitions": {
					0: ["light", "heavy"],
					1: ["light", "heavy"],
					2: ["light", "heavy"],
					3: ["heavy"]
				},
				"damage_multipliers": [1.0, 1.1, 1.2, 1.5],
				"frame_data": {
					"light": {"startup": 8, "active": 4, "recovery": 12, "cancel_window": 0.3},
					"heavy": {"startup": 15, "active": 6, "recovery": 20, "cancel_window": 0.2}
				}
			}
		},
		"sword": {
			"light": {
				"max_combo": 5,
				"transitions": {
					0: ["light", "heavy"],
					1: ["light", "heavy"],
					2: ["light", "heavy"],
					3: ["light", "heavy"],
					4: ["heavy"]
				},
				"damage_multipliers": [1.0, 1.05, 1.1, 1.2, 1.5],
				"frame_data": {
					"light": {"startup": 6, "active": 3, "recovery": 10, "cancel_window": 0.25},
					"heavy": {"startup": 12, "active": 5, "recovery": 18, "cancel_window": 0.15}
				}
			}
		}
	}

func can_combo(current_combo: int, next_attack: String) -> bool:
	var weapon_type = _get_weapon_type()
	var data = _combo_data.get(weapon_type, {}).get("light", {})
	var transitions = data.get("transitions", {})
	
	var allowed = transitions.get(current_combo, [])
	return next_attack in allowed

func get_combo_damage_multiplier(combo_count: int) -> float:
	var weapon_type = _get_weapon_type()
	var data = _combo_data.get(weapon_type, {}).get("light", {})
	var multipliers = data.get("damage_multipliers", [1.0])
	
	if combo_count < multipliers.size():
		return multipliers[combo_count]
	return multipliers[-1]

func get_frame_data(attack_type: String) -> Dictionary:
	var weapon_type = _get_weapon_type()
	var data = _combo_data.get(weapon_type, {}).get("light", {})
	var frame_data = data.get("frame_data", {})
	return frame_data.get(attack_type, {})

func get_max_combo() -> int:
	var weapon_type = _get_weapon_type()
	var data = _combo_data.get(weapon_type, {}).get("light", {})
	return data.get("max_combo", 4)

func _get_weapon_type() -> String:
	# In practice, get from equipped weapon data
	return "bow"

func register_custom_combo(weapon_id: String, combo_data: Dictionary):
	_combo_data[weapon_id] = combo_data

func get_combo_list(weapon_id: String) -> Array[Dictionary]:
	var data = _combo_data.get(weapon_id, {})
	var combos = []
	
	for key in data:
		var combo = data[key]
		combos.append({
			"name": key,
			"max_hits": combo.get("max_combo", 0),
			"transitions": combo.get("transitions", {}),
			"multipliers": combo.get("damage_multipliers", [])
		})
	
	return combos