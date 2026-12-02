# Mythological Horror Game: Lanka War (Ramayana) - Design Specification

**Date:** 2026-12-02
**Status:** Approved for Implementation Planning
**Engine:** Godot 4 (GDScript)
**Platforms:** Web, Windows, macOS, Linux, Android, iOS
**License:** MIT (fully open source)

---

## 1. Vision & Scope

### 1.1 Core Concept
A single-episode open-world action horror game set during the Lanka War from the Ramayana. Player controls Rama (with AI companions: Lakshmana, Hanuman, Vanara army) fighting through Ravana's forces. Horror is a core mechanic — rakshasas transform at night, sound design creates unease, scripted jump scares in specific areas — while remaining faithful to the epic's narrative and spiritual themes.

### 1.2 MVP Scope (Single Episode Demo)
- **Episode:** Lanka War (5 acts, ~2-3 hours gameplay)
- **Playable Character:** Rama (with companion AI)
- **Core Systems:** Combat, Exploration, Horror, Progression
- **Platforms:** Web (priority), Desktop, Mobile exports
- **Target:** Solo development, 6-12 months, free/open-source tools only

### 1.3 Success Criteria
- Playable vertical slice with all 4 systems working
- Exports to web/desktop/mobile without platform-specific code
- 60 FPS on 5-year-old hardware (integrated graphics)
- Zero critical security vulnerabilities
- All assets legally usable (CC0, MIT, Godot Asset Library)

---

## 2. Technical Architecture

### 2.1 Engine & Language
- **Godot 4.2+** (MIT license, C++ core, GDScript)
- **GDScript** for all gameplay code (fast iteration, typed, no compilation)
- **C#** only if performance profiling demands (unlikely for MVP)

### 2.2 Project Structure
```
mythological-horror/
├── addons/                 # Third-party plugins (MIT/Apache only)
├── assets/                 # Imported assets (textures, models, audio)
├── data/                   # Data-driven content (JSON/CSV)
│   ├── enemies/
│   ├── weapons/
│   ├── skills/
│   ├── dialogue/
│   └── lore/
├── scenes/
│   ├── actors/             # Player, enemies, NPCs, companions
│   ├── world/              # Levels, biomes, props
│   ├── ui/                 # HUD, menus, inventory, skill tree
│   └── systems/            # Combat, horror, progression managers
├── scripts/
│   ├── core/               # Base classes, interfaces, signals
│   ├── combat/
│   ├── exploration/
│   ├── horror/
│   ├── progression/
│   └── utils/
├── shaders/                # Custom shaders (horror effects, water)
├── exports/                # Export templates, platform configs
└── tests/                  # Unit/integration tests (GUT)
```

### 2.3 Architectural Patterns
- **Data-Driven Design:** All content in `data/` (JSON/CSV), loaded at runtime via `ResourceLoader`
- **Composition over Inheritance:** Actors use component nodes (Health, Combat, AI, HorrorReaction)
- **Signal-Based Communication:** Loose coupling via Godot signals, minimal direct references
- **Autoload Singletons:** `GameManager`, `AudioManager`, `SaveSystem`, `HorrorDirector`, `MythologyDatabase`
- **Scene Instancing:** Levels, enemies, encounters instanced from packed scenes

---

## 3. Core Gameplay Systems

### 3.1 Combat System (Action, Souls-like Lite)
| Feature | Implementation |
|---------|----------------|
| **Attacks** | Light/Heavy combo chains (3-4 hits), charged attacks |
| **Defense** | Dodge roll (i-frames), parry (perfect block → counter), block (stamina cost) |
| **Stamina** | Regenerating bar; consumed by dodge, sprint, heavy attacks, block |
| **Divine Abilities** | 4 slots: Astras (cooldown-based), blessings (passive), Hanuman assist (summon) |
| **Enemy Archetypes** | Grunt (swarm), Elite (parryable), Mini-boss (phases), Boss (multi-phase, QTE) |
| **Damage Types** | Physical, Fire, Divine, Poison, Psychic (horror) |
| **Stagger/Posture** | Enemies have posture bar; full stagger → execution window |

**Data-Driven:** All stats, combos, frame data in `data/combat/`

### 3.2 Exploration System
| Feature | Implementation |
|---------|----------------|
| **Open Zones** | 5 large biomes (ocean, beach, city, palace grounds, throne room) |
| **Traversal** | Sprint, climb (ledges), swim, glide (Hanuman blessing), fast travel (shrines) |
| **World Events** | Dynamic patrols, civilian rescues, corrupted zones, lore discoveries |
| **Environmental Storytelling** | Inscriptions, echoes (audio logs), corpse tableaus, Rakshasa nests |
| **Day/Night Cycle** | 24-min cycle; night = horror intensity +30%, rakshasa transformation |

**Navigation:** Godot NavigationServer3D + custom waypoint graph for companions

### 3.3 Horror System (Core Mechanic)
| Layer | Implementation |
|-------|----------------|
| **Atmospheric** | Dynamic lighting (volumetric fog, god rays), ambient soundscapes (layers: wind, distant screams, chanting), screen-space effects (vignette, chromatic aberration) |
| **Psychological** | Lore entries reveal rakshasa nature; "echo" visions of past atrocities; sanity meter (subtle UI distortion, hallucination shaders) |
| **Jump Scares** | Scripted: 8-10 placed moments (mirror reflections, sudden silence → roar, corpse sits up). **Never random.** Player learns patterns. |
| **Dynamic AI Horror** | Rakshasas: day = humanoid soldiers; night = true forms (procedural mesh morph). Stalk behavior: track player, ambush when isolated. Sound cues: heavy breathing, footsteps in wrong places. |
| **Sanity System** | 0-100. Drained by: darkness, gore, jump scares, psychic attacks. Restored by: shrines, meditation, divine blessings. Low sanity = visual/audio distortions, false UI, companion distrust. |

**HorrorDirector** (Autoload): Manages global horror state, schedules events, coordinates audio/visual/post-processing.

### 3.4 Progression System
| System | Details |
|--------|---------|
| **Skill Tree** | 3 branches: **Dharma** (defense, parry, blessings), **Kshatra** (offense, astras, combos), **Yoga** (sanity, stealth, perception). 25 nodes total. |
| **Equipment** | Bows (4 types), Armor sets (3), Accessories (5). Crafted from enemy drops + world materials. |
| **Divine Blessings** | Granted at shrines: Agni (fire), Vayu (wind/mobility), Varuna (water/healing), Surya (light/anti-horror). One active at a time. |
| **Companion Commands** | Lakshmana (aggressive/defensive), Hanuman (scout/smash/summon), Vanara Squad (flank/distract). Unlocked via story. |
| **New Game+** | Retain skills/equipment; enemies scale; new horror events; alternate ending path. |

---

## 4. Episode: Lanka War - 5 Acts

| Act | Setting | Key Gameplay | Horror Focus | Boss |
|-----|---------|--------------|--------------|------|
| **1. Ocean Crossing** | Bridge building (Ram Setu), shallow sea | Defense waves, platforming on floating rocks | Sea serpents, drowning whispers, night storms | **Surasa** (sea demoness, morphing) |
| **2. Beach Landing** | Trikuta shore, fortified beaches | Amphibious assault, siege equipment, flank routes | Rakshasa scouts in sand, false surrender | **Prahasta** (commander, tactical) |
| **3. City Streets** | Lanka urban, multi-level, civilians | Urban combat, verticality, rescue missions | Civilian possession, mirror hallucinations, alley stalkers | **Kumbhakarna** (giant, sleep/wake cycles) |
| **4. Palace Grounds** | Gardens, temples, traps, elite guards | Puzzle-combat, stealth sections, trap mastery | Illusion gardens, time loops, reflection horrors | **Indrajit** (invisibility, illusion clones) |
| **5. Throne Room** | Ravana's citadel, multi-phase arena | Gauntlet → 1v1 → 10-head phase → true form | Reality distortion, memory corruption, final sanity test | **Ravana** (10 heads, each = mechanic) |

**Act Transition:** Cinematic + skill point reward + blessing choice + save point.

---

## 5. Data-Driven Mythology Content

### 5.1 Data Structure (JSON Examples)

**Enemy Definition** (`data/enemies/rakshasa_scout.json`):
```json
{
  "id": "rakshasa_scout",
  "name": "Rakshasa Scout",
  "lore_id": "lore_rakshasa_origin",
  "archetype": "grunt",
  "base_stats": { "health": 120, "posture": 80, "stamina": 100 },
  "day_form": { "mesh": "res://assets/enemies/rakshasa_humanoid.glb", "ai": "soldier_patrol" },
  "night_form": { "mesh": "res://assets/enemies/rakshasa_true.glb", "ai": "stalker_ambush", "stats_mult": 1.5 },
  "abilities": ["claw_combo", "shadow_step", "terror_shriek"],
  "drops": [{ "item": "rakshasa_claw", "chance": 0.3 }, { "item": "dark_essence", "chance": 0.1 }],
  "horror_triggers": ["player_isolated", "player_low_sanity", "night_time"]
}
```

**Weapon Definition** (`data/weapons/kodanda_bow.json`):
```json
{
  "id": "kodanda_bow",
  "name": "Kodanda (Rama's Bow)",
  "type": "bow",
  "damage": { "physical": 45, "divine": 20 },
  "attack_speed": 1.2,
  "special": "penetrating_shot",
  "lore": "Gifted by Vishvamitra. Never misses its mark when wielded by the righteous.",
  "upgrade_path": ["kodanda_enhanced", "kodanda_divine"]
}
```

### 5.2 Localization Ready
- All user-facing text in `data/dialogue/` and `data/lore/` with locale keys
- Support: English, Hindi, Sanskrit (Devanagari), Tamil, Bengali
- Font: Noto Sans (multi-script, SIL Open Font License)

---

## 6. Security Architecture

### 6.1 Threat Model (Solo Dev, Single-Player, Future Multiplayer Ready)
| Threat | Mitigation |
|--------|------------|
| **Save File Tampering** | AES-256-GCM encryption + HMAC signature. Keys derived from device ID + user passphrase (PBKDF2). |
| **Code Injection** | **No `eval()`, `loadstring()`, or dynamic code execution.** All data parsed via `JSON.parse()` or `CSVParser`. |
| **Asset Injection** | Import validation: only allowlisted extensions (.glb, .png, .ogg, .json). Reject executable formats. |
| **Network (Future)** | If multiplayer added: authoritative server, input validation, rate limiting, encrypted transport (DTLS/WSS). |
| **Cheat Prevention** | Server-authoritative (future). For now: checksum critical memory (health, stamina, sanity) per frame. |
| **Privacy** | No telemetry, no analytics, no network calls without explicit user consent. Offline-first. |

### 6.2 Secure Save System
```gdscript
# scripts/core/secure_save.gd
class_name SecureSave
extends Resource

static func save(data: Dictionary, path: String) -> Error:
    var json = JSON.stringify(data)
    var encrypted = AES256GCM.encrypt(json.to_utf8_buffer(), _derive_key())
    return FileAccess.store_buffer(path, encrypted)

static func load(path: String) -> Dictionary:
    var encrypted = FileAccess.get_file_as_bytes(path)
    var json = AES256GCM.decrypt(encrypted, _derive_key())
    return JSON.parse_string(json.get_string_from_utf8())
```

### 6.3 Export Security
- **Web:** HTTPS only, CSP headers, no `eval` in exported JS
- **Desktop:** Signed builds (codesign on macOS, Authenticode on Windows)
- **Mobile:** Play Integrity / App Attest verification on launch

---

## 7. Asset Pipeline (Free/Open Source Only)

### 7.1 3D Assets
| Source | License | Use Case |
|--------|---------|----------|
| **Kenney.nl** | CC0 | Base props, UI, particles, sound effects |
| **OpenGameArt.org** | CC0/CC-BY | Characters, environments, textures |
| **Godot Asset Library** | MIT/CC0 | Shaders, plugins, demo projects |
| **Poly Haven** | CC0 | HDRIs, PBR textures, models |
| **Mixamo (Adobe)** | Free for games | Character rigs/animations (retarget to custom meshes) |
| **Custom** | MIT | Hero assets (Rama, Ravana, key bosses) - modeled in Blender |

### 7.2 Audio
| Source | License | Use Case |
|--------|---------|----------|
| **Freesound.org** | CC0/CC-BY | Ambience, Foley, horror sounds |
| **OpenGameArt** | CC0/CC-BY | Music loops, combat impacts |
| **Custom** | MIT | Mantras, Sanskrit chants (recorded with local artists) |

### 7.3 Asset Import Rules
- All textures → WebP (lossless for UI, lossy for 3D)
- All audio → OGG Vorbis (music), Opus (SFX)
- All models → GLTF 2.0 (binary .glb)
- Shaders → Godot Shader Language (.gdshader)
- **No proprietary formats** (FBX, PSD, MP3, etc.)

---

## 8. Multi-Platform Deployment

### 8.1 Export Configuration
| Platform | Template | Optimizations |
|----------|----------|---------------|
| **Web (PWA)** | WebAssembly + WebGL 2 | Texture compression (Basis Universal), code splitting, service worker caching, IndexedDB saves |
| **Windows** | Standard x64 | Single executable, no installer needed |
| **macOS** | Universal (ARM64 + x64) | Notarization, hardened runtime |
| **Linux** | x64 + ARM64 | AppImage + Flatpak manifests |
| **Android** | ARM64 + x64 | Minimum API 24, scoped storage, adaptive icons |
| **iOS** | ARM64 | Xcode export, App Store Connect ready |

### 8.2 Platform-Specific Code: **Zero**
- All platform differences handled via Godot's `OS` singleton and export plugins
- Input: `InputMap` with platform-appropriate defaults
- Save: `user://` path (auto-resolves per platform)
- Audio: `AudioServer` handles backend (WebAudio, CoreAudio, PulseAudio, OpenSL)

### 8.3 CI/CD (GitHub Actions - Free for Public Repos)
```yaml
# .github/workflows/export.yml
on: [push, pull_request]
jobs:
  export:
    runs-on: ubuntu-latest
    strategy:
      matrix: [web, windows, linux, macos, android]
    steps:
      - uses: actions/checkout@v4
      - uses: firebelley/godot-export@v6
        with:
          godot_version: 4.2.2
          export_name: ${{ matrix.platform }}
      - uses: actions/upload-artifact@v4
```

---

## 9. Development Phases & Milestones

| Phase | Duration | Deliverable |
|-------|----------|-------------|
| **P0: Foundation** | 4 weeks | Project setup, CI/CD, core architecture (GameManager, data loading, save system), whitebox combat arena |
| **P1: Combat Core** | 6 weeks | Player controller, 3 enemy archetypes, combo system, stamina, parry, divine abilities, hit reactions |
| **P2: Horror Systems** | 5 weeks | HorrorDirector, sanity meter, day/night cycle, rakshasa transformation, 3 scripted jump scares, audio layering |
| **P3: World & Exploration** | 8 weeks | 5 biomes (whitebox → art pass), navigation, fast travel, world events, environmental storytelling |
| **P4: Episode Content** | 6 weeks | Act 1-5 implementation, boss fights, cinematics, dialogue, lore entries, companion AI |
| **P5: Progression & Polish** | 5 weeks | Skill tree, equipment, crafting, blessings, NG+, difficulty settings, accessibility |
| **P6: Multi-Platform** | 4 weeks | Export templates, platform testing, PWA setup, store assets, performance optimization |
| **P7: Release Prep** | 3 weeks | Security audit, playtesting, localization QA, launch trailer, documentation |

**Total:** ~41 weeks (solo, part-time) → ~10 months

---

## 10. Risk Mitigation

| Risk | Probability | Impact | Mitigation |
|------|-------------|--------|------------|
| Scope creep (open world too large) | High | High | **Hard scope lock:** 5 acts, 2-3 hours. Cut ruthlessly. Vertical slice first. |
| Horror/combat balance | Medium | High | Playtest weekly. Separate difficulty sliders: Combat / Horror / Exploration. |
| Asset creation bottleneck | High | Medium | Use kitbashing, procedural variation, focus polish on hero assets only. |
| Web export performance | Medium | High | Profile early. Target 30 FPS on mobile web. LOD system mandatory. |
| Burnout (solo, 10 months) | High | Critical | 4-day work weeks. Mandatory weekends off. Milestone celebrations. Community discord for accountability. |

---

## 11. Open Questions (Resolved in Planning)

1. **Companion AI complexity** → Start simple (follow + basic combat), expand in P4
2. **Sanskrit voice acting** → Crowdsource from community; fallback to text + TTS
3. **Accessibility** → High contrast, remappable controls, horror intensity slider, arachnophobia mode
4. **Mod support** → Data-driven design enables it; document format post-launch

---

## 12. Approval & Next Steps

**Design Approved By:** User (via brainstorming skill gates)

**Next Action:** Invoke `writing-plans` skill to generate detailed implementation plan with tasks, dependencies, and acceptance criteria.

---

*This spec is a living document. Update via git commits with clear messages. Major changes require re-approval.*