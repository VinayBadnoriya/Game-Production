#!/usr/bin/env godot
# Syntax verification script for CI
# Run with: godot --headless --script scripts/verify_syntax.gd

func verify_scripts():
	var script_files = [
		"scripts/core/globals.gd",
		"scripts/core/game_manager.gd",
		"scripts/core/secure_save.gd",
		"scripts/core/save_system.gd",
		"scripts/core/mythology_database.gd",
		"scripts/actors/player/player_movement.gd",
		"scripts/actors/player/player_controller.gd",
		"scripts/actors/player/player_camera.gd",
		"scripts/combat/combat_component.gd",
		"scripts/combat/damage_calculator.gd",
		"scripts/combat/hitbox_hurtbox.gd",
		"scripts/combat/combo_manager.gd",
		"scripts/actors/enemies/enemy_ai.gd",
		"scripts/actors/enemies/rakshasa_transform.gd",
		"scripts/actors/enemies/archetypes/grunt_ai.gd",
		"scripts/actors/enemies/archetypes/elite_ai.gd",
		"scripts/actors/enemies/archetypes/miniboss_ai.gd",
		"scripts/actors/enemies/archetypes/boss_ai.gd",
		"scripts/actors/bosses/surasa_boss.gd",
		"scripts/horror/horror_director.gd",
		"scripts/horror/sanity_system.gd",
		"scripts/horror/horror_events.gd",
		"scripts/horror/post_process_horror.gd",
		"scripts/world/biome_manager.gd",
		"scripts/world/fast_travel.gd",
		"scripts/world/world_events.gd",
		"scripts/progression/skill_tree.gd",
		"scripts/progression/equipment_system.gd",
		"scripts/progression/divine_blessings.gd",
		"scripts/progression/companion_commands.gd",
		"scripts/ui/settings_manager.gd",
		"scripts/audio/audio_manager.gd",
		"scripts/localization/localization_manager.gd",
		"scripts/episodes/act1_ocean.gd",
	]

func verify_scripts():
	var script_files = [
		"scripts/core/globals.gd",
		"scripts/core/game_manager.gd",
		"scripts/core/secure_save.gd",
		"scripts/core/save_system.gd",
		"scripts/core/mythology_database.gd",
		"scripts/actors/player/player_movement.gd",
		"scripts/actors/player/player_controller.gd",
		"scripts/actors/player/player_camera.gd",
		"scripts/combat/combat_component.gd",
		"scripts/combat/damage_calculator.gd",
		"scripts/combat/hitbox_hurtbox.gd",
		"scripts/combat/combo_manager.gd",
		"scripts/actors/enemies/enemy_ai.gd",
		"scripts/actors/enemies/rakshasa_transform.gd",
		"scripts/actors/enemies/archetypes/grunt_ai.gd",
		"scripts/actors/enemies/archetypes/elite_ai.gd",
		"scripts/actors/enemies/archetypes/miniboss_ai.gd",
		"scripts/actors/enemies/archetypes/miniboss_ai.gd",
		"scripts/actors/bosses/surasa_boss.gd",
		"scripts/horror/horror_director.gd",
		"scripts/horror/sanity_system.gd",
		"scripts/horror/horror_events.gd",
		"scripts/horror/post_process_horror.gd",
		"scripts/world/biome_manager.gd",
		"scripts/world/fast_travel.gd",
		"scripts/world/world_events.gd",
		"scripts/progression/skill_tree.gd",
		"scripts/progression/equipment_system.gd",
		"scripts/progression/divine_blessings.gd",
		"scripts/progression/companion_commands.gd",
		"scripts/ui/settings_manager.gd",
		"scripts/audio/audio_manager.gd",
		"scripts/localization/localization_manager.gd",
		"scripts/episodes/act1_ocean.gd",
	]

	var errors = 0
	var warnings = 0

	for path in script_files:
		var script = ResourceLoader.load(path)
		if not script:
			printerr("ERROR: Failed to load script: %s" % path)
			errors += 1
		else:
			# Check for class_name
			var source = FileAccess.get_file_as_string(path)
			if not source.contains("class_name"):
				print("WARNING: %s missing class_name" % path)
				warnings += 1
			
			# Check for security issues
			if source.contains("eval(") or source.contains("loadstring("):
				printerr("SECURITY: eval/loadstring in %s" % path)
				errors += 1

print("\n=== Syntax Verification Complete ===")
print("Files checked: %d" % script_files.size())
print("Errors: %d" % errors)
print("Warnings: %d" % warnings)

if errors > 0:
	quit(1)
else:
	quit(0)

func _ready():
	verify_scripts()