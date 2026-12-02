# Mythological Horror Game Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a complete, playable MVP of the Lanka War episode — open-world action horror game in Godot 4 with combat, exploration, horror, and progression systems, exporting to Web/Desktop/Mobile.

**Architecture:** Data-driven design (JSON/CSV content), composition-based actors, signal-driven communication, Autoload singletons for global systems. TDD with GUT framework. All assets free/open-source (CC0, MIT, Godot Asset Library).

**Tech Stack:** Godot 4.2+, GDScript (typed), GUT for testing, GitHub Actions CI/CD, WebAssembly/WebGL2 for web export.

**Spec:** docs/superpowers/specs/2026-12-02-mythological-horror-game-design.md

## Global Constraints

- **Engine:** Godot 4.2+ (MIT license)
- **Language:** GDScript with static typing (`var x: Type`)
- **Dependencies:** Zero external runtime dependencies; only Godot core + GUT (test only)
- **Assets:** CC0, MIT, or Godot Asset Library only. No proprietary formats.
- **Platforms:** Web (priority), Windows, macOS, Linux, Android, iOS
- **Performance:** 60 FPS desktop, 30 FPS mobile web on 5-year-old integrated graphics
- **Security:** No `eval()`, no dynamic code execution, AES-256-GCM save encryption, signed exports
- **Accessibility:** Horror intensity slider, high contrast, remappable controls, arachnophobia mode
- **Localization:** English, Hindi, Sanskrit, Tamil, Bengali via Noto Sans fonts

## Review Focus

1. **Save file corruption/tampering** → SecureSave tests: invalid HMAC, wrong key, truncated file, oversized payload
2. **Horror system over/under-spawning** → HorrorDirector tests: event density limits, sanity drain bounds, night/day transition
3. **Combat input buffering edge cases** → PlayerCombat tests: dodge during attack, parry window overlap, stamina exhaustion
4. **Multi-platform path resolution** → SaveSystem tests: `user://` on Web (IndexedDB), Android (scoped storage), iOS (sandbox)
5. **Data-driven content schema drift** → MythologyDatabase tests: missing required fields, type mismatches, circular references

---

### Task 1: Project Foundation & CI/CD

**Files:**
- Create: `project.godot` (engine config)
- Create: `.github/workflows/ci.yml` (CI pipeline)
- Create: `.github/workflows/export.yml` (multi-platform export)
- Create: `addons/gut/` (GUT test framework submodule)
- Create: `scripts/core/globals.gd` (Autoload registry)
- Create: `scripts/core/game_manager.gd` (GameManager singleton)
- Create: `tests/core/test_game_manager.gd`

**Interfaces:**
- Consumes: None (foundation)
- Produces: `GameManager` singleton, `Globals` autoload registry, CI/CD passing

- [ ] **Step 1: Write failing test for GameManager initialization**

```gdscript
# tests/core/test_game_manager.gd
extends GutTest

func test_game_manager_singleton_exists():
    var gm = GameManager.get_instance()
    assert_not_null(gm)
    assert_true(gm.is_instance_valid())
```

- [ ] **Step 2: Run test to verify it fails**
Run: `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gtest=test_game_manager_singleton_exists`
Expected: FAIL (GameManager not found)

- [ ] **Step 3: Implement GameManager singleton in `scripts/core/game_manager.gd`**

```gdscript
class_name GameManager
extends Node

static var _instance: GameManager

static func get_instance() -> GameManager:
    return _instance

func _enter_tree():
    _instance = self
    # Initialize subsystems: AudioManager, SaveSystem, HorrorDirector, MythologyDatabase
```

- [ ] **Step 4: Configure project.godot with autoloads, rendering, input map**
- [ ] **Step 5: Set up GitHub Actions CI (lint, test) and Export workflows**
- [ ] **Step 6: Run tests, verify pass, commit**

```bash
git add project.godot .github/workflows scripts/core tests/core
git commit -m "chore: project foundation, CI/CD, GameManager singleton"
```

---

### Task 2: Secure Save System

**Files:**
- Create: `scripts/core/secure_save.gd`
- Create: `scripts/core/save_system.gd` (Autoload)
- Create: `tests/core/test_secure_save.gd`

**Interfaces:**
- Consumes: `GameManager` (for initialization order)
- Produces: `SaveSystem.save(data: Dictionary, slot: int) -> Error`, `SaveSystem.load(slot: int) -> Dictionary`, `SecureSave.encrypt/decrypt`

- [ ] **Step 1: Write failing tests for encryption/decryption round-trip**

```gdscript
# tests/core/test_secure_save.gd
func test_encrypt_decrypt_roundtrip():
    var data = {"health": 100, "position": Vector3(1,2,3)}
    var encrypted = SecureSave.encrypt(data)
    var decrypted = SecureSave.decrypt(encrypted)
    assert_eq(decrypted, data)

func test_tampered_data_throws():
    var encrypted = SecureSave.encrypt({"test": 1})
    encrypted[0] = encrypted[0] ^ 0xFF  # corrupt first byte
    assert_raises(lambda: SecureSave.decrypt(encrypted))
```

- [ ] **Step 2: Run tests to verify they fail**

- [ ] **Step 3: Implement SecureSave with AES-256-GCM + PBKDF2 key derivation**
- [ ] **Step 4: Implement SaveSystem with slot management, version migration, async save**
- [ ] **Step 5: Run tests, verify pass, commit**

---

### Task 3: Data-Driven Content Pipeline

**Files:**
- Create: `scripts/core/mythology_database.gd` (Autoload)
- Create: `scripts/core/data_loader.gd` (resource loading utility)
- Create: `data/enemies/`, `data/weapons/`, `data/skills/`, `data/dialogue/`, `data/lore/`
- Create: `tests/core/test_mythology_database.gd`

**Interfaces:**
- Consumes: `SaveSystem` (for loaded game data)
- Produces: `MythologyDatabase.get_enemy(id: String) -> Dictionary`, `get_weapon(id)`, `get_skill(id)`, `get_dialogue(id)`, `get_lore(id)`

- [ ] **Step 1: Write failing tests for data loading and validation**

```gdscript
func test_load_enemy_data():
    var db = MythologyDatabase.get_instance()
    var enemy = db.get_enemy("rakshasa_scout")
    assert_not_null(enemy)
    assert_true(enemy.has("base_stats"))
    assert_true(enemy.has("day_form"))
    assert_true(enemy.has("night_form"))
```

- [ ] **Step 2: Create sample JSON data files for 3 enemies, 2 weapons, 5 skills**
- [ ] **Step 3: Implement MythologyDatabase with caching, schema validation, locale support**
- [ ] **Step 4: Run tests, verify pass, commit**

---

### Task 4: Player Controller & Movement

**Files:**
- Create: `scenes/actors/player/player.tscn`
- Create: `scripts/actors/player/player_controller.gd`
- Create: `scripts/actors/player/player_movement.gd` (component)
- Create: `scripts/actors/player/player_camera.gd`
- Create: `tests/actors/test_player_movement.gd`

**Interfaces:**
- Consumes: `MythologyDatabase` (for base stats), InputMap actions
- Produces: `PlayerController` with `move(input_dir: Vector2)`, `jump()`, `dodge()`, `sprint(toggle: bool)`

- [ ] **Step 1: Write failing tests for movement state machine**

```gdscript
func test_dodge_consumes_stamina_and_grants_iframes():
    var player = _create_player()
    player.stamina = 100
    player.dodge(Vector2.RIGHT)
    assert_lt(player.stamina, 100)
    assert_true(player.has_iframes)
```

- [ ] **Step 2: Implement PlayerMovement component (CharacterBody3D, state machine: idle/walk/sprint/dodge/climb/swim/glide)**
- [ ] **Step 3: Implement PlayerCamera (third-person, collision avoidance, horror FOV shifts)**
- [ ] **Step 4: Create Player scene with collision, raycasts, animation tree placeholder**
- [ ] **Step 5: Run tests, verify pass, commit**

---

### Task 5: Combat System Core

**Files:**
- Create: `scripts/combat/combat_component.gd` (attachable to any actor)
- Create: `scripts/combat/damage_calculator.gd`
- Create: `scripts/combat/hitbox_hurtbox.gd`
- Create: `scripts/combat/combo_manager.gd`
- Create: `tests/combat/test_combat_component.gd`
- Create: `tests/combat/test_damage_calculator.gd`

**Interfaces:**
- Consumes: `MythologyDatabase` (weapon/enemy stats), `PlayerController` (input)
- Produces: `CombatComponent.attack(attack_type: String)`, `take_damage(amount: float, type: DamageType, source: Node)`, `parry()`, `block()`

- [ ] **Step 1: Write failing tests for damage calculation with damage types**

```gdscript
func test_divine_damage_bypasses_armor():
    var calc = DamageCalculator.new()
    var dmg = calc.calculate(50, DamageType.DIVINE, {armor: 30, resistances: {}})
    assert_eq(dmg, 50)  # divine ignores armor
```

- [ ] **Step 2: Implement DamageCalculator with Physical/Fire/Divine/Poison/Psychic types, armor, resistances, critical hits**
- [ ] **Step 3: Implement CombatComponent with state machine (idle/attack/combo/dodge/parry/block/staggered)**
- [ ] **Step 4: Implement ComboManager with cancel windows, frame data from JSON**
- [ ] **Step 5: Implement Hitbox/Hurtbox system (Area3D + collision layers)**
- [ ] **Step 6: Run tests, verify pass, commit**

---

### Task 6: Enemy AI & Archetypes

**Files:**
- Create: `scenes/actors/enemies/base_enemy.tscn`
- Create: `scripts/actors/enemies/enemy_ai.gd` (base class)
- Create: `scripts/actors/enemies/archetypes/grunt_ai.gd`
- Create: `scripts/actors/enemies/archetypes/elite_ai.gd`
- Create: `scripts/actors/enemies/archetypes/miniboss_ai.gd`
- Create: `scripts/actors/enemies/archetypes/boss_ai.gd`
- Create: `scripts/actors/enemies/rakshasa_transform.gd` (day/night morph)
- Create: `tests/actors/test_enemy_ai.gd`

**Interfaces:**
- Consumes: `MythologyDatabase` (enemy data), `HorrorDirector` (night state), NavigationServer3D
- Produces: `EnemyAI.update(delta)`, `transform_to_night_form()`, `transform_to_day_form()`, `stalk_player()`

- [ ] **Step 1: Write failing tests for AI state transitions and rakshasa transformation**

```gdscript
func test_rakshasa_transforms_at_night():
    var enemy = _create_rakshasa_scout()
    HorrorDirector.set_time_of_day(TimeOfDay.NIGHT)
    enemy.update(0.1)
    assert_true(enemy.is_night_form)
    assert_eq(enemy.current_ai.archetype, "stalker_ambush")
```

- [ ] **Step 2: Implement base EnemyAI with behavior tree (patrol → chase → attack → retreat)**
- [ ] **Step 3: Implement 4 archetypes with distinct behaviors (swarm, parryable, phased, multi-phase)**
- [ ] **Step 4: Implement RakshasaTransform component (mesh swap, stat multiplier, AI swap)**
- [ ] **Step 5: Create base enemy scene with AnimationTree, NavigationAgent3D, Hitboxes**
- [ ] **Step 6: Run tests, verify pass, commit**

---

### Task 7: Horror System - HorrorDirector & Sanity

**Files:**
- Create: `scripts/horror/horror_director.gd` (Autoload)
- Create: `scripts/horror/sanity_system.gd`
- Create: `scripts/horror/horror_events.gd` (scripted jump scares)
- Create: `scripts/horror/post_process_horror.gd` (shader parameters)
- Create: `tests/horror/test_horror_director.gd`
- Create: `tests/horror/test_sanity_system.gd`

**Interfaces:**
- Consumes: `GameManager` (time of day), `PlayerController` (position, sanity), `AudioManager`
- Produces: `HorrorDirector.get_horror_intensity() -> float`, `trigger_event(event_id: String)`, `SanitySystem.drain(amount)`, `restore(amount)`, `get_sanity() -> float`

- [ ] **Step 1: Write failing tests for sanity bounds and horror event scheduling**

```gdscript
func test_sanity_clamped_0_100():
    var sanity = SanitySystem.new()
    sanity.drain(150)
    assert_eq(sanity.get_sanity(), 0)
    sanity.restore(200)
    assert_eq(sanity.get_sanity(), 100)

func test_horror_intensity_higher_at_night():
    HorrorDirector.set_time_of_day(TimeOfDay.DAY)
    var day = HorrorDirector.get_horror_intensity()
    HorrorDirector.set_time_of_day(TimeOfDay.NIGHT)
    var night = HorrorDirector.get_horror_intensity()
    assert_gt(night, day * 1.2)
```

- [ ] **Step 2: Implement HorrorDirector with event queue, cooldowns, intensity curves, dynamic AI horror coordination**
- [ ] **Step 3: Implement SanitySystem with visual/audio distortion callbacks at thresholds (75, 50, 25, 0)**
- [ ] **Step 4: Implement 8-10 scripted HorrorEvents (trigger volumes, one-time, pattern-based)**
- [ ] **Step 5: Implement PostProcessHorror (vignette, chromatic aberration, noise, hallucination shaders)**
- [ ] **Step 6: Run tests, verify pass, commit**

---

### Task 8: World Systems - Biomes, Navigation, Fast Travel

**Files:**
- Create: `scenes/world/biomes/ocean_biome.tscn`
- Create: `scenes/world/biomes/beach_biome.tscn`
- Create: `scenes/world/biomes/city_biome.tscn`
- Create: `scenes/world/biomes/palace_biome.tscn`
- Create: `scenes/world/biomes/throne_room.tscn`
- Create: `scripts/world/biome_manager.gd`
- Create: `scripts/world/fast_travel.gd`
- Create: `scripts/world/world_events.gd`
- Create: `tests/world/test_biome_manager.gd`

**Interfaces:**
- Consumes: `MythologyDatabase` (world event data), `HorrorDirector` (corrupted zones)
- Produces: `BiomeManager.load_biome(biome_id: String)`, `FastTravel.unlock(shrine_id: String)`, `travel_to(shrine_id: String)`

- [ ] **Step 1: Write failing tests for biome loading and fast travel unlock logic**

```gdscript
func test_fast_travel_only_unlocked_shrines():
    var ft = FastTravel.new()
    ft.unlock("shrine_beach")
    assert_true(ft.can_travel_to("shrine_beach"))
    assert_false(ft.can_travel_to("shrine_city"))
```

- [ ] **Step 2: Create whitebox biome scenes (collision, navigation mesh, spawn points, shrine locations)**
- [ ] **Step 3: Implement BiomeManager with additive scene loading, streaming, LOD**
- [ ] **Step 4: Implement FastTravel with shrine discovery, map UI integration**
- [ ] **Step 5: Implement WorldEvents (patrols, rescues, corrupted zones, lore echoes)**
- [ ] **Step 6: Run tests, verify pass, commit**

---

### Task 9: Progression Systems - Skills, Equipment, Blessings

**Files:**
- Create: `scripts/progression/skill_tree.gd`
- Create: `scripts/progression/equipment_system.gd`
- Create: `scripts/progression/divine_blessings.gd`
- Create: `scripts/progression/companion_commands.gd`
- Create: `scenes/ui/skill_tree_ui.tscn`
- Create: `scenes/ui/inventory_ui.tscn`
- Create: `tests/progression/test_skill_tree.gd`
- Create: `tests/progression/test_equipment.gd`

**Interfaces:**
- Consumes: `MythologyDatabase` (skill/equipment/blessing data), `SaveSystem` (persistence)
- Produces: `SkillTree.unlock(node_id: String) -> bool`, `EquipmentSystem.equip(slot: String, item_id: String)`, `DivineBlessings.set_active(blessing_id: String)`

- [ ] **Step 1: Write failing tests for skill tree dependencies and equipment stat application**

```gdscript
func test_skill_requires_prerequisites():
    var tree = SkillTree.new()
    assert_false(tree.can_unlock("parry_master"))  # requires "perfect_parry"
    tree.unlock("perfect_parry")
    assert_true(tree.can_unlock("parry_master"))
```

- [ ] **Step 2: Implement SkillTree with 3 branches (Dharma/Kshatra/Yoga), 25 nodes, prerequisites, respec**
- [ ] **Step 3: Implement EquipmentSystem (slots: bow, armor, accessory), crafting, upgrading, set bonuses**
- [ ] **Step 4: Implement DivineBlessings (4 blessings, one active, cooldown on swap)**
- [ ] **Step 5: Implement CompanionCommands (Lakshmana/Hanuman/Vanara, unlocked via story)**
- [ ] **Step 6: Create UI scenes (skill tree graph, inventory grid, blessing wheel)**
- [ ] **Step 7: Run tests, verify pass, commit**

---

### Task 10: Episode Content - Act 1: Ocean Crossing

**Files:**
- Create: `scenes/episodes/act1_ocean.tscn`
- Create: `scripts/episodes/act1_ocean.gd`
- Create: `scenes/actors/bosses/surasa.tscn`
- Create: `scripts/actors/bosses/surasa_boss.gd`
- Create: `data/dialogue/act1/*.json`
- Create: `tests/episodes/test_act1.gd`

**Interfaces:**
- Consumes: All previous systems (Player, Combat, Horror, World, Progression)
- Produces: Playable Act 1 with bridge building, sea monster waves, Surasa boss

- [ ] **Step 1: Write failing test for act completion flow**

```gdscript
func test_act1_completion_unlocks_act2():
    var act1 = Act1Ocean.new()
    act1.complete_bridge_building()
    act1.defeat_surasa()
    assert_true(GameManager.get_instance().is_act_unlocked(2))
```

- [ ] **Step 2: Implement Act1 level design (bridge building minigame, wave defense, platforming)**
- [ ] **Step 3: Implement Surasa boss (morphing phases, water mechanics, terror shriek horror event)**
- [ ] **Step 4: Add dialogue, lore entries, cinematic transitions**
- [ ] **Step 5: Run tests, verify pass, commit**

---

### Task 11: Episode Content - Act 2: Beach Landing

**Files:**
- Create: `scenes/episodes/act2_beach.tscn`
- Create: `scripts/episodes/act2_beach.gd`
- Create: `scenes/actors/bosses/prahasta.tscn`
- Create: `scripts/actors/bosses/prahasta_boss.gd`
- Create: `tests/episodes/test_act2.gd`

- [ ] **Step 1-5: Same pattern as Task 10 for amphibious assault, siege mechanics, Prahasta tactical boss**

---

### Task 12: Episode Content - Act 3: City Streets

**Files:**
- Create: `scenes/episodes/act3_city.tscn`
- Create: `scripts/episodes/act3_city.gd`
- Create: `scenes/actors/bosses/kumbhakarna.tscn`
- Create: `scripts/actors/bosses/kumbhakarna_boss.gd`
- Create: `tests/episodes/test_act3.gd`

- [ ] **Step 1-5: Urban combat, verticality, civilian rescue, Kumbhakarna giant boss (sleep/wake cycles)**

---

### Task 13: Episode Content - Act 4: Palace Grounds

**Files:**
- Create: `scenes/episodes/act4_palace.tscn`
- Create: `scripts/episodes/act4_palace.gd`
- Create: `scenes/actors/bosses/indrajit.tscn`
- Create: `scripts/actors/bosses/indrajit_boss.gd`
- Create: `tests/episodes/test_act4.gd`

- [ ] **Step 1-5: Puzzle-combat, stealth, illusion garden horror, Indrajit invisibility/clone boss**

---

### Task 14: Episode Content - Act 5: Throne Room

**Files:**
- Create: `scenes/episodes/act5_throne.tscn`
- Create: `scripts/episodes/act5_throne.gd`
- Create: `scenes/actors/bosses/ravana.tscn`
- Create: `scripts/actors/bosses/ravana_boss.gd`
- Create: `tests/episodes/test_act5.gd`

- [ ] **Step 1-5: Gauntlet, 10-head Ravana (each head = mechanic), true form, alternate ending path for NG+**

---

### Task 11: UI, Menus, Accessibility

**Files:**
- Create: `scenes/ui/main_menu.tscn`
- Create: `scenes/ui/pause_menu.tscn`
- Create: `scenes/ui/hud.tscn` (health, stamina, sanity, divine ability cooldowns)
- Create: `scenes/ui/settings.tscn` (graphics, audio, controls, accessibility)
- Create: `scripts/ui/settings_manager.gd` (Autoload)
- Create: `tests/ui/test_settings.gd`

**Interfaces:**
- Consumes: `SaveSystem` (settings persistence), `GameManager` (game state)
- Produces: `SettingsManager.get/set(key: String, value: Variant)`, `HUD.update_stats()`

- [ ] **Step 1: Write failing tests for settings persistence and accessibility toggles**

```gdscript
func test_horror_intensity_slider_affects_events():
    SettingsManager.set("horror_intensity", 0.5)
    assert_eq(HorrorDirector.get_intensity_multiplier(), 0.5)
```

- [ ] **Step 2: Implement SettingsManager with categories (video, audio, gameplay, accessibility)**
- [ ] **Step 3: Create Main Menu, Pause Menu, HUD, Settings UI with controller/keyboard/touch support**
- [ ] **Step 4: Implement accessibility: horror intensity (0-1), high contrast, remappable controls, arachnophobia (spider enemy swap), colorblind modes**
- [ ] **Step 5: Run tests, verify pass, commit**

---

### Task 12: Audio System & Localization

**Files:**
- Create: `scripts/audio/audio_manager.gd` (Autoload)
- Create: `scripts/audio/ambience_layer.gd`
- Create: `scripts/localization/localization_manager.gd` (Autoload)
- Create: `data/dialogue/` (per-locale JSON)
- Create: `tests/audio/test_audio_manager.gd`

**Interfaces:**
- Consumes: `SettingsManager` (volume), `HorrorDirector` (intensity), `MythologyDatabase` (dialogue)
- Produces: `AudioManager.play_sfx(id, position)`, `play_music(layer, intensity)`, `LocalizationManager.tr(key) -> String`

- [ ] **Step 1: Write failing tests for audio layering and localization fallback**

```gdscript
func test_ambience_layers_blend_with_horror_intensity():
    AudioManager.set_ambience("city_day", 1.0)
    HorrorDirector.set_intensity(0.8)
    AudioManager.update(0.1)
    assert_gt(AudioManager.get_layer_volume("horror"), 0.0)
```

- [ ] **Step 2: Implement AudioManager with 4 ambience layers (base, weather, horror, music), crossfading, 3D positioning**
- [ ] **Step 3: Implement LocalizationManager with 5 locales, Noto Sans font fallback, RTL support for future**
- [ ] **Step 4: Add Sanskrit mantras, chants as audio assets (recorded or TTS with SSML)**
- [ ] **Step 5: Run tests, verify pass, commit**

---

### Task 13: Polish, Performance, Platform Export

**Files:**
- Modify: `project.godot` (export presets final)
- Create: `exports/web/`, `exports/windows/`, `exports/macos/`, `exports/linux/`, `exports/android/`, `exports/ios/`
- Create: `scripts/utils/performance_monitor.gd`
- Create: `tests/integration/test_full_playthrough.gd`

**Interfaces:**
- Consumes: All systems integrated
- Produces: Shippable builds for all 6 platforms

- [ ] **Step 1: Write failing integration test for full act playthrough (headless)**

```gdscript
func test_complete_act1_headless():
    GameManager.new_game()
    # Simulate inputs to complete Act 1
    assert_true(GameManager.get_instance().is_act_completed(1))
```

- [ ] **Step 2: Profile and optimize: LOD, occlusion culling, texture compression (Basis Universal), mesh instancing, shader optimization**
- [ ] **Step 3: Configure export presets per platform (Web: PWA, WASM threads; Mobile: texture formats, permissions)**
- [ ] **Step 4: Run full playthrough test on each platform (CI for Web/Desktop, local for Mobile)**
- [ ] **Step 5: Security audit: save encryption, no eval, input validation, signed exports**
- [ ] **Step 6: Create launch assets (store screenshots, trailer, README, LICENSE, CONTRIBUTING)**
- [ ] **Step 7: Commit, tag v1.0.0-mvp, push**

---

### Task 14: Documentation & Community

**Files:**
- Create: `README.md` (project overview, build instructions, asset credits)
- Create: `docs/DEVELOPER_GUIDE.md` (architecture, adding content, testing)
- Create: `docs/MODDING_GUIDE.md` (data-driven modding, custom episodes)
- Create: `CONTRIBUTING.md`
- Create: `LICENSE` (MIT)
- Create: `asset_credits.md` (all CC0/MIT assets with attribution)

- [ ] **Step 1: Write all documentation**
- [ ] **Step 2: Verify all asset licenses compatible with MIT**
- [ ] **Step 3: Commit, push to GitHub with releases**

---

## Execution Recommendation

**Plan complete and saved to `docs/superpowers/plans/2026-12-02-mythological-horror-game-plan.md`. Please review the plan. Which execution approach would you prefer?**

- **Subagent-driven** - A fresh subagent implements each task and a fresh reviewer checks it before the next one starts, then a whole-branch review at the end. Most thorough; costs a fresh context per task and per review.
- **Native** - I implement every task myself in this session, the way this harness runs work, then one fresh reviewer on the most capable model checks the whole branch. Cheapest and fastest; no independent review until the end.

**For this plan I recommend Subagent-driven, because the 14 tasks have strict interface dependencies (Task N+1 consumes Task N's interfaces) and a shipped mistake in foundation (Tasks 1-3) would cascade. Does the plan capture what you want, and which approach should we use?**