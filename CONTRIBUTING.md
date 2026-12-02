# Contributing Guidelines

Thank you for contributing to Mythological Horror: Lanka War! This document outlines the development workflow, coding standards, and contribution process.

## Development Workflow

### Branching Strategy

- `main` — Protected, release-ready code only
- `develop` — Integration branch for features
- `feature/*` — Individual features (e.g., `feature/surasa-boss`)
- `bugfix/*` — Bug fixes (e.g., `bugfix/sanity-regen`)
- `hotfix/*` — Urgent production fixes

### Commit Convention

Follow Conventional Commits:

```
<type>(<scope>): <description>

[optional body]

[optional footer]
```

Types: `feat`, `fix`, `docs`, `style`, `refactor`, `test`, `chore`, `perf`, `security`

Examples:
```
feat(combat): add perfect parry time slow effect
fix(horror): sanity drain not applying at night
docs(readme): update build instructions
test(skilltree): add respec refund test
```

### Pull Request Process

1. Create feature branch from `develop`
2. Implement changes with tests
3. Run full test suite: `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit`
4. Ensure CI passes (lint, tests, security checks)
5. Open PR against `develop`
6. Require 1 approval + CI pass
7. Squash merge to `develop`

## Coding Standards

### GDScript Style

- Use static typing: `var health: float = 100.0`
- 4 spaces indentation (no tabs)
- `snake_case` for variables, functions, signals
- `PascalCase` for classes, enums, constants
- `SCREAMING_SNAKE_CASE` for exported constants
- Max line length: 100 characters
- One class per file (named `class_name.gd`)

### File Organization

```
scripts/
├── core/           # Singletons, base classes, globals
├── combat/         # Combat system components
├── horror/         # Horror systems
├── world/          # World management
├── progression/    # Skills, equipment, blessings
├── actors/         # Player, enemies, companions
├── episodes/       # Act-specific logic
├── ui/             # UI logic
├── audio/          # Audio management
└── localization/   # Localization
```

### Security Rules

- **Never** use `eval()`, `loadstring()`, or dynamic code execution
- All data loaded via `JSON.parse()` or `CSVParser`
- Validate all external data against schemas
- No hardcoded secrets, keys, or tokens
- Save encryption mandatory (AES-256-GCM)

### Performance Guidelines

- Target 60 FPS desktop / 30 FPS mobile web
- Use object pooling for projectiles, effects, enemies
- Implement LOD for distant meshes
- Compress textures (WebP, Basis Universal)
- Profile before optimizing

## Testing

### Test Structure

```
tests/
├── core/           # Foundation tests
├── combat/         # Combat system tests
├── actors/         # Player/enemy behavior tests
├── horror/         # Horror system tests
├── world/          # Biome, fast travel tests
├── progression/    # Skills, equipment tests
├── episodes/       # Act content tests
├── ui/             # UI tests
├── audio/          # Audio tests
└── integration/    # Full playthrough tests
```

### Writing Tests

- Use GUT framework
- One test file per script under test
- Test naming: `test_<function>_<scenario>`
- Use `before_each()` / `after_each()` for setup/teardown
- Mock external dependencies

Example:
```gdscript
extends GutTest

func test_sanity_clamped_0_100():
    var sanity = SanitySystem.new()
    sanity.drain(150)
    assert_eq(sanity.get_sanity(), 0)
    sanity.restore(200)
    assert_eq(sanity.get_sanity(), 100)
```

### Running Tests

```bash
# All tests
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit

# Specific test
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gtest=test_sanity_clamped_0_100 -gexit

# With verbose output
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit -v
```

## Adding Content

### Data-Driven Design

All content lives in `data/` as JSON. To add new content:

1. Create JSON file in appropriate subdirectory
2. Follow schema (see existing files)
3. Add filename to corresponding `_index.json`
4. Test in-game

### Schema Examples

**Enemy** (`data/enemies/`):
```json
{
  "id": "unique_id",
  "name": {"en": "Name", "hi": "नाम"},
  "archetype": "grunt|elite|miniboss|boss",
  "base_stats": {"health": 100, "posture": 80, "stamina": 100},
  "day_form": {"mesh": "...", "ai": "..."},
  "night_form": {"mesh": "...", "ai": "...", "stats_mult": 1.5},
  "abilities": ["ability_id"],
  "drops": [{"item": "item_id", "chance": 0.3}]
}
```

**Skill** (`data/skills/`):
```json
{
  "id": "unique_id",
  "name": {"en": "Name"},
  "branch": "dharma|kshatra|yoga",
  "tier": 1,
  "prerequisites": ["prereq_skill_id"],
  "cost": 1,
  "effects": [{"type": "effect_type", "value": 1.5}]
}
```

## Localization

All user-facing text supports: English, Hindi, Sanskrit, Tamil, Bengali.

- Add translations to dialogue/lore JSON files
- Use locale keys: `en`, `hi`, `sa`, `ta`, `bn`
- Test with `LocalizationManager.set_locale()`

## Accessibility

All new features must consider:
- Horror intensity slider integration
- Colorblind-safe colors
- Keyboard/controller/touch support
- Screen reader compatible UI (proper labels)
- Configurable difficulty per system

## Documentation

- Update `README.md` for user-facing changes
- Update `docs/DEVELOPER_GUIDE.md` for architecture changes
- Comment public APIs with `##` docstrings
- Keep `CHANGELOG.md` updated (auto-generated from commits)

## Code Review Checklist

- [ ] Tests pass (CI green)
- [ ] No security violations (no eval, validated inputs)
- [ ] Follows GDScript style guide
- [ ] Static typing used
- [ ] Performance profiled (if applicable)
- [ ] Accessibility considered
- [ ] Documentation updated
- [ ] No hardcoded strings (use localization)
- [ ] Asset licenses verified

## Reporting Issues

Use GitHub Issues with templates:
- **Bug Report**: Steps to reproduce, expected vs actual, logs
- **Feature Request**: Use case, proposed solution, alternatives
- **Security Issue**: Email security@ directly, do not file public issue

## Community

- Be respectful and inclusive
- Follow Code of Conduct (Contributor Covenant)
- Help newcomers in discussions
- Credit contributors in releases

## Questions?

Open a GitHub Discussion or check `docs/DEVELOPER_GUIDE.md`.