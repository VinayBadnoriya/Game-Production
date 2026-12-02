# Asset Credits

All assets used in this project are free and open source. This file documents the source and license for each asset category.

## 3D Models & Textures

### Kenney.nl (CC0 - Public Domain)
- **Source**: https://kenney.nl/assets
- **Used for**: Base props, UI elements, particle effects, sound effects
- **License**: CC0 1.0 Universal (Public Domain Dedication)
- **Attribution**: Not required, but appreciated: "Assets by Kenney.nl"

### OpenGameArt.org (Various CC0/CC-BY)
- **Source**: https://opengameart.org
- **Used for**: Character models, environment pieces, textures
- **Individual attributions tracked per asset in import metadata**

### Poly Haven (CC0)
- **Source**: https://polyhaven.com
- **Used for**: HDRIs, PBR textures, some models
- **License**: CC0 1.0 Universal
- **Attribution**: "Assets from Poly Haven"

### Godot Asset Library (MIT/CC0)
- **Source**: Built into Godot Editor
- **Used for**: Shaders, plugins, demo project code
- **License**: Varies per asset (MIT, CC0, or Godot-compatible)
- **Attribution**: Per asset license

### Mixamo (Adobe - Free for Games)
- **Source**: https://www.mixamo.com
- **Used for**: Character rigs and animations (retargeted to custom meshes)
- **License**: Free for use in games (Adobe Terms of Use)
- **Attribution**: "Animations from Mixamo"

### Custom Assets (MIT)
- **Created by**: Project contributors
- **Used for**: Hero assets (Rama, Ravana, key bosses, unique environments)
- **License**: MIT License
- **Modeled in**: Blender

## Audio

### Freesound.org (CC0/CC-BY)
- **Source**: https://freesound.org
- **Used for**: Ambience, Foley, horror sound effects
- **License**: CC0 or CC-BY 4.0 (per sound)
- **Attribution**: Tracked per sound in `data/audio/credits.json`

### OpenGameArt.org (CC0/CC-BY)
- **Source**: https://opengameart.org
- **Used for**: Music loops, combat impact sounds
- **License**: Per asset
- **Attribution**: Tracked per asset

### Custom Recordings (MIT)
- **Created by**: Project contributors / local artists
- **Used for**: Sanskrit mantras, chants, character voice lines
- **License**: MIT License

## Fonts

### Noto Sans Family (SIL Open Font License 1.1)
- **Source**: https://fonts.google.com/noto
- **Used for**: All UI text, dialogue, lore (multi-script support)
- **Fonts**: Noto Sans, Noto Sans Devanagari, Noto Sans Tamil, Noto Sans Bengali
- **License**: SIL Open Font License 1.1
- **Attribution**: "Fonts from Google Fonts (Noto family)"

## Code Libraries

### GUT (Godot Unit Testing) - MIT
- **Source**: https://github.com/bitwes/Gut
- **Used for**: Unit and integration testing
- **License**: MIT License
- **Version**: 9.x (Godot 4 compatible)

### Godot Engine - MIT
- **Source**: https://godotengine.org
- **License**: MIT License
- **Version**: 4.2.2+

## Verification

All assets have been verified for license compatibility with MIT (project license). No GPL, copyleft, or proprietary assets are used.

To verify:
1. Check `data/` import metadata for per-asset license info
2. Run `scripts/verify_licenses.gd` (if implemented) to validate all assets
3. Review `asset_credits.md` before each release

## Adding New Assets

When adding new assets:
1. Verify license is MIT-compatible (CC0, MIT, Apache 2.0, BSD, SIL OFL)
2. Record source, license, and attribution in import metadata
3. Update this file if new source/category added
3. Run license verification script