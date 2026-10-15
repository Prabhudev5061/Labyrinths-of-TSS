# UI Architecture & Implementation Notes

## 1. Scene Map
- **`Scenes/UI/MainMenu.tscn`** (`Scripts/UI/main_menu.gd`):
  - Root Main Menu screen set as `run/main_scene` in `project.godot`.
  - Displays background panel, "Labyrinth Of TSS" plaque banner, and 3 textured ribbon buttons ("New Game", "Options", "Quit").
  - "New Game" deferred-loads `res://Scenes/Test_Level.tscn` ensuring time scale is 1.0 and paused state is false.
  - "Options" opens the `OptionsMenu.tscn` overlay.
  - "Quit" terminates the game application.
- **`Scenes/UI/PauseMenu.tscn`** (`Scripts/UI/pause_menu.gd`):
  - Modal overlay (`process_mode = PROCESS_MODE_ALWAYS`) with dark translucent background dimmer.
  - Displays "Paused" header and 3 ribbon buttons ("Resume Game", "Options", "Quit").
  - Toggled via the `Pause` input action or Escape key in `_input()`.
  - Guarded against pausing during player death, restart fade, or when `LevelComplete` is active.
- **`Scenes/UI/OptionsMenu.tscn`** (`Scripts/UI/options_menu.gd`):
  - Reusable volume configuration overlay operable from both Main Menu and Pause Menu.
  - Contains Music and SFX rows with icon labels, percentage readouts, and styled paper sliders.
  - Emits `closed` signal and returns focus to whichever screen invoked it.
- **`Scenes/UI/PlayerHUD.tscn`** (`Scripts/UI/player_hud.gd`):
  - Top-left non-blocking HUD (`mouse_filter = MOUSE_FILTER_IGNORE`).
  - Circular green-chevron paper frame framing the player's idle sprite.
  - Red health bar reacting smoothly via tween to `health_changed` with damage/heal flashes.
  - Anchored at `(x=12, y=36)` below `CoinHUD` `(x=12, y=10)` avoiding any visual or layout overlap.
- **`Scenes/UI/LevelComplete.tscn`** (`Scripts/UI/level_complete.gd`):
  - Modal results screen showing "Level Completed" header, three scoring columns ("Secrets", "Coins", "One Shot Kill") each with 3 stars, coins ratio text, and "Next Level" text button.
  - Triggered for testing via debug key **F9** (`OS.is_debug_build()`) from `GameState.compute_stars()`.
- **`Scenes/UI/GameUI.tscn`** (`Scripts/UI/game_ui.gd`):
  - Persistent gameplay `CanvasLayer` (`layer = 10`, `process_mode = PROCESS_MODE_ALWAYS`) instanced into levels (`Test_Level.tscn`), bundling `PlayerHUD`, `PauseMenu`, and `LevelComplete`.

---

## 2. Sprite & Asset Mapping
| UI Element | Source Asset | Region / Coordinates | Styling / Modulate |
|---|---|---|---|
| **Menu Background** | `Plain Paper UI SpriteSheet.png` | `Rect2(880, 1664, 768, 560)` | NinePatch (margins 120, 120, 120, 120), `#A86E53` |
| **Center Circular Plate** | `Folding & Cutout Paper UI SpriteSheet.png` | `Rect2(96, 3652, 208, 208)` | Peach tint `#FBBD92`, centered 180x180 |
| **Ribbon Buttons** | `Plain Paper UI SpriteSheet.png` | `Rect2(848, 1256, 416, 72)` | StyleBoxTexture (margins 36, 8, 36, 8), dark brown `#7B5540`, hover `#9E6E52`, pressed `#5A3D2D` |
| **Title / Logo Plaque** | `Plain Paper UI SpriteSheet.png` | `Rect2(784, 656, 576, 144)` | NinePatch (margins 50, 15, 50, 15), dark brown `#7B5540` |
| **Portrait Frame** | `Folding & Cutout Paper UI SpriteSheet.png` | `Rect2(348, 3676, 108, 108)` | Scaled 28x28, green chevron border |
| **Knight Portrait** | `res://Assets/Player/Colour1/_Idle.png` | `Rect2(40, 42, 24, 24)` | Scaled 22x22, nearest-neighbor filtering |
| **Slider Track** | `Folding & Cutout Paper UI SpriteSheet.png` | `Rect2(3824, 3856, 224, 56)` | StyleBoxTexture (margins 12, 4, 12, 4) |
| **Slider Grabber Knob** | `Folding & Cutout Paper UI SpriteSheet.png` | `Rect2(4064, 3796, 80, 116)` | Paper knob grabber icon |
| **Selection Flames** | `res://Assets/UI/flame_icon.png` | Native (20x26) | Procedural pixel art flame, `#FEDE8C` / `#F57C00` / `#D9383A` |
| **Star Icons** | `res://Assets/UI/star_icon.png` | Native (15x14) | Filled: `#FEDE8C`; Empty: `Color(0.25, 0.15, 0.1, 0.35)` |

---

## 3. Font & Theme Configuration
- **Font File Used:** `res://Assets/font/BigBlueTerminal/BigBlueTerm437NerdFont-Regular.ttf` (UID: `uid://oamddr4p10a`).
- **Font Settings:**
  - Antialiasing disabled (`antialiasing=0`)
  - Subpixel positioning disabled (`subpixel_positioning=0`)
  - Hinting disabled (`hinting=0`)
  - Default texture filter nearest neighbor (`0`) for crisp pixel rendering.
- **Font Sizes:**
  - `12 px`: Buttons, body labels, HUD values, column headers.
  - `14 px`: Subheadings, menu plaque title ("Labyrinth Of TSS").
  - `18 px`: Large screen headers ("Paused", "Options", "Level Completed").
- **Colors & Outline:**
  - Font text color: cream-yellow `#F8DE8C`.
  - Outline size: 2 px.
  - Outline color: dark brown `#3A2010`.
- **Theme Placement:**
  - Stored in `res://Resources/ui_theme.tres`.
  - Explicitly assigned only to root UI nodes (`MainMenu`, `OptionsMenu`, `PauseMenu`, `LevelComplete`, `TexturedButton`, `TextButton`).
  - Never assigned as project-wide default theme (`gui/theme/custom`), preserving `CoinHUD` look and behavior untouched.

---

## 4. Star Rules & Progression
Star calculations are managed in `GameState.gd` via `compute_stars(level_id)`:
1. **Coins Column:**
   - 3 stars: All coins collected (`collected >= total` or `ratio >= coin_threshold_3_stars` [default 1.0]).
   - 2 stars: At least 66% collected (`ratio >= coin_threshold_2_stars` [default 0.66]).
   - 1 star: At least 1 coin collected.
   - 0 stars: 0 coins collected (or level has no coins).
2. **Secrets Column:**
   - Each level supports 3 secrets (`secrets_total = 3`).
   - Discovered via `GameState.record_secret(buff_type: BuffType, level_id)`.
   - `BuffType` enum: `HEALTH`, `ATTACK`, `MOVEMENT`.
   - Stars awarded equal number of unique buff secrets found (0 to 3).
3. **One Shot Kill Column:**
   - Awarded ONLY if the player never died during that level run (`deaths == 0`).
   - 3 stars if `deaths == 0`, otherwise 0 stars.
   - **Death Persistence:**
     - Single convergence point: `player.gd: restart_level()` calls `GameState.record_death()`.
     - `record_death()` sets `_restarting_after_death = true` and increments `_deaths[level_id]`.
     - When the scene reloads, `GameState._on_root_child_entered()` checks `_restarting_after_death`: if true, it preserves `_deaths[level_id]` and clears the flag; if false (fresh level entry from menu or next level), it resets `_deaths[level_id] = 0` and `_secrets[level_id] = []`.

---

## 5. How to Add a New Menu Button
1. Open or instance `res://Scenes/UI/TexturedButton.tscn` (or `TextButton.tscn` for plain flat text).
2. Set the `button_text` property in the Inspector (e.g. `"Credits"`).
3. Connect the `pressed` (or `button_clicked`) signal to your script handler:
   ```gdscript
   credits_button.pressed.connect(_on_credits_pressed)
   ```
4. Navigation (keyboard arrow keys / gamepad d-pad / mouse hover) and flame selection indicators work automatically out of the box.
