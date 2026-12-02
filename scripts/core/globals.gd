class_name Globals
extends Node

const GAME_VERSION: String = "1.0.0-mvp"
const SAVE_VERSION: int = 1
const MAX_SAVE_SLOTS: int = 3

enum TimeOfDay {
	DAY,
	DUSK,
	NIGHT,
	DAWN
}

enum DamageType {
	PHYSICAL,
	FIRE,
	DIVINE,
	POISON,
	PSYCHIC
}

enum EnemyArchetype {
	GRUNT,
	ELITE,
	MINIBOSS,
	BOSS
}

enum SkillBranch {
	DHARMA,
	KSHATRA,
	YOGA
}

enum BlessingType {
	AGNI,
	VAYU,
	VARUNA,
	SURYA
}

enum EquipmentSlot {
	BOW,
	ARMOR,
	ACCESSORY
}

const INPUT_ACTIONS: Array[String] = [
	"action_move_up", "action_move_down", "action_move_left", "action_move_right",
	"action_dodge", "action_sprint", "action_light_attack", "action_heavy_attack",
	"action_parry", "action_block", "action_astra_1", "action_astra_2",
	"action_astra_3", "action_astra_4", "action_interact", "action_jump",
	"action_crouch", "action_camera_orbit"
]

const COLLISION_LAYERS: Dictionary = {
	"player": 1,
	"enemy": 2,
	"player_hitbox": 3,
	"enemy_hitbox": 4,
	"environment": 5,
	"trigger": 6,
	"companion": 7,
	"projectile": 8
}

const COLLISION_MASKS: Dictionary = {
	"player": 2 | 5 | 6 | 7,
	"enemy": 1 | 3 | 5 | 7,
	"player_hitbox": 2 | 4,
	"enemy_hitbox": 1 | 3,
	"companion": 1 | 2 | 5,
	"projectile": 1 | 2 | 5
}

signal game_paused()
signal game_resumed()
signal save_requested(slot: int)
signal load_requested(slot: int)
signal settings_changed(key: String, value: Variant)

func _init():
	pass

func get_collision_layer(name: String) -> int:
	return COLLISION_LAYERS.get(name, 1)

func get_collision_mask(name: String) -> int:
	return COLLISION_MASKS.get(name, 1)

func is_valid_damage_type(type: int) -> bool:
	return type in DamageType

func is_valid_archetype(type: int) -> bool:
	return type in EnemyArchetype