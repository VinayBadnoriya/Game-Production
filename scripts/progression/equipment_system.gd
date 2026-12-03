class_name EquipmentSystem
extends Node

signal equipment_changed(slot: String, item_id: String)
signal item_crafted(item_id: String)
signal item_upgraded(item_id: String, new_level: int)

static var _instance: EquipmentSystem

var _equipped: Dictionary = {
	"bow": "",
	"armor": "",
	"accessory": ""
}
var _inventory: Dictionary = {}
var _item_levels: Dictionary = {}
var _crafting_recipes: Dictionary = {}
var _mythology_db: MythologyDatabase

func _enter_tree():
	_instance = self

func _ready():
	_mythology_db = MythologyDatabase.get_instance()
	_load_crafting_recipes()

func _load_crafting_recipes():
	_crafting_recipes = {
		"kodanda_enhanced": {
			"result": "kodanda_enhanced",
			"materials": {"kodanda_bow": 1, "divine_wood": 5, "rakshasa_claw": 3},
			"gold_cost": 500,
			"requirements": {"skill": "divine_archer"}
		},
		"kodanda_divine": {
			"result": "kodanda_divine",
			"materials": {"kodanda_enhanced": 1, "surya_essence": 1, "naga_scale": 10},
			"gold_cost": 2000,
			"requirements": {"skill": "astra_mastery"}
		},
		"reinforced_armor": {
			"result": "reinforced_armor",
			"materials": {"standard_armor": 1, "iron_ingot": 10, "rakshasa_fang": 2},
			"gold_cost": 800
		},
		"blessed_armor": {
			"result": "blessed_armor",
			"materials": {"reinforced_armor": 1, "holy_water": 5, "surasa_venom_sac": 1},
			"gold_cost": 1500,
			"requirements": {"blessing": "varuna"}
		},
		"greater_sanity_talisman": {
			"result": "greater_sanity_talisman",
			"materials": {"sanity_talisman": 1, "purified_essence": 3, "memory_fragment": 5},
			"gold_cost": 1000
		}
	}

static func get_instance() -> EquipmentSystem:
	return _instance

func equip(slot: String, item_id: String) -> bool:
	if not _equipped.has(slot):
		return false
	
	var item_data = _mythology_db.get_weapon(item_id)
	if not item_data:
		return false
	
	# Check slot compatibility
	var item_type = item_data.get("type", "")
	var valid_types = {
		"bow": ["bow"],
		"armor": ["armor"],
		"accessory": ["accessory", "talisman", "amulet", "ring"]
	}
	
	if item_type not in valid_types.get(slot, []):
		return false
	
	# Unequip current
	var old_item = _equipped[slot]
	if old_item != "":
		_equipped[slot] = ""
		equipment_changed.emit(slot, "")
	
	# Equip new
	_equipped[slot] = item_id
	equipment_changed.emit(slot, item_id)
	
	# Apply stats
	_apply_equipment_stats()
	return true

func unequip(slot: String) -> bool:
	if not _equipped.has(slot) or _equipped[slot] == "":
		return false
	
	_equipped[slot] = ""
	equipment_changed.emit(slot, "")
	_apply_equipment_stats()
	return true

func get_equipped(slot: String) -> String:
	return _equipped.get(slot, "")

func get_all_equipped() -> Dictionary:
	return _equipped.duplicate()

func _apply_equipment_stats():
	var player = get_tree().get_first_node_in_group("player")
	if not player:
		return
	
	# Stats would be applied to player's CombatComponent
	pass

func add_to_inventory(item_id: String, amount: int = 1):
	var current = _inventory.get(item_id, 0)
	_inventory[item_id] = current + amount

func remove_from_inventory(item_id: String, amount: int = 1) -> bool:
	var current = _inventory.get(item_id, 0)
	if current >= amount:
		_inventory[item_id] = current - amount
		if _inventory[item_id] <= 0:
			_inventory.erase(item_id)
		return true
	return false

func get_inventory_count(item_id: String) -> int:
	return _inventory.get(item_id, 0)

func has_materials(materials: Dictionary) -> bool:
	for item_id in materials:
		if get_inventory_count(item_id) < materials[item_id]:
			return false
	return true

func craft(recipe_id: String) -> bool:
	if not _crafting_recipes.has(recipe_id):
		return false
	
	var recipe = _crafting_recipes[recipe_id]
	
	# Check requirements
	if recipe.has("requirements"):
		var reqs = recipe.requirements
		if reqs.has("skill"):
			if not SkillTree.get_instance().is_unlocked(reqs.skill):
				return false
		if reqs.has("blessing"):
			if not DivineBlessings.get_instance().is_unlocked(reqs.blessing):
				return false
	
	# Check materials
	if not has_materials(recipe.materials):
		return false
	
	# Check gold
	var player = get_tree().get_first_node_in_group("player")
	if player and player.has_method("get_gold"):
		if player.get_gold() < recipe.get("gold_cost", 0):
			return false
	
	# Consume materials
	for item_id in recipe.materials:
		remove_from_inventory(item_id, recipe.materials[item_id])
	
	# Consume gold
	if player and player.has_method("spend_gold"):
		player.spend_gold(recipe.get("gold_cost", 0))
	
	# Give result
	add_to_inventory(recipe.result, 1)
	item_crafted.emit(recipe.result)
	
	return true

func can_craft(recipe_id: String) -> bool:
	if not _crafting_recipes.has(recipe_id):
		return false
	
	var recipe = _crafting_recipes[recipe_id]
	
	if recipe.has("requirements"):
		var reqs = recipe.requirements
		if reqs.has("skill"):
			if not SkillTree.get_instance().is_unlocked(reqs.skill):
				return false
		if reqs.has("blessing"):
			if not DivineBlessings.get_instance().is_unlocked(reqs.blessing):
				return false
	
	return has_materials(recipe.materials)

func upgrade_item(item_id: String) -> bool:
	var current_level = _item_levels.get(item_id, 0)
	var max_level = 5
	
	if current_level >= max_level:
		return false
	
	# Check upgrade materials
	var upgrade_cost = _get_upgrade_cost(item_id, current_level + 1)
	if not has_materials(upgrade_cost):
		return false
	
	for material_id in upgrade_cost:
		remove_from_inventory(material_id, upgrade_cost[material_id])
	
	_item_levels[item_id] = current_level + 1
	item_upgraded.emit(item_id, current_level + 1)
	
	return true

func _get_upgrade_cost(item_id_param: String, target_level: int) -> Dictionary:
	# Return materials needed for upgrade
	return {}

func get_item_level(item_id: String) -> int:
	return _item_levels.get(item_id, 0)

func get_set_bonus(set_name: String) -> Dictionary:
	var equipped_items = []
	for slot in _equipped:
		var item_id = _equipped[slot]
		if item_id != "":
			var item_data = _mythology_db.get_weapon(item_id)
			if item_data and item_data.get("set_bonus") == set_name:
				equipped_items.append(item_id)
	
	var piece_count = equipped_items.size()
	var bonuses = {}
	
	match set_name:
		"sage_set":
			if piece_count >= 2:
				bonuses.sanity_regen = 5.0
			if piece_count >= 3:
				bonuses.horror_resistance = 0.2
		"warrior_set":
			if piece_count >= 2:
				bonuses.damage = 1.15
			if piece_count >= 3:
				bonuses.posture_damage = 1.25
		_:
			pass
	
	return bonuses

func get_save_data() -> Dictionary:
	return {
		"equipped": _equipped,
		"inventory": _inventory,
		"item_levels": _item_levels
	}

func load_save_data(data: Dictionary):
	_equipped = data.get("equipped", {"bow": "", "armor": "", "accessory": ""})
	_inventory = data.get("inventory", {})
	_item_levels = data.get("item_levels", {})
	
	# Re-apply equipment
	for slot in _equipped:
		if _equipped[slot] != "":
			equip(slot, _equipped[slot])