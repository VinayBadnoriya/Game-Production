extends GutTest

var equipment_system

func before_each():
	equipment_system = EquipmentSystem.get_instance()
	equipment_system._equipped = {"bow": "", "armor": "", "accessory": ""}
	equipment_system._inventory.clear()
	equipment_system._item_levels.clear()

func test_equip_valid_item():
	assert_true(equipment_system.equip("bow", "kodanda_bow"))
	assert_eq(equipment_system.get_equipped("bow"), "kodanda_bow")

func test_equip_invalid_slot():
	assert_false(equipment_system.equip("invalid_slot", "kodanda_bow"))

func test_equip_nonexistent_item():
	assert_false(equipment_system.equip("bow", "nonexistent_bow"))

func test_unequip():
	equipment_system.equip("bow", "kodanda_bow")
	assert_true(equipment_system.unequip("bow"))
	assert_eq(equipment_system.get_equipped("bow"), "")

func test_inventory_management():
	equipment_system.add_to_inventory("dark_essence", 5)
	assert_eq(equipment_system.get_inventory_count("dark_essence"), 5)
	
	assert_true(equipment_system.remove_from_inventory("dark_essence", 3))
	assert_eq(equipment_system.get_inventory_count("dark_essence"), 2)
	
	assert_false(equipment_system.remove_from_inventory("dark_essence", 5))

func test_has_materials():
	equipment_system.add_to_inventory("rakshasa_claw", 3)
	equipment_system.add_to_inventory("divine_wood", 5)
	
	var materials = {"rakshasa_claw": 3, "divine_wood": 5}
	assert_true(equipment_system.has_materials(materials))
	
	materials["divine_wood"] = 10
	assert_false(equipment_system.has_materials(materials))

func test_crafting_requirements():
	# Test skill requirement
	var recipe = equipment_system._crafting_recipes.get("kodanda_divine")
	assert_not_null(recipe)
	
	# Should fail without skill
	assert_false(equipment_system.can_craft("kodanda_divine"))
	
	# Mock unlock skill
	# In practice, this would check SkillTree.is_unlocked
	
	# Test material requirement
	var materials = {"kodanda_enhanced": 1, "surya_essence": 1, "naga_scale": 10}
	assert_false(equipment_system.has_materials(materials))

func test_item_level():
	equipment_system._item_levels["kodanda_bow"] = 2
	assert_eq(equipment_system.get_item_level("kodanda_bow"), 2)
	
	equipment_system._item_levels.erase("kodanda_bow")
	assert_eq(equipment_system.get_item_level("kodanda_bow"), 0)

func test_set_bonus():
	equipment_system._equipped["accessory"] = "sanity_talisman"
	var bonus = equipment_system.get_set_bonus("sage_set")
	# sanity_talisman has set_bonus: "sage_set"
	assert_true(bonus.has("sanity_regen") or bonus.has("horror_resistance"))