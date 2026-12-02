# Developer Guide

Technical documentation for Mythological Horror: Lanka War architecture and systems.

## Architecture Overview

### Core Pattern: Data-Driven + Composition

```
GameManager (singleton)
├── SaveSystem (encrypted saves)
├── MythologyDatabase (JSON content)
├── HorrorDirector (global horror state)
├── AudioManager (layered audio)
├── SettingsManager (persisted settings)
├── LocalizationManager (multi-locale)
├── SkillTree (progression)
├── EquipmentSystem (gear/crafting)
├── DivineBlessings (active buffs)
├── CompanionCommands (ally abilities)
├── BiomeManager (world streaming)
├── FastTravel (shrine network)
└── WorldEvents (dynamic encounters)
```

### Actor Composition

```
Player (CharacterBody3D)
├── PlayerController (input, stats, equipment)
├── PlayerMovement (locomotion state machine)
├── PlayerCamera (3rd person, horror effects)
├── CombatComponent (attacks, parry, block, astras)
├── HitboxHurtbox (collision detection)
└── Inventory (items, crafting)

Enemy (CharacterBody3D)
├── EnemyAI (behavior tree: idle→patrol→chase→attack)
├── ArchetypeAI (Grunt/Elite/Miniboss/Boss specific)
├── RakshasaTransform (day/night morph)
├── CombatComponent (shared with player)
├── HitboxHurtbox
└── NavigationAgent3D
```

## System Details

### Combat System

**Damage Calculation** (`scripts/combat/damage_calculator.gd`):
```
final_damage = base_damage
if PHYSICAL: final_damage *= armor_reduction(armor)
final_damage *= (1 - resistance[damage_type])
if critical: final_damage *= 2.0
return max(final_damage, 1.0)
```

**Posture System**: Separate from health. When posture ≤ 0 → stagger state (execution window).

**Combo System** (`scripts/combat/combo_manager.gd`):
- Frame data loaded from weapon JSON
- Cancel windows allow chaining
- Damage multiplier per hit in combo

### Horror System

**HorrorDirector** (`scripts/horror/horror_director.gd`):
- Global singleton managing horror intensity (0.0-1.0)
- Day/night cycle (24 min = 12 min per period)
- Event queue with cooldowns and concurrency limits
- Integrates with SanitySystem, AudioManager, PostProcessHorror

**SanitySystem** (`scripts/horror/sanity_system.gd`):
- 0-100 scale, drains from horror, combat, environment
- Thresholds at 75, 50, 25, 0 trigger hallucinations
- Regenerates at shrines, meditation, blessings

**PostProcessHorror** (`scripts/horror/post_process_horror.gd`):
- Vignette, chromatic aberration, film grain, hallucination shaders
- Intensity driven by horror_director + sanity_pct

### World System

**BiomeManager** (`scripts/world/biome_manager.gd`):
- Additive scene loading for 5 biomes
- Streaming based on player distance
- Applies biome-specific lighting, fog, music, horror modifier

**FastTravel** (`scripts/world/fast_travel.gd`):
- Shrine-based network, unlocked via exploration
- Fade out → teleport → biome load → fade in

**WorldEvents** (`scripts/world/world_events.gd`):
- Dynamic spawns: patrols, rescues, corrupted zones, lore echoes
- Biome-specific event tables
- Rewards: XP, items, blessing fragments

### Progression Systems

**SkillTree** (`scripts/progression/skill_tree.gd`):
- 3 branches: Dharma (defense), Kshatra (offense), Yoga (spirit)
- 25 nodes, prerequisite chains, respec refunds points
- Effects applied at unlock, persist across saves

**EquipmentSystem** (`scripts/progression/equipment_system.gd`):
- Slots: Bow, Armor, Accessory
- Crafting from materials + gold + skill/blessing requirements
- Set bonuses (2/3 piece), upgrade levels (1-5)

**DivineBlessings** (`scripts/progression/divine_blessings.gd`):
- 4 blessings: Agni (fire), Vayu (movement), Varuna (water/heal), Surya (divine/anti-horror)
- One active at a time, 30s swap cooldown
- Unlocked via story milestones

**CompanionCommands** (`scripts/progression/companion_commands.gd`):
- Lakshmana: Aggressive/Defensive stances
- Hanuman: Scout, Smash, Summon
- Vanara Squad: Flank, Distract
- Unlocked via story, cooldowns per command

## Data Pipeline

### Content Loading Flow

```
MythologyDatabase._load_all_data()
├── enemies_index.json → load each enemy JSON → _validate_enemy_data()
├── weapons_index.json → load each weapon JSON → _validate_weapon_data()
├── skills_index.json → load each skill JSON → _validate_skill_data()
├── dialogue_index.json → load each dialogue JSON
└── lore_index.json → load each lore JSON
```

### Validation Rules

All content validated on load:
- Required fields present
- IDs match filename
- Enum values valid
- References exist (lore_id, prerequisite skills, etc.)

### Localization

All user text supports locale keys:
```json
"name": {"en": "English", "hi": "हिंदी", "sa": "संस्कृतम्", "ta": "தமிழ்", "bn": "বাংলা"}
```

## Security Architecture

### Save Encryption

`SecureSave` class (`scripts/core/secure_save.gd`):
- AES-256-GCM with 12-byte nonce
- PBKDF2-HMAC-SHA256 (100k iterations) for key derivation
- Salt (16 bytes) + Nonce + Ciphertext + Tag (16 bytes) stored together
- Device-specific passphrase from `OS.get_unique_id()`

### Input Validation

- All JSON parsed via `JSON.parse()` (no eval)
- Schema validation on every load
- Size limits on saves (max 1MB)
- Path traversal prevention on file ops

### Export Security

- Web: CSP headers, no eval in exported JS, HTTPS only
- Desktop: Code signing (macOS notarization, Windows Authenticode)
- Mobile: Play Integrity / App Attest verification

## Performance Optimization

### Rendering

- Forward+ renderer with clustered shading
- Shadow atlas 4096, cascaded shadows
- LOD system: 3 levels per mesh (high/med/low)
- Basis Universal texture compression
- Mesh instancing for repeated props

### Memory

- Object pooling: projectiles (32), SFX players (32), enemies (dynamic)
- Scene streaming: unload biomes >150m away
- Texture streaming: mipmaps + virtual texturing (future)

### CPU

- Fixed timestep physics (60 Hz)
- Navigation mesh baked offline
- Behavior trees with early exits
- Horror events throttled (max 3 concurrent, 30s global cooldown)

## Testing Strategy

### Unit Tests (GUT)

- Each system component has dedicated test file
- Pure functions tested in isolation
- Mock singletons via `get_instance()` override

### Integration Tests

- Full act playthrough (headless)
- Save/load round-trip
- Multi-platform export verification

### Security Tests

- Save tampering detection
- Invalid data rejection
- No eval/loadstring in codebase

## Adding New Systems

1. Create Autoload singleton in `scripts/core/`
2. Register in `project.godot` `[autoload]` section
3. Add to `Globals` for cross-system references
4. Write unit tests in `tests/`
5. Document in this guide

## Debugging Tools

- `PerformanceMonitor` (FPS, memory, draw calls)
- `HorrorDirector` debug overlay (intensity, events, sanity)
- `BiomeManager` debug (loaded biomes, streaming bounds)
- GUT test runner (F6 in editor)

## Build Pipeline

### CI (GitHub Actions)

1. Lint GDScript
2. Run all unit tests
3. Security scan (no eval, no secrets)
4. Validate asset licenses

### Export (on tag push)

1. Run tests
2. Export all 6 platforms
3. Upload artifacts
4. Create GitHub Release

## Troubleshooting

### Common Issues

**Save won't load**: Check version migration in `GameManager._migrate_save()`

**Horror not triggering**: Verify `HorrorDirector` time of day, event cooldowns

**Enemy not spawning**: Check `WorldEvents` biome event table, max active events

**Skill not applying**: Check `SkillTree._apply_skill_effects()` for effect type handling

**Export fails**: Verify export templates installed, check platform-specific settings

### Debug Commands

```gdscript
# In remote inspector or script
HorrorDirector.get_instance().set_time_of_day(2) # Force night
SanitySystem.new().drain(50) # Test hallucinations
GameManager.get_instance().complete_act(1) # Skip act
```