# Labyrinths of VDIT — Script Architecture

## 1. Feature-Oriented Directory Strategy

Scripts reside alongside the scenes and features they support, rather than in a giant disconnected `scripts/` root.

```text
res://
├── Core/
│   ├── Main/ (main.gd, main.tscn)
│   ├── Debug/ (debug_overlay.gd, debug_overlay.tscn)
│   └── Systems/
├── Game/
│   ├── Player/ (player controller, states, components)
│   ├── Enemies/ (enemy controllers, enemy-specific states)
│   ├── Bosses/ (boss controllers, boss-phase states)
│   ├── Interactables/ (doors, chests, switches, shrines)
│   └── Components/ (health, detection, hitbox, hurtbox)
├── World/
│   ├── Levels/ (level_base.gd, level_base.tscn)
│   ├── Environment/
│   └── Hazards/
└── UI/
    ├── Pause/ (pause_layer.gd, pause_layer.tscn)
    ├── Transitions/ (transition_layer.gd, transition_layer.tscn)
    ├── HUD/
    └── MainMenu/
```

*(Existing prototype files in `scripts/player.gd` and `scenes/` are preserved for backward compatibility and prototypes).*

---

## 2. Naming Conventions

- **Files**: `snake_case.gd`, `snake_case.tscn`
- **Classes**: `PascalCase` using `class_name` where global typing is beneficial (e.g. `class_name LevelBase`, `class_name HealthComponent`).
- **Variables & Functions**: `snake_case` (e.g. `current_health`, `take_damage()`).
- **Constants & Enums**: `SCREAMING_SNAKE_CASE` (e.g. `MAX_SPEED`, `enum State { IDLE, RUN, JUMP }`).
- **Private / Internal Functions**: Prefix with underscore `_` (e.g. `_update_state()`).
- **Signals**: Past-tense declarative events (e.g. `damaged`, `health_depleted`, `interacted`).

---

## 3. Single Responsibility Principle & Modularity

- **One primary job per script**: Avoid God objects like `game_manager.gd` that handle combat, audio, saves, and player physics all at once.
- **No speculative fragmentation**: Do not split simple 20-line scripts into 10 micro-files. Aim for cohesion and high readability.

---

## 4. Dependency Direction

Dependencies flow strictly downward and inward:
```text
Core Coordinator
       ↓
  World Layer
       ↓
Entities (Player, Enemy)
       ↓
   Components
```
- A child component does not reach out to parent nodes via hard-coded strings (`get_node("../../..")`).
- A component exposes typed exported properties (`@export var target: Node2D`) or communicates outward via **signals**.

---

## 5. State Machine Strategy

For entities with complex behaviors (Player, Enemies, Bosses):
- Use dedicated state nodes or state classes rather than sprawling `match state:` switch statements inside `_physics_process()`.
- Each entity maintains its own tailored state set; different enemies can have completely distinct state graphs without forcing a universal rigid base.

---

## 6. Data-Driven Design (`Resource`)

Configuration is separated from logic using Godot `Resource` types:
- `EnemyData.gd` / `.tres`: stores health, base movement speed, detection radii, attack damage, stagger resistance.
- `PlayerData.gd` / `.tres`: stores jump force, acceleration, friction, max health.
- Scripts execute behavior; Resources provide parameters.
