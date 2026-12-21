# IdleWorld

**A desktop-first, top-down idle action RPG** where the world keeps playing. This repository contains the first playable **offline prototype**, not a finished online game.

## Current build (prototype 0.1)
- Godot 4.x project, GDScript, compatibility renderer (for older GPUs).
- Top-down Greenhaven arena, auto-navigation, manual WASD/arrows, enemy swarms, automatic attacks, critical hits, damage numbers, XP, gold, blade upgrades, autosave, and always-on-top toggle.
- No paid services, no subscriptions, no external art assets.

### Run on Windows
1. Install **Godot 4.3 or newer**.
2. Clone/download this repository and open `project.godot` in Godot.
3. Press **F6/F5** to run the project (F5 runs the main scene).
4. For a standalone Windows executable, install **Editor → Manage Export Templates**, then use **Project → Export → Windows Desktop → Export Project** (embed PCK if preferred).

Controls: **WASD / arrows** move, **Tab** auto/manual, **Space** pause, **T** always-on-top, **F5** save (in game).

> **Important:** current visuals are procedural prototype shapes and not the intended handcrafted pixel art. The online multiplayer, tradable loot, marketplace, authoritative economy, and dupe protection are **not implemented**. Offline saved items must never be imported into a future live trading economy.

## Future direction
See [GAME_DESIGN.md](docs/GAME_DESIGN.md), [SECURITY.md](docs/SECURITY.md), and [PROGRESS.md](docs/PROGRESS.md). No public hosting or paid infrastructure is authorized.
