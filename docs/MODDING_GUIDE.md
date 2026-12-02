# Modding Guide

Mythological Horror: Lanka War is designed to be fully moddable through its data-driven architecture. All game content — enemies, weapons, skills, dialogue, lore, episodes — is defined in JSON files that can be modified or extended without touching code.

## Quick Start

### Creating a Mod

1. Create a folder in `mods/your_mod_name/`
2. Mirror the `data/` structure:
```
mods/your_mod_name/
├── data/
│   ├── enemies/
│   │   ├── enemies_index.json
│   │   └── my_new_enemy.json
│   ├── weapons/
│   ├── skills/
│   ├── dialogue/
│   └── lore/
├── scenes/ (optional - custom scenes)
└── mod.json (metadata)
```

3. Create `mod.json`:
```json
{
  "id": "my_mod",
  "name": "My Awesome Mod",
  "version": "1.0.0",
  "author": "Your Name",
  "description": "Adds new enemies and weapons",
  "load_after": ["base_game"],
  "conflicts_with": []
}
```

4. Enable in Settings → Mods (future) or place in `user://mods/`

## Content Types

### Enemies (`data/enemies/`)

**Required fields:**
```json
{
  "id": "unique_id",
  "name": {"en": "Name", "hi": "नाम"},
  "lore_id": "lore_entry_id",
  "archetype": "grunt|elite|miniboss|boss",
  "base_stats": {"health": 100, "posture": 80, "stamina": 100},
  "day_form": {
    "mesh": "res://assets/enemies/model.glb",
    "ai": "soldier_patrol|heavy_soldier|commander_tactical|boss_phase1",
    "material_override": "res://materials/day.tres"
  },
  "night_form": {
    "mesh": "res://assets/enemies/model_night.glb",
    "ai": "stalker_ambush|berserker|nightmare_lord|boss_phase2",
    "stats_mult": 1.5,
    "material_override": "res://materials/night.tres"
  },
  "abilities": ["ability_id_1", "ability_id_2"],
  "drops": [{"item": "item_id", "chance": 0.3, "min": 1, "max": 2}],
  "horror_triggers": ["player_isolated", "player_low_sanity", "night_time"],
  "resistances": {"physical": 0.0, "fire": -0.2, "divine": 0.3, "poison": 0.1, "psychic": 0.0},
  "weakpoints": ["head", "heart"],
  "stagger_threshold": 80,
  "xp_reward": 50
}
```

**Boss-specific fields:**
```json
{
  "phases": [
    {"threshold": 1.0, "name": "Phase 1", "ai": "boss_phase1", "abilities": ["a", "b"], "horror_event": "event_id"},
    {"threshold": 0.6, "name": "Phase 2", "ai": "boss_phase2", "abilities": ["c", "d"], "stat_mult": 1.15},
    {"threshold": 0.3, "name": "Phase 3", "ai": "boss_phase3", "abilities": ["e", "f"], "stat_mult": 1.3}
  ],
  "boss_intro_dialogue": "dialogue_id",
  "boss_defeat_dialogue": "dialogue_id"
}
```

### Weapons/Armor/Accessories (`data/weapons/`)

**Bow:**
```json
{
  "id": "bow_id",
  "name": {"en": "Bow Name"},
  "type": "bow",
  "description": {"en": "Description"},
  "damage": {"physical": 40, "divine": 15},
  "attack_speed": 1.1,
  "range": 50.0,
  "critical_chance": 0.1,
  "critical_multiplier": 2.0,
  "special": "ability_id",
  "special_description": {"en": "Special effect description"},
  "upgrade_path": ["upgraded_version"],
  "required_level": 1,
  "rarity": "common|uncommon|rare|epic|legendary",
  "icon": "res://assets/ui/icons/bow.png"
}
```

**Armor:**
```json
{
  "id": "armor_id",
  "name": {"en": "Armor Name"},
  "type": "armor",
  "description": {"en": "Description"},
  "defense": {"physical": 20, "fire": 10, "divine": 5, "poison": 5, "psychic": 0},
  "weight": 15.0,
  "durability": 100,
  "set_bonus": "set_name_or_null",
  "upgrade_path": ["upgraded_version"],
  "required_level": 1,
  "rarity": "common",
  "icon": "res://assets/ui/icons/armor.png"
}
```

**Accessory:**
```json
{
  "id": "accessory_id",
  "name": {"en": "Accessory Name"},
  "type": "accessory",
  "description": {"en": "Description"},
  "stats": {"sanity_regen": 2.0, "sanity_drain_reduction": 0.3, "horror_resistance": 0.15},
  "weight": 0.5,
  "durability": 100,
  "set_bonus": "set_name_or_null",
  "upgrade_path": ["upgraded_version"],
  "required_level": 1,
  "rarity": "rare",
  "icon": "res://assets/ui/icons/accessory.png"
}
```

### Skills (`data/skills/`)

```json
{
  "id": "skill_id",
  "name": {"en": "Skill Name"},
  "branch": "dharma|kshatra|yoga",
  "tier": 1,
  "description": {"en": "What this skill does"},
  "prerequisites": ["prereq_skill_id"],
  "cost": 1,
  "effects": [
    {"type": "parry_window_mult", "value": 1.5},
    {"type": "perfect_parry_stamina_restore", "value": 10},
    {"type": "perfect_parry_time_slow", "duration": 0.3, "scale": 0.3}
  ],
  "icon": "res://assets/ui/icons/skill.png"
}
```

**Effect Types:**
- `parry_window_mult` — Multiply parry window
- `perfect_parry_stamina_restore` — Stamina on perfect parry
- `perfect_parry_time_slow` — Time slow on perfect parry
- `combo_final_damage_mult` — Final combo hit damage multiplier
- `combo_final_debuff_chance` — Chance to apply random debuff
- `meditation_sanity_regen` — Sanity/sec while meditating
- `meditation_stamina_regen` — Stamina/sec while meditating
- `meditation_horror_resistance` — Horror resistance while meditating
- `move_speed_mult` — Movement speed multiplier
- `dodge_distance_mult` — Dodge distance multiplier
- `divine_damage_mult` — Divine damage multiplier
- `horror_intensity_reduction` — Global horror intensity reduction
- `sanity_drain_reduction` — Sanity drain reduction
- `reveal_hidden` — See hidden enemies
- `undead_damage_mult` — Damage vs undead/rakshasa

### Dialogue (`data/dialogue/`)

```json
{
  "id": "dialogue_id",
  "speaker": "character_id",
  "portrait": "res://assets/portraits/character.png",
  "lines": [
    {
      "text": {"en": "English text", "hi": "हिंदी", "sa": "संस्कृतम्", "ta": "தமிழ்", "bn": "বাংলা"},
      "voice": "res://assets/voices/line.ogg",
      "duration": 4.0
    }
  ],
  "choices": [
    {
      "text": {"en": "Choice text"},
      "action": "action_id"
    }
  ]
}
```

### Lore (`data/lore/`)

```json
{
  "id": "lore_id",
  "title": {"en": "Title", "hi": "शीर्षक"},
  "category": "bestiary|artifact|history|ritual",
  "entries": [
    {
      "text": {"en": "Lore text..."},
      "unlock_condition": "kill_enemy_id|obtain_item_id|reach_location_id|complete_act_N"
    }
  ]
}
```

## Episodes (`scenes/episodes/`)

Episodes are Godot scenes with attached scripts. To add a custom episode:

1. Create scene inheriting from `EpisodeBase` (or copy existing act scene)
2. Attach script extending `EpisodeScript`
3. Implement required signals: `act_completed`, `bridge_building_progress`, etc.
4. Register in `GameManager` episode list

## AI Behaviors

Available AI types (referenced in enemy `day_form.ai` / `night_form.ai`):

- `soldier_patrol` — Basic patrol, chase, attack
- `heavy_soldier` — Slower, more health, parryable attacks
- `commander_tactical` — Uses abilities, commands nearby grunts
- `stalker_ambush` — Night form: stalks, ambushes isolated player
- `berserker` — Night form: aggressive, high damage
- `nightmare_lord` — Elite night: teleports, summons, AoE
- `desperate_assault` — Low health: all-out attack
- `surasa_phase1|2|3` — Boss-specific
- `prahasta_tactical` — Boss-specific
- `kumbhakarna_sleep_wake` — Boss-specific
- `indrajit_illusion` — Boss-specific
- `ravana_10_head` — Boss-specific

## Abilities (`data/abilities/` - future)

Abilities referenced in enemy `abilities` and skill `effects`:

```json
{
  "id": "claw_combo",
  "name": {"en": "Claw Combo"},
  "type": "melee",
  "damage": 15,
  "damage_type": "physical",
  "combo_hits": 3,
  "frame_data": {"startup": 8, "active": 4, "recovery": 12, "cancel_window": 0.3}
}
```

## Asset Integration

### Custom Models

1. Export from Blender as GLTF 2.0 (.glb)
2. Place in `assets/enemies/`, `assets/bosses/`, `assets/props/`
3. Reference in JSON: `"mesh": "res://assets/enemies/my_model.glb"`

### Custom Materials

1. Create `ShaderMaterial` (.tres) in Godot
2. Place in `materials/`
3. Reference: `"material_override": "res://materials/my_material.tres"`

### Custom Shaders

1. Write `.gdshader` file in `shaders/`
2. Use in `ShaderMaterial` or assign to material override

### Audio

1. Convert to OGG Vorbis (music) or Opus (SFX)
2. Place in `assets/audio/`
3. Reference in dialogue JSON or audio manager config

## Testing Mods

1. Place mod in `user://mods/your_mod/`
2. Launch game
3. Check `Output` log for `[ModLoader]` messages
4. Use debug commands:
```gdscript
MythologyDatabase.get_instance().get_enemy("my_new_enemy")
SkillTree.get_instance().can_unlock("my_new_skill")
```

## Distribution

### Mod Packaging

Create ZIP with structure:
```
my_mod.zip
├── mod.json
├── data/
├── scenes/ (optional)
├── assets/ (optional)
└── README.md
```

### Steam Workshop / Mod.io (Future)

- Export as `.godotmod` (renamed ZIP)
- Include preview images
- Specify dependencies, conflicts, load order

## Best Practices

1. **Prefix IDs**: Use `mymod_enemy_name` to avoid conflicts
2. **Test in isolation**: Disable other mods when testing
3. **Follow schemas**: Validate JSON before release
4. **Document dependencies**: List required base game version
5. **Version your mod**: Semantic versioning (1.0.0)
6. **Credit sources**: Include asset credits in mod README

## API Reference (GDScript)

### MythologyDatabase
```gdscript
MythologyDatabase.get_enemy(id) -> Dictionary
MythologyDatabase.get_weapon(id) -> Dictionary
MythologyDatabase.get_skill(id) -> Dictionary
MythologyDatabase.get_dialogue(id) -> Dictionary
MythologyDatabase.get_lore(id) -> Dictionary
```

### GameManager
```gdscript
GameManager.get_instance().complete_act(act_index)
GameManager.get_instance().is_act_unlocked(act_index)
```

### HorrorDirector
```gdscript
HorrorDirector.get_instance().trigger_event("event_id")
HorrorDirector.get_instance().get_horror_intensity()
```

### SkillTree
```gdscript
SkillTree.get_instance().unlock("skill_id")
SkillTree.get_instance().is_unlocked("skill_id")
```

## Support

- Modding Discord: (link)
- GitHub Discussions: (link)
- Example mods: (repository)