class_name SkillTree
extends Node

signal skill_unlocked(skill_id: String)
signal skill_points_changed(points: int)
signal branch_progress_changed(branch: String, progress: float)

static var _instance: SkillTree

var _skill_data: Dictionary = {}
var _unlocked_skills: Array[String] = []
var _available_points: int = 0
var _branch_points: Dictionary = {"dharma": 0, "kshatra": 0, "yoga": 0}
var _mythology_db: MythologyDatabase

func _enter_tree():
	_instance = self

func _ready():
	_mythology_db = MythologyDatabase.get_instance()
	_load_skill_tree()

func _load_skill_tree():
	# Load all skills from MythologyDatabase and organize by branch
	var all_skills = _mythology_db.get_all_skills()
	
	for skill in all_skills:
		var branch = skill.get("branch", "dharma")
		if not _skill_data.has(branch):
			_skill_data[branch] = {}
		_skill_data[branch][skill.id] = skill

static func get_instance() -> SkillTree:
	return _instance

func set_available_points(points: int):
	_available_points = max(points, 0)
	skill_points_changed.emit(_available_points)

func get_available_points() -> int:
	return _available_points

func add_points(amount: int):
	_available_points += amount
	skill_points_changed.emit(_available_points)

func can_unlock(skill_id: String) -> bool:
	if skill_id in _unlocked_skills:
		return false
	
	var skill = _mythology_db.get_skill(skill_id)
	if not skill:
		return false
	
	# Check prerequisites
	var prereqs = skill.get("prerequisites", [])
	for prereq in prereqs:
		if prereq not in _unlocked_skills:
			return false
	
	# Check points
	var cost = skill.get("cost", 1)
	if _available_points < cost:
		return false
	
	return true

func unlock(skill_id: String, spend_points: bool = true) -> bool:
	if not can_unlock(skill_id):
		return false
	
	var skill = _mythology_db.get_skill(skill_id)
	var cost = skill.get("cost", 1)
	
	if spend_points:
		_available_points -= cost
		skill_points_changed.emit(_available_points)
	
	_unlocked_skills.append(skill_id)
	
	# Track branch progress
	var branch = skill.get("branch", "dharma")
	_branch_points[branch] = _branch_points.get(branch, 0) + cost
	branch_progress_changed.emit(branch, get_branch_progress(branch))
	
	skill_unlocked.emit(skill_id)
	
	# Apply skill effects
	_apply_skill_effects(skill)
	
	return true

func _apply_skill_effects(skill: Dictionary):
	var effects = skill.get("effects", [])
	var player = get_tree().get_first_node_in_group("player")
	
	if not player:
		return
	
	for effect in effects:
		_apply_effect(player, effect)

func _apply_effect(target: Node, effect: Dictionary):
	var type = effect.get("type", "")
	match type:
		"parry_window_mult":
			# Would modify CombatComponent
			pass
		"perfect_parry_stamina_restore":
			pass
		"perfect_parry_time_slow":
			pass
		"combo_final_damage_mult":
			pass
		"combo_final_debuff_chance":
			pass
		"meditation_sanity_regen":
			pass
		"meditation_stamina_regen":
			pass
		"meditation_horror_resistance":
			pass
		_:
			pass

func is_unlocked(skill_id: String) -> bool:
	return skill_id in _unlocked_skills

func get_unlocked_skills() -> Array[String]:
	return _unlocked_skills.duplicate()

func get_skills_by_branch(branch: String) -> Array[Dictionary]:
	var skills = []
	var branch_data = _skill_data.get(branch, {})
	for skill in branch_data.values():
		skills.append({
			"id": skill.id,
			"name": skill.name,
			"description": skill.description,
			"tier": skill.tier,
			"prerequisites": skill.prerequisites,
			"cost": skill.cost,
			"effects": skill.effects,
			"unlocked": skill.id in _unlocked_skills,
			"can_unlock": can_unlock(skill.id)
		})
	return skills

func get_all_skills() -> Array[Dictionary]:
	var all = []
	for branch in _skill_data:
		all.append_array(get_skills_by_branch(branch))
	return all

func get_branch_progress(branch: String) -> float:
	var branch_data = _skill_data.get(branch, {})
	if branch_data.is_empty():
		return 0.0
	
	var unlocked_in_branch = 0
	for skill_id in branch_data:
		if skill_id in _unlocked_skills:
			unlocked_in_branch += 1
	
	return unlocked_in_branch / branch_data.size()

func get_total_progress() -> float:
	var total = 0
	var unlocked = 0
	for branch in _skill_data:
		total += _skill_data[branch].size()
		for skill_id in _skill_data[branch]:
			if skill_id in _unlocked_skills:
				unlocked += 1
	return unlocked / total if total > 0 else 0.0

func respec() -> int:
	var refunded = 0
	for skill_id in _unlocked_skills:
		var skill = _mythology_db.get_skill(skill_id)
		if skill:
			refunded += skill.get("cost", 1)
	
	_unlocked_skills.clear()
	_available_points += refunded
	_branch_points = {"dharma": 0, "kshatra": 0, "yoga": 0}
	
	skill_points_changed.emit(_available_points)
	for branch in _branch_points:
		branch_progress_changed.emit(branch, 0.0)
	
	return refunded

func get_save_data() -> Dictionary:
	return {
		"unlocked_skills": _unlocked_skills,
		"available_points": _available_points,
		"branch_points": _branch_points
	}

func load_save_data(data: Dictionary):
	_unlocked_skills = data.get("unlocked_skills", [])
	_available_points = data.get("available_points", 0)
	_branch_points = data.get("branch_points", {"dharma": 0, "kshatra": 0, "yoga": 0})
	
	# Re-apply effects for all unlocked skills
	for skill_id in _unlocked_skills:
		var skill = _mythology_db.get_skill(skill_id)
		if skill:
			_apply_skill_effects(skill)