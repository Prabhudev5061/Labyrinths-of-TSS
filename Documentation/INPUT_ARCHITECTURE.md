# Labyrinths of VDIT — Input Architecture

## 1. Core Principle: Input Abstraction

Gameplay systems **must never poll raw hardware keys or buttons directly** (e.g. avoid `Input.is_key_pressed(KEY_SPACE)`). All user interactions must flow through named **Godot InputMap Actions**:

```text
Hardware Device (Keyboard / Gamepad / Touch Virtual Controls)
                            ↓
                    InputMap Actions
                            ↓
                    Gameplay Systems
```

This guarantees seamless cross-platform parity across Desktop (Keyboard/Mouse), Gamepads (Xbox/PlayStation), Android, and Mobile Web without rewriting any gameplay logic.

---

## 2. InputMap Action Mapping Table

| Action Name   | Keyboard Key | Gamepad (Xbox/Standard) | Gamepad (PlayStation) | Mobile Virtual Target |
|:--------------|:-------------|:------------------------|:----------------------|:----------------------|
| `move_left`   | `A`          | Left Stick Left / D-Pad Left | Left Stick Left / D-Pad Left | Virtual D-Pad / Joystick |
| `move_right`  | `D`          | Left Stick Right / D-Pad Right | Left Stick Right / D-Pad Right | Virtual D-Pad / Joystick |
| `move_up`     | `W`          | Left Stick Up / D-Pad Up | Left Stick Up / D-Pad Up | Virtual D-Pad / Joystick |
| `move_down`   | `S`          | Left Stick Down / D-Pad Down | Left Stick Down / D-Pad Down | Virtual D-Pad / Joystick |
| `jump`        | `Space`      | Button 0 (`A`)          | Button 0 (`Cross`)    | Jump Button           |
| `attack`      | `J`          | Button 2 (`X`)          | Button 2 (`Square`)   | Attack Button         |
| `interact`    | `E`          | Button 3 (`Y`)          | Button 3 (`Triangle`) | Interact Button       |
| `pause`       | `Escape`     | Button 6 (`Start`)      | Button 6 (`Options`)  | Pause Icon Button     |

---

## 3. Directional Movement Notes

- `A` and `D` are the primary horizontal axes for the 2D side-scrolling platformer.
- In gameplay scripts, directional horizontal input is sampled via:
  ```gdscript
  var direction := Input.get_axis("move_left", "move_right")
  ```
- `W` and `S` exist as explicit actions for future mechanics (e.g. ladder climbing, looking up/down, dropping through one-way platforms) rather than being forcibly conflated with jumping.

---

## 4. Mobile & Android Readiness

When mobile touch controls are introduced in future development phases (`UI/Mobile/`):
- Touch controls will instantiate virtual on-screen buttons (e.g. `TouchScreenButton` or custom Control nodes).
- Virtual buttons will emit input events via `Input.action_press("action_name")` / `Input.action_release("action_name")` or Godot's native `TouchScreenButton.action` property.
- Gameplay scripts remain completely agnostic of whether an action came from a physical keyboard, an analog stick, or a touchscreen.
