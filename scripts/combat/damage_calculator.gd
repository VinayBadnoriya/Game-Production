class_name DamageCalculator
extends RefCounted

const CRITICAL_MULTIPLIER: float = 2.0
const POSTURE_DAMAGE_MULTIPLIER: float = 1.2

func calculate(base_damage: float, damage_type: int, defender_stats: Dictionary) -> float:
	var damage = base_damage
	
	# Apply armor reduction for physical damage
	if damage_type == Globals.DamageType.PHYSICAL:
		var armor = defender_stats.get("armor", 0.0)
		damage = _apply_armor(damage, armor)
	
	# Apply resistances
	var resistances = defender_stats.get("resistances", {})
	if resistances:
		var resistance = _get_resistance_for_type(resistances, damage_type)
		damage *= (1.0 - resistance)
	
	# Apply critical hit chance
	if _roll_critical(defender_stats):
		damage *= CRITICAL_MULTIPLIER
	
	# Minimum damage of 1
	return max(damage, 1.0)

func calculate_posture_damage(base_damage: float, damage_type: int) -> float:
	var mult = 1.0
	match damage_type:
		Globals.DamageType.PHYSICAL: mult = 1.0
		Globals.DamageType.FIRE: mult = 0.8
		Globals.DamageType.DIVINE: mult = 1.5
		Globals.DamageType.POISON: mult = 0.5
		Globals.DamageType.PSYCHIC: mult = 2.0
		_: mult = 1.0
	
	return base_damage * mult * POSTURE_DAMAGE_MULTIPLIER

func _apply_armor(damage: float, armor: float) -> float:
	# Armor formula: damage * (100 / (100 + armor))
	var reduction = 100.0 / (100.0 + max(armor, 0.0))
	return damage * reduction

func _get_resistance_for_type(resistances: Dictionary, damage_type: int) -> float:
	var key = _damage_type_to_string(damage_type).to_lower()
	return resistances.get(key, 0.0)

func _damage_type_to_string(damage_type: int) -> String:
	match damage_type:
		Globals.DamageType.PHYSICAL: return "physical"
		Globals.DamageType.FIRE: return "fire"
		Globals.DamageType.DIVINE: return "divine"
		Globals.DamageType.POISON: return "poison"
		Globals.DamageType.PSYCHIC: return "psychic"
		_: return "physical"

func _roll_critical(defender_stats: Dictionary) -> bool:
	var crit_chance = defender_stats.get("crit_chance", 0.0)
	return randf() < crit_chance

func calculate_healing(base_heal: float, target_stats: Dictionary) -> float:
	var heal = base_heal
	var heal_mod = target_stats.get("healing_received_mod", 1.0)
	return heal * heal_mod

func calculate_sanity_damage(base_damage: float, horror_intensity: float, sanity_resistance: float) -> float:
	var damage = base_damage * (1.0 + horror_intensity)
	damage *= (1.0 - sanity_resistance)
	return max(damage, 0.0)

static func get_damage_type_name(type: int) -> String:
	match type:
		Globals.DamageType.PHYSICAL: return "Physical"
		Globals.DamageType.FIRE: return "Fire"
		Globals.DamageType.DIVINE: return "Divine"
		Globals.DamageType.POISON: return "Poison"
		Globals.DamageType.PSYCHIC: return "Psychic"
		_: return "Unknown"