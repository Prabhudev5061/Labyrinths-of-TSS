# Labyrinths of VDIT — Legacy Directory Policy & Documentation

## 1. Why `Legacy/` Exists

During early development, prototype scenes, experiment scripts, and preliminary assets were placed directly in root directories (`scenes/`, `scripts/`, `assets/`). As the project transitioned from an exploratory prototype to a production-grade 2D action platformer, a clean architectural rebuild was mandated.

The `Legacy/` directory serves as an isolated preservation vault:
- It guarantees that **zero historical work or assets are lost**.
- It keeps the **active production architecture pristine and uncluttered**.
- It permits rapid inspection, testing, and extraction of past mechanics or art without polluting the new codebase.

---

## 2. Directory Contents

All pre-existing prototype files have been organized under `res://Legacy/`:

```text
Legacy/
├── Scenes/
│   ├── level1.tscn        (Initial tilemap and moving platform prototype)
│   ├── level_2.tscn       (Secondary test level layout)
│   ├── level_3.tscn       (Third test level stub)
│   ├── platform.tscn      (AnimatableBody2D one-way platform prototype)
│   └── player.tscn        (Original CharacterBody2D player prototype)
├── Scripts/
│   ├── player.gd          (Original basic player physics script)
│   └── player.gd.uid
├── Assets/
│   ├── Enemies/           (Goblin, Hooded Knight Sprites, Lake Monster, Spirit)
│   ├── Player/            (Colour1 martial hero animations, Knight -Armor sheets)
│   ├── UI/                (Humble Gift - Paper UI System v1.1)
│   └── World/             (PixelFantasy_Caves_1.0, stringstar fields tilesets)
└── Artwork/
    └── level 2.kra        (Original Krita source document)
```

---

## 3. Dependency Policy

> [!IMPORTANT]
> **Strict Isolation Rule**:
> Code and scenes in the active architecture (`Core/`, `Game/`, `World/`, `UI/`) **must NEVER reference or depend on `res://Legacy/`**.

- The active coordinator `Core/Main/main.tscn` loads clean baseline levels from `World/Levels/` (`res://World/Levels/level_baseline.tscn`).
- If developers wish to inspect or run legacy prototypes, they can open and execute scenes directly via Godot's **Run Current Scene (`F6`)** (e.g. running `res://Legacy/Scenes/level1.tscn`).
- All internal resource dependencies within `Legacy/Scenes/` have been redirected to point to `res://Legacy/...`, making the legacy folder completely self-contained.

---

## 4. Asset Evaluation & Migration Policy

Assets in `Legacy/Assets/` fall into three categories:

1. **Prototype-Only Assets**: Assets used solely to test early engine mechanics (e.g. placeholder tilesets). These remain permanently in `Legacy/Assets/`.
2. **Final Game Candidates**: High-value animations, character sheets, or environmental art intended for the final game.
3. **Unclear Assets**: Preserved safely in `Legacy/Assets/` until formal art-direction passes decide their role.

### Migration Rule:
When an asset or mechanic is selected for the production game:
- Do **not** link directly to `res://Legacy/Assets/...`.
- Cleanly copy/migrate the asset into its respective feature folder (e.g. `Game/Player/` or `World/Tilesets/`).
- Document the migration in the relevant feature log.

---

## 5. How to Recover or Run Old Prototype Work

- Open `res://Legacy/Scenes/level1.tscn` in the Godot Editor.
- Press **F6** (Play Current Scene).
- The legacy level runs independently using its own self-contained player, tileset, and moving platform setup.
