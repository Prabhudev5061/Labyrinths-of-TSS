# Labyrinths of VDIT — System Architecture

## 1. Overview & Architectural Philosophy

**Labyrinths of VDIT** is structured around Godot's scene-based, composition-first engine philosophy. Rather than fragmenting the project into arbitrary extension-based folders, code and scenes are organized by **features and responsibility domains**.

The five foundational pillars for every gameplay mechanic are:
1. **Input**: Requests actions without owning mechanic logic.
2. **Detection**: Discovers context (Area2D, RayCast2D, collision queries, signals) without traversing fragile tree paths.
3. **Transformation**: Executes visual, physical, or audio changes independently.
4. **Communication**: Emits past-tense signals (`damaged`, `died`, `opened`, `interacted`) to decouple senders from receivers.
5. **State & Logic**: Tracks explicit states per entity (e.g. Idle, Patrol, Alert, Attack, Hurt, Dead).

---

## 2. Active Project Structure vs. Legacy Separation

To preserve historical prototype work while keeping the active codebase pristine:
- **Active Codebase**: `Core/`, `Game/`, `World/`, `UI/`, `Effects/`, `Audio/`, `Data/`, `Documentation/`.
- **Legacy Vault**: `Legacy/` contains all historical prototype scenes, scripts, artwork, and early test assets.
- **Rule of Separation**: The active architecture has zero dependencies on `Legacy/`.

```text
res://
├── Core/
│   ├── Main/
│   ├── Systems/
│   └── Debug/
├── Game/
│   ├── Player/
│   ├── Enemies/
│   ├── Bosses/
│   ├── Interactables/
│   └── Components/
├── World/
│   ├── Levels/
│   ├── Environment/
│   ├── Hazards/
│   └── Checkpoints/
├── UI/
│   ├── MainMenu/
│   ├── HUD/
│   ├── Pause/
│   ├── Dialog/
│   └── Mobile/
├── Effects/
├── Audio/
├── Data/
├── Documentation/
├── Legacy/
│   ├── Scenes/
│   ├── Scripts/
│   ├── Assets/
│   └── Artwork/
└── project.godot
```

---

## 3. Core Scene Hierarchy & Responsibilities

```text
Main (Node) [process_mode = Always]
├── Systems (Node)
├── World (Node2D) [process_mode = Pausable]
│   ├── LevelLayer (Node2D)
│   ├── EntityLayer (Node2D)
│   └── Effects (Node2D)
├── UI (CanvasLayer) [process_mode = Always]
│   ├── HUD
│   └── Dialog
├── PauseLayer (CanvasLayer) [process_mode = Always]
├── TransitionLayer (CanvasLayer) [process_mode = Always]
└── DebugLayer (CanvasLayer) [process_mode = Always]
```

### Main Game (`Core/Main/main.tscn`)
- **Primary Responsibility**: Application coordinator.
- **Owns**:
  - Application startup and lifecycle.
  - Level loading via `load_level(level_scene: PackedScene)`.
  - High-level coordinator between World, UI, Pause, and Transition layers.
- **Must NOT Own**:
  - Player movement, jumping, combat, or health.
  - Enemy AI, boss phases, or enemy tracking.
  - Level-specific puzzles, collectibles, or geometry.
  - Widget-specific UI code.

### World & Levels (`World/Levels/`)
- **Primary Responsibility**: Container for level geometry, tilemaps, and environmental objects.
- **Owns**:
  - `TileMapLayer`, platforms, hazards, spawn points (`PlayerSpawn`, `EntitySpawnPoints`).
  - Self-contained collision environments.
- **Must NOT Own**:
  - Global game state or window management.
  - Direct UI presentation logic.
  - Hard-coded paths to root or sibling entities (e.g. avoid `get_node("/root/Main/...")`).

### Entities (Player, Enemies, Bosses) (`Game/`)
- **Primary Responsibility**: Dynamic gameplay actors.
- **Owns**:
  - Autonomous state machines and local controllers.
  - Local detection areas, hurtboxes, and hitboxes.
- **Must NOT Own**:
  - Scene loading or level transitions.
  - Direct manipulation of global manager scripts.

### UI Layers (`UI/`)
- **HUD**: In-game player stats, prompts, and indicators (`process_mode = Inherit`).
- **PauseLayer**: Listens to `pause` action, toggles `get_tree().paused`, and displays pause overlay (`process_mode = Always`).
- **TransitionLayer**: Screen fades and loading screens (`process_mode = Always`).
- **DebugLayer**: Non-intrusive FPS counter, engine stats, and version string (`process_mode = Always`).

---

## 4. Component-Based Architecture

Reusability is achieved through **focused components** attached to entities:
- `HealthComponent`: Manages hit points, damage calculation, and emits `damaged(amount)` / `died`.
- `HitboxComponent` & `HurtboxComponent`: Handle attack queries and damage reception across dedicated 2D physics layers.
- `StateMachine`: Encapsulates state transitions for distinct entity behaviors without monolithic `if/elif` blocks.
- `DetectionComponent`: Encapsulates RayCast2D / Area2D queries for player presence, ground, and walls.

**Rule**: Create a component only when behavior is genuinely shared across multiple entities. Do not create components for trivial single-use variables.

---

## 5. Signal & Communication Policy

- Use signals for **upward and outward** communication.
- Use explicit method calls for **downward** communication (parents instructing direct children).
- Never use fragile relative paths like `get_parent().get_parent().get_node(...)`.
- Signal naming follows past-tense factual events:
  - `jumped`, `landed`, `damaged(amount)`, `healed(amount)`, `died`, `opened`, `closed`, `state_changed(old_state, new_state)`.

---

## 6. Autoload / Singleton Policy

- **Zero unnecessary autoloads**: No global managers for standard gameplay tasks.
- Autoloads are only permitted when a system requires:
  1. Global access across all scenes.
  2. Persistent state that survives level unloading and reloading.
  3. Window-independent services (e.g. SaveData, UserSettings, MasterAudio).
