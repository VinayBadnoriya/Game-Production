extends GutTest

var db

func before_each():
	db = MythologyDatabase.get_instance()
	# Wait for database to load
	var frames = 0
	while not db.has_signal("database_loaded") and frames < 120:
		await get_tree().process_frame
		frames += 1

func test_enemy_data_loaded():
	var enemy = db.get_enemy("rakshasa_scout")
	assert_not_null(enemy)
	assert_true(enemy.has("id"))
	assert_eq(enemy.id, "rakshasa_scout")
	assert_true(enemy.has("name"))
	assert_true(enemy.has("archetype"))
	assert_true(enemy.has("base_stats"))
	assert_true(enemy.has("day_form"))
	assert_true(enemy.has("night_form"))
	assert_true(enemy.has("abilities"))

func test_enemy_base_stats_structure():
	var enemy = db.get_enemy("rakshasa_scout")
	var stats = enemy.base_stats
	assert_true(stats.has("health"))
	assert_true(stats.has("posture"))
	assert_true(stats.has("stamina"))
	assert_gt(stats.health, 0)
	assert_gt(stats.posture, 0)
	assert_gt(stats.stamina, 0)

func test_enemy_forms():
	var enemy = db.get_enemy("rakshasa_scout")
	assert_true(enemy.day_form.has("mesh"))
	assert_true(enemy.day_form.has("ai"))
	assert_true(enemy.night_form.has("mesh"))
	assert_true(enemy.night_form.has("ai"))
	assert_true(enemy.night_form.has("stats_mult"))

func test_weapon_data_loaded():
	var weapon = db.get_weapon("kodanda_bow")
	assert_not_null(weapon)
	assert_true(weapon.has("id"))
	assert_eq(weapon.id, "kodanda_bow")
	assert_true(weapon.has("name"))
	assert_true(weapon.has("type"))
	assert_true(weapon.has("damage"))
	assert_true(weapon.has("attack_speed"))

func test_weapon_damage_structure():
	var weapon = db.get_weapon("kodanda_bow")
	var dmg = weapon.damage
	assert_true(typeof(dmg) == TYPE_DICTIONARY)
	assert_true(dmg.has("physical") or dmg.has("divine"))

func test_skill_data_loaded():
	var skill = db.get_skill("perfect_parry")
	assert_not_null(skill)
	assert_true(skill.has("id"))
	assert_eq(skill.id, "perfect_parry")
	assert_true(skill.has("branch"))
	assert_true(skill.has("tier"))
	assert_true(skill.has("prerequisites"))
	assert_true(skill.has("effects"))

func test_skill_branch_validation():
	var skill = db.get_skill("perfect_parry")
	assert_true(skill.branch in ["dharma", "kshatra", "yoga"])
	assert_gt(skill.tier, 0)

func test_dialogue_loaded():
	var dialogue = db.get_dialogue("dialogue_act1_start")
	assert_not_null(dialogue)
	assert_true(dialogue.has("id"))
	assert_true(dialogue.has("speaker"))
	assert_true(dialogue.has("lines"))
	assert_gt(dialogue.lines.size(), 0)

func test_lore_loaded():
	var lore = db.get_lore("lore_rakshasa_origin")
	assert_not_null(lore)
	assert_true(lore.has("id"))
	assert_true(lore.has("title"))
	assert_true(lore.has("category"))
	assert_true(lore.has("entries"))
	assert_gt(lore.entries.size(), 0)

func test_get_enemies_by_archetype():
	var grunts = db.get_enemies_by_archetype("grunt")
	assert_gt(grunts.size(), 0)
	for e in grunts:
		assert_eq(e.archetype, "grunt")
	
	var elites = db.get_enemies_by_archetype("elite")
	assert_gt(elites.size(), 0)
	for e in elites:
		assert_eq(e.archetype, "elite")

func test_get_skills_by_branch():
	var dharma = db.get_skills_by_branch("dharma")
	assert_gt(dharma.size(), 0)
	for s in dharma:
		assert_eq(s.branch, "dharma")

func test_localized_text():
	var text_en = db.get_localized_text("enemies", "rakshasa_scout", "en")
	var text_hi = db.get_localized_text("enemies", "rakshasa_scout", "hi")
	
	assert_not_null(text_en)
	assert_not_null(text_hi)
	assert_ne(text_en, "rakshasa_scout")
	assert_ne(text_hi, "rakshasa_scout")

func test_missing_data_returns_empty():
	var enemy = db.get_enemy("nonexistent_enemy")
	assert_true(enemy.is_empty())
	
	var weapon = db.get_weapon("nonexistent_weapon")
	assert_true(weapon.is_empty())
	
	var skill = db.get_skill("nonexistent_skill")
	assert_true(skill.is_empty())

func test_data_validation_errors():
	# This would need a mock invalid file to test properly
	# For now, verify the validation functions exist
	assert_true(db.has_method("_validate_enemy_data"))
	assert_true(db.has_method("_validate_weapon_data"))
	assert_true(db.has_method("_validate_skill_data"))