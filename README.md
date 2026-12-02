# Mythological Horror: Lanka War

An open-world action horror game based on the Lanka War episode from the Ramayana. Built with Godot 4.

## Overview

Play as Rama during the Lanka War, fighting through Ravana's forces across 5 distinct acts. Horror is a core mechanic — rakshasas transform at night, sanity drains in darkness, and scripted jumpscares punctuate key moments — while remaining faithful to the epic's narrative and spiritual themes.

## Features

- **Action Combat**: Light/heavy combos, dodge/parry/block, stamina management, divine astras
- **Open Exploration**: 5 large biomes (ocean, beach, city, palace, throne room) with fast travel
- **Horror Systems**: Dynamic day/night cycle, sanity meter, rakshasa transformations, scripted jumpscares
- **Progression**: 3-branch skill tree (Dharma/Kshatra/Yoga), equipment crafting, divine blessings, companion commands
- **Data-Driven**: All content in JSON — enemies, weapons, skills, dialogue, lore (easily moddable)
- **Multi-Platform**: Web (PWA), Windows, macOS, Linux, Android, iOS
- **Accessibility**: Horror intensity slider, high contrast, arachnophobia mode, colorblind support, invincibility option

## Quick Start

### Prerequisites

- Godot 4.2.2+ (standard version)
- Git (for submodules)

### Building

```bash
# Clone with submodules (for GUT testing framework)
git clone --recurse-submodules https://github.com/yourusername/mythological-horror.git
cd mythological-horror

# Open in Godot 4.2+
# Or run headless tests:
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
```

### Exporting

Export templates for Godot 4.2.2 must be installed. Then use the Export dialog or GitHub Actions workflow.

```bash
# Web export (requires export templates)
godot --headless --export-release "Web" exports/web/game.zip

# Desktop exports
godot --headless --export-release "Windows" exports/windows/game.exe
godot --headless --export-release "Linux" exports/linux/game.x86_64
godot --headless --export-release "macOS" exports/macos/game.dmg
```

## Project Structure

```
mythological-horror/
├── addons/                 # Third-party plugins (GUT for testing)
├── assets/                 # Imported assets (textures, models, audio)
├── data/                   # Data-driven content (JSON)
│   ├── enemies/            # Enemy definitions
│   ├── weapons/            # Weapons, armor, accessories
│   ├── skills/             # Skill tree nodes
│   ├── dialogue/           # Dialogue trees
│   └── lore/               # Lore entries
├── scenes/                 # Godot scenes
│   ├── actors/             # Player, enemies, companions, bosses
│   ├── world/              # Biomes, levels
│   ├── episodes/           # Act-specific content
│   └── ui/                 # Menus, HUD, skill tree
├── scripts/                # GDScript source
│   ├── core/               # Singletons, base classes
│   ├── combat/             # Combat system
│   ├── horror/             # Horror systems
│   ├── world/              # Biome, fast travel, events
│   ├── progression/        # Skills, equipment, blessings
│   ├── actors/             # Player, enemy behaviors
│   ├── episodes/           # Act logic
│   ├── ui/                 # UI logic
│   ├── audio/              # Audio management
│   └── localization/       # Localization
├── shaders/                # Custom shaders
├── tests/                  # GUT unit/integration tests
├── exports/                # Export presets and outputs
└── docs/                   # Documentation
```

## Development

### Running Tests

```bash
# All tests
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit

# Specific test
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gtest=test_sanity_clamped_0_100 -gexit
```

### Adding Content

All game content is data-driven. To add new enemies, weapons, skills, or dialogue:

1. Create a JSON file in the appropriate `data/` subdirectory
2. Add the filename to the corresponding `_index.json`
3. Restart the game (or reload database at runtime)

Example enemy:
```json
{
  "id": "new_enemy",
  "name": {"en": "New Enemy", "hi": "नया दुश्मन"},
  "archetype": "grunt",
  "base_stats": {"health": 100, "posture": 60, "stamina": 80},
  "day_form": {"mesh": "res://assets/enemies/new_enemy.glb", "ai": "soldier_patrol"},
  "night_form": {"mesh": "res://assets/enemies/new_enemy_night.glb", "ai": "stalker_ambush", "stats_mult": 1.5},
  "abilities": ["claw_swipe"],
  "drops": [{"item": "claw", "chance": 0.3}]
}
```

### Security

- Save files encrypted with AES-256-GCM + PBKDF2
- No `eval()` or dynamic code execution
- Input validation on all data loading
- Signed exports for desktop/mobile

## Accessibility

The game includes extensive accessibility options:

- **Horror Intensity** (0-100%): Reduces jumpscare frequency, sanity drain, visual effects
- **Arachnophobia Mode**: Replaces spider-like enemies with alternatives
- **High Contrast**: UI and world outlines
- **Colorblind Modes**: Protanopia, Deuteranopia, Tritanopia
- **Invincibility**: For story-focused play
- **Infinite Stamina / No Sanity Drain**: Reduced mechanical pressure

## Localization

Supported languages: English, Hindi (Devanagari), Sanskrit (Devanagari), Tamil, Bengali

All user-facing text stored in `data/dialogue/` and `data/lore/` with locale keys.

## Asset Credits

All assets are free/open source (CC0, MIT, Godot Asset Library). See `asset_credits.md` for full attribution.

## License

MIT License — see `LICENSE` file.

## Contributing

See `CONTRIBUTING.md` for development guidelines.

## Roadmap (Post-MVP)

- Act 2: Beach Landing (Prahasta boss)
- Act 3: City Streets (Kumbhakarna boss)
- Act 4: Palace Grounds (Indrajit boss)
- Act 5: Throne Room (Ravana 10-head boss)
- New Game+ with alternate ending
- Modding API documentation
- Co-op multiplayer (post-launch)