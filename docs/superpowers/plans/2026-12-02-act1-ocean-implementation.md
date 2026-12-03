# Phase 1: Act 1 Ocean Crossing Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Implement the playable vertical slice of Act 1: Ocean Crossing, including the bridge-building defense waves, Surasa boss fight, and core level logic.

**Architecture:** Scene-based level logic using `Act1Ocean` controller, component-based boss AI (`SurasaBoss`), and signal-driven event progression. Integrates with existing foundation singletons (`GameManager`, `MythologyDatabase`).

**Tech Stack:** Godot 4.2+, GDScript, GUT for testing.

**Spec:** docs/superpowers/specs/2026-12-02-mythological-horror-game-design.md

## Global Constraints

- **Engine:** Godot 4.2+
- **Language:** GDScript with static typing
- **Security:** No `eval()`, validated JSON data
- **Performance:** 60 FPS target
- **Assets:** CC0/MIT only

## Review Focus

1. **Wave logic deadlock** -> Act1Ocean tests: wave doesn't start if enemies fail to spawn, progress blocks if wave count is off.
2. **Surasa phase transition state** -> SurasaBoss tests: health tracking during phase morph, AI swap synchronization.
3. **Bridge segment visibility sync** -> Act1Ocean tests: segment array bounds, visibility state persistence.
4. **Cinematic signal timing** -> Act1Ocean tests: act doesn't finish if boss defeat signal missed.
5. **Memory leaks from spawns** -> Act1Ocean tests: enemy nodes freed correctly after wave completion.

---

### Task 1: Act 1 Scene Controller (Act1Ocean)

**Files:**
- Modify: `scripts/episodes/act1_ocean.gd`
- Create: `tests/episodes/test_act1_logic.gd`

**Interfaces:**
- Consumes: `GameManager`, `MythologyDatabase`, `DialogueSystem`
- Produces: `start_act()`, `on_enemy_defeated(id)`, `on_surasa_defeated()`

- [ ] **Step 1: Write failing test for wave progression**

```gdscript
func test_wave_progression_increments_progress():
    var act = Act1Ocean.new()
    act._setup_waves()
    act._current_wave = 1
    act._on_wave_completed()
    assert_gt(act._bridge_progress, 0.0)
```

- [ ] **Step 2: Run test to verify it fails**
Run: `godot --headless -s addons/gut/gut_cmdln.gd -gtest=tests/episodes/test_act1_logic.gd`

- [ ] **Step 3: Implement `_on_wave_completed()` and progression logic in `act1_ocean.gd`**
Implement the internal logic for updating bridge progress and triggering the next wave or boss.

- [ ] **Step 4: Run tests to verify they pass**
- [ ] **Step 5: Commit**

---

### Task 2: Surasa Boss AI & Phase Management

**Files:**
- Modify: `scripts/actors/bosses/surasa_boss.gd`
- Create: `tests/actors/test_surasa_ai.gd`

**Interfaces:**
- Consumes: `BossAI` base class, `CombatComponent`
- Produces: `on_phase_transition(new_phase)`, `_spawn_venom_projectiles()`

- [ ] **Step 1: Write failing test for phase health thresholds**

```gdscript
func test_surasa_phases_on_health_drop():
    var surasa = SurasaBoss.new()
    surasa.max_health = 1000
    surasa.health = 1000
    surasa._phase = 1
    surasa.health = 500 # Should trigger phase 2
    surasa._check_phase_transitions()
    assert_eq(surasa._phase, 2)
```

- [ ] **Step 2: Run test to verify it fails**

- [ ] **Step 3: Implement phase transition callbacks and ability selection in `surasa_boss.gd`**
Flesh out the `_select_phase_attack` logic and `on_phase_transition` scale/effect triggers.

- [ ] **Step 4: Run tests to verify they pass**
- [ ] **Step 5: Commit**

---

### Task 3: Companion AI Integration (Lakshmana/Hanuman)

**Files:**
- Create: `scripts/actors/companions/companion_ai.gd`
- Create: `scenes/actors/companions/lakshmana.tscn`
- Create: `tests/actors/test_companion_ai.gd`

**Interfaces:**
- Consumes: `PlayerController` (for follow target), `CompanionCommands`
- Produces: `follow_player()`, `attack_target(target)`

- [ ] **Step 1: Write failing test for follow behavior**

```gdscript
func test_companion_follows_within_range():
    var player = PlayerController.new()
    var companion = CompanionAI.new()
    companion.setup(player)
    player.global_position = Vector3(10, 0, 10)
    companion.update(1.0)
    assert_gt(companion.velocity.length(), 0) # Should be moving toward player
```

- [ ] **Step 2: Run test to verify it fails**

- [ ] **Step 3: Implement companion follow/attack state machine in `companion_ai.gd`**
Use `NavigationAgent3D` for pathfinding to player or enemies based on stance.

- [ ] **Step 4: Run tests to verify they pass**
- [ ] **Step 5: Commit**

---

### Task 4: Act 1 Vertical Slice Integration

**Files:**
- Create: `scenes/episodes/act1_ocean_integrated.tscn`
- Modify: `scripts/core/game_manager.gd` (register act)

**Interfaces:**
- Consumes: All Act 1 components (Scene Controller, Boss, Companions, Player)
- Produces: Playable level flow from start to completion

- [ ] **Step 1: Create integrated scene with spawn points and bridge markers**
- [ ] **Step 2: Connect Act1Ocean signals to UI (HUD bridge progress)**
- [ ] **Step 3: Verify full flow (Start -> Waves -> Boss -> Complete) manually in Godot**
- [ ] **Step 4: Commit**
