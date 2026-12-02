class_name HitboxHurtbox
extends Area3D

signal hit_detected(target: Node, damage: float, damage_type: int, knockback: Vector3)
signal hurt_detected(source: Node, damage: float, damage_type: int)

@export var hitbox_shape: CollisionShape3D
@export var hurtbox_shape: CollisionShape3D
@export var hitbox_layer: int = 3
@export var hurtbox_layer: int = 4

var _owner: Node
var _combat_component: CombatComponent
var _current_attack_data: Dictionary = {}
var _active_hitboxes: Array[RID] = []
var _hit_targets: Array[RID] = []

func _ready():
	_set_collision_layers()
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)

func setup(owner: Node, combat_component: CombatComponent):
	_owner = owner
	_combat_component = combat_component
	
	if hitbox_shape:
		hitbox_shape.disabled = true
	if hurtbox_shape:
		hurtbox_shape.disabled = false

func _set_collision_layers():
	if hitbox_shape:
		hitbox_shape.set_collision_layer(hitbox_layer)
		hitbox_shape.set_collision_mask(Globals.get_collision_mask("player_hitbox"))
	
	if hurtbox_shape:
		hurtbox_shape.set_collision_layer(hurtbox_layer)
		hurtbox_shape.set_collision_mask(Globals.get_collision_mask("enemy_hitbox"))

func activate_hitbox(attack_data: Dictionary):
	_current_attack_data = attack_data
	_hit_targets.clear()
	
	if hitbox_shape:
		hitbox_shape.disabled = false

func deactivate_hitbox():
	_current_attack_data = {}
	_hit_targets.clear()
	
	if hitbox_shape:
		hitbox_shape.disabled = true

func _on_area_entered(area: Area3D):
	if area == _owner:
		return
	
	var target = area.get_parent()
	if not target:
		return
	
	# Check if it's a hitbox hitting a hurtbox
	if area.get_collision_layer() == hurtbox_layer:
		# Our hitbox hit their hurtbox
		_process_hit(target, area)
	# Check if it's a hurtbox hit by a hitbox
	elif area.get_collision_layer() == hitbox_layer:
		# Their hitbox hit our hurtbox
		_process_hurt(target, area)

func _on_area_exited(area: Area3D):
	# Clean up hit tracking if needed
	pass

func _process_hit(target: Node, hit_area: Area3D):
	var target_rid = target.get_rid()
	if target_rid in _hit_targets:
		return
	
	_hit_targets.append(target_rid)
	
	if not target.has_method("take_damage"):
		return
	
	var damage = _current_attack_data.get("damage", 25.0)
	var damage_type = _current_attack_data.get("damage_type", Globals.DamageType.PHYSICAL)
	var knockback = _current_attack_data.get("knockback", Vector3.ZERO)
	
	var final_damage = target.take_damage(damage, damage_type, _owner)
	
	if final_damage > 0:
		hit_detected.emit(target, final_damage, damage_type, knockback)
		
		# Apply knockback if target is a physics body
		if target is CharacterBody3D or target is RigidBody3D:
			_apply_knockback(target, knockback)
		
		# Hit effects
		_spawn_hit_effects(hit_area.global_position, damage_type)

func _process_hurt(source: Node, hit_area: Area3D):
	if not _owner.has_method("take_damage"):
		return
	
	var damage = 25.0 # Would come from attacker's data
	var damage_type = Globals.DamageType.PHYSICAL
	
	_owner.take_damage(damage, damage_type, source)
	hurt_detected.emit(source, damage, damage_type)

func _apply_knockback(target: Node, knockback: Vector3):
	if target is CharacterBody3D:
		target.velocity += knockback
	elif target is RigidBody3D:
		target.apply_impulse(knockback)

func _spawn_hit_effects(position: Vector3, damage_type: int):
	# Spawn particles, sounds, hit pause, etc.
	var effect_scene = _get_effect_for_type(damage_type)
	if effect_scene:
		var effect = effect_scene.instantiate()
		effect.global_position = position
		get_tree().root.add_child(effect)

func _get_effect_for_type(damage_type: int) -> PackedScene:
	match damage_type:
		Globals.DamageType.PHYSICAL: return preload("res://assets/effects/hit_physical.tscn")
		Globals.DamageType.FIRE: return preload("res://assets/effects/hit_fire.tscn")
		Globals.DamageType.DIVINE: return preload("res://assets/effects/hit_divine.tscn")
		Globals.DamageType.POISON: return preload("res://assets/effects/hit_poison.tscn")
		Globals.DamageType.PSYCHIC: return preload("res://assets/effects/hit_psychic.tscn")
		_: return null

func set_hitbox_shape(shape: Shape3D):
	if hitbox_shape:
		hitbox_shape.shape = shape

func set_hurtbox_shape(shape: Shape3D):
	if hurtbox_shape:
		hurtbox_shape.shape = shape