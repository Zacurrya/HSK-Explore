# Project documentation

Design and process documents for HSK Explore. The two files that agents and contributors are expected to read first stay at the project root: `AGENTS.md` and `DESIGN_RULES.md`.

| File | Covers |
| --- | --- |
| `ROADMAP.md` | Chapter progress, planned provinces and open design questions |
| `SHANGHAI_EXPANSION.md` | Proposed expanded Yu Garden, ferry, Lujiazui and Oriental Pearl curriculum/story |
| `NPC_DIALOGUE_ARCHITECTURE.md` | NPC placement, dialogue catalogue, learning tracking and migration status |
| `SUZHOU.md` | Suzhou research notes, the old town layout and the canal route |
| `models.md` | World-art rules: scale, framing, lighting and palette |
| `main_menu.md` | Native main-menu layout, chapter artwork and menu checks |
| [Runtime ownership map](RUNTIME_OWNERSHIP_MAP.md) | Which feature owns each former journey script and how to move it safely |
| [Layout tooling audit](LAYOUT_TOOLING_AUDIT.md) | Retired layout builders, retained dependencies and what to migrate next |

`assets/README.md` is the asset library index and lives with the assets it describes.

## Project structure

```text
scenes/
  chapter_01_arrival/    # Flight, arrival and Pudong; parts/ contains seamless subassemblies
  chapter_02_shanghai/   # Hotel, Shanghai streets, metro and Hongqiao
  chapter_03_suzhou/     # Express, station, canals, market and gardens
  shared/                # Game session host, reusable NPC, compatibility layouts/
  ui/                    # Main menu and learning interfaces
  dev/                   # Debug entry scenes
scripts/
  chapter_01_arrival/    # Arrival-specific presentation and transit helpers
  chapter_02_shanghai/   # Hotel, shops and Hongqiao
  chapter_03_suzhou/     # Suzhou station arrival, district navigation, canal challenge and bridge cinematic
  journey/               # Legacy session, route and mounted-world owners; see migration map
  shared/interaction/    # Reusable feet-to-target reach and walk-through threshold rules
  characters/            # Player and reusable NPC behaviour
  ui/                    # Menus, lesson widgets, audio and pronunciation
assets/
  art/                   # Shared source art, grouped by asset type
  audio/                 # Music, effects, voice
  tilesets/              # Native Godot TileSet resources
  data/                  # Shared curriculum and routes, plus chapter subfolders
tools/                   # Asset utilities, audits and legacy tooling under review
  recipes/               # Legacy layout inputs; do not use for new design
tests/                   # Regression and scene-loading tests
```

Keep stable gameplay IDs and reuse existing locations when revisiting them. Chapter ownership is a folder convention, not a transition rule. Open the chapter scene directly in the Local editor to change its layout; do not regenerate manually edited scenes. The shared compatibility layouts are not a second set of playable levels. Third-party `addons/` and original imported art/audio retain their paths.
