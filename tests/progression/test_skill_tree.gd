extends GutTest

var skill_tree

func before_each():
	skill_tree = SkillTree.get_instance()
	skill_tree._unlocked_skills.clear()
	skill_tree._available_points = 5
	skill_tree._branch_points = {"dharma": 0, "kshatra": 0, "yoga": 0}

func test_initial_state():
	assert_eq(skill_tree.get_available_points(), 5)
	assert_eq(skill_tree.get_unlocked_skills().size(), 0)

func test_can_unlock_without_prerequisites():
	# perfect_parry has no prerequisites
	assert_true(skill_tree.can_unlock("perfect_parry"))

func test_cannot_unlock_without_points():
	skill_tree._available_points = 0
	assert_false(skill_tree.can_unlock("perfect_parry"))

func test_cannot_unlock_without_prerequisites():
	# parry_master requires perfect_parry
	assert_false(skill_tree.can_unlock("parry_master"))
	
	skill_tree.unlock("perfect_parry")
	assert_true(skill_tree.can_unlock("parry_master"))

func test_unlock_spends_points():
	var initial = skill_tree.get_available_points()
	skill_tree.unlock("perfect_parry")
	assert_eq(skill_tree.get_available_points(), initial - 1)

func test_unlock_adds_to_unlocked():
	skill_tree.unlock("perfect_parry")
	assert_true(skill_tree.is_unlocked("perfect_parry"))
	assert_true("perfect_parry" in skill_tree.get_unlocked_skills())

func test_branch_progress():
	skill_tree.unlock("perfect_parry") # dharma
	var progress = skill_tree.get_branch_progress("dharma")
	assert_gt(progress, 0.0)

func test_total_progress():
	skill_tree.unlock("perfect_parry")
	var progress = skill_tree.get_total_progress()
	assert_gt(progress, 0.0)

func test_respec_refunds_points():
	skill_tree._available_points = 0
	skill_tree.unlock("perfect_parry")
	skill_tree.unlock("iron_will")
	
	var refunded = skill_tree.respec()
	assert_gt(refunded, 0)
	assert_eq(skill_tree.get_available_points(), refunded)
	assert_eq(skill_tree.get_unlocked_skills().size(), 0)

func test_skills_by_branch():
	var dharma = skill_tree.get_skills_by_branch("dharma")
	assert_gt(dharma.size(), 0)
	
	for skill in dharma:
		assert_true(skill.has("id"))
		assert_true(skill.has("unlocked"))
		assert_true(skill.has("can_unlock"))