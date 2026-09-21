# Labyrinths of VDIT

**Labyrinths of VDIT** is a 2D side-scrolling action platformer built with **Godot 4.7.1**.

The game emphasizes deliberate movement, precision platforming, pattern recognition, and rewarding mastery. The project is currently in the **foundation and architecture phase**, establishing a clean, decoupled, and scalable project baseline before gameplay implementation begins.

---

## 📁 Project Architecture

The active repository follows a Godot-native, feature-oriented structure with strict responsibility separation:

```text
res://
├── Core/               # Application coordinator, lifecycle, and debug overlay
│   ├── Main/           # main.tscn (entry point) and coordinator script
│   ├── Debug/          # In-engine performance & version debug overlay
│   └── Systems/        # Global/system-level non-autoload hooks
├── Game/               # Gameplay actors, entities, and components (placeholders)
│   ├── Player/         # Future player controller, states, and components
│   ├── Enemies/        # Future enemy state machines and controllers
│   ├── Bosses/         # Future boss encounter logic and phases
│   ├── Interactables/  # Environmental interaction objects (doors, chests)
│   └── Components/     # Reusable logic components (Health, Hitbox, Hurtbox)
├── World/              # Level scenes, tilemaps, and environment layers
│   ├── Levels/         # level_base.tscn template & level_baseline.tscn
│   ├── Environment/    # Static and decorative props
│   ├── Hazards/        # Environmental traps and danger zones
│   └── Checkpoints/    # Spawn and respawn anchors
├── UI/                 # Presentation layers and menus
│   ├── MainMenu/       # Title screen and primary navigation
│   ├── HUD/            # Heads-up display (health, stamina, status)
│   ├── Pause/          # PauseLayer with independent process mode
│   ├── Dialog/         # Dialogue and notification overlays
│   ├── Mobile/         # Architectural location for future virtual touch controls
│   └── Transitions/    # Screen fades and loading transitions
├── Effects/            # Particles and VFX definitions
├── Audio/              # Music tracks and sound effects
├── Data/               # Custom Resource definitions and tuning parameters
├── Documentation/      # Architectural, design, input, and legacy specifications
│
├── Legacy/             # Isolated early prototype scenes, scripts, art, and test levels
│
└── project.godot       # Engine configuration, viewport, input actions, physics layers
```

### Legacy Isolation
All early exploratory prototype files (`level1.tscn`, original player scripts, and preliminary test assets) have been cleanly moved into `Legacy/`. The active game architecture has **zero dependencies** on the Legacy folder. Historical work remains fully preserved and recoverable without cluttering active production code.

---

## 🎮 Input Architecture

Gameplay mechanics consume named **Godot InputMap actions** rather than polling raw hardware keys directly, providing seamless cross-platform parity across Desktop, Gamepad, and future Mobile platforms:

| Action | Keyboard Key | Gamepad Binding |
|:---|:---|:---|
| `move_left` | `A` | Left Stick Left / D-Pad Left |
| `move_right` | `D` | Left Stick Right / D-Pad Right |
| `move_up` | `W` | Left Stick Up / D-Pad Up |
| `move_down` | `S` | Left Stick Down / D-Pad Down |
| `jump` | `Space` | JoyButton 0 (`A` / `Cross`) |
| `attack` | `J` | JoyButton 2 (`X` / `Square`) |
| `interact` | `E` | JoyButton 3 (`Y` / `Triangle`) |
| `pause` | `Escape` | JoyButton 6 (`Start` / `Options`) |

---

## 🛠️ Godot AI Development Addon (Local Only)

The project utilizes a Godot AI addon/plugin locally during development to enable AI-assisted editor workflows and automation.

Please note:
* The Godot AI addon is **installed locally on the developer's machine**.
* The addon directory (`addons/godot_ai/`) is **intentionally excluded from Git tracking and GitHub**.
* The addon files are **not part of the game's source distribution**.

This omission is intentional. The game's runtime architecture is completely independent of the addon. Anyone setting up this project independently to run or build the game does not need the addon. Developers who wish to utilize the same AI-assisted editor workflow can configure their preferred Godot AI editor plugin in their local environment.

---

## 📖 Documentation

Detailed design and engineering specifications can be found in the [`Documentation/`](Documentation/) directory:
* [`Documentation/ARCHITECTURE.md`](Documentation/ARCHITECTURE.md) — Scene hierarchy, coordinator boundaries, and component philosophy.
* [`Documentation/INPUT_ARCHITECTURE.md`](Documentation/INPUT_ARCHITECTURE.md) — InputMap specification, gamepad mappings, and mobile abstraction.
* [`Documentation/SCRIPT_ARCHITECTURE.md`](Documentation/SCRIPT_ARCHITECTURE.md) — Coding conventions, signal flow, and Resource data models.
* [`Documentation/GAME_DESIGN.md`](Documentation/GAME_DESIGN.md) — Game design pillars, challenge philosophy, and scope boundaries.
* [`Documentation/LEGACY.md`](Documentation/LEGACY.md) — Legacy preservation policy, asset index, and recovery workflows.

---

## 🚦 Project Status

* **Current Milestone**: Initial Foundation & Baseline Setup (Complete).
* **Next Steps**: Deliberate, phased implementation of player movement, state machine, and core platforming mechanics.
