# Combat Balance & Math Specification

This document details the combat balancing, durability calculations, health-to-damage ratios, and heal reward values across the game.

---

## 1. Baseline Player Values

The player's baseline attributes are defined in `Scripts/player.gd`:
* **Max Health:** `100 HP`
* **Base Attack Damage:** `20` per normal swing
* **Invincibility Duration:** `0.5 s`
* **Hit Stun Duration:** `0.25 s`
* **Dodge Duration:** `0.67 s` (Invincibility window: `0.05 s` to `0.50 s`)

---

## 2. Enemy Balance Table

All combat statistics are governed by `Resources/enemy_balance.tres` via `Scripts/enemy_balance.gd`. Local overrides can still be set on instances in the inspector by toggling `use_balance_table = false`.

| Entity | Max HP | Player Hits to Kill | Base Damage | Hits to Kill Player | Heal on Death | % of Player HP | Orb Count | Heal / Orb |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Skeleton** | `80` | **4 hits** | `18` (Atk3: `23`) | **5 hits** (Atk3: **4 hits**) | `8 HP` | **8%** | 4 | `2 HP` |
| **Mushroom** | `50` | **3 hits** | `14` | **7 hits** | `6 HP` | **6%** | 3 | `2 HP` |
| **JumpPadEnemy** | `30` | **2 hits** (or 1 stomp) | `15` | **7 hits** | `6 HP` | **6%** | 3 | `2 HP` |
| **Goblin** (Enemy/Ally) | `60` | **3 hits** | `12` (60% player dmg) | **8 hits** | `0 HP` | **0%** | 0 | `0 HP` |
| **FlyingEye (Melee)** | `40` | **2 hits** | `16` | **6 hits** | `5 HP` | **5%** | 5 | `1 HP` |
| **FlyingEye (Projectile)** | `40` | **2 hits** | `15` | **7 hits** | `5 HP` | **5%** | 5 | `1 HP` |

---

## 3. Design Principles & Verification

### 3.1 Player Survival
* Taking damage feels dangerous without being unfair.
* The player survives **at least 4 hits** from the strongest basic enemy (Skeleton with 1.3x heavy thrust = 23 damage, $100 / 23 \approx 4.3$ hits).
* The player survives **at least 6 hits** from the weakest basic enemy (Mushroom with 14 damage, $100 / 14 \approx 7.1$ hits).

### 3.2 Enemy Durability
* Players need **3 to 4 hits** to defeat a Skeleton ($80 / 20 = 4$).
* Players need **2 to 3 hits** to defeat a Mushroom ($50 / 20 = 2.5 \to 3$).
* Players need **2 hits** to defeat a FlyingEye ($40 / 20 = 2$).

### 3.3 Kill Rewards
* Kills heal between **5% and 8%** of player max health (`5 HP` to `8 HP`).
* Orbs fly towards the player smoothly via `CombatEffects.spawn_heal_orbs()`.
* Each orb restores a clean integer amount (`1 HP` or `2 HP`).

---

## 4. Global Multipliers & Tweaking

`Resources/enemy_balance.tres` exposes three global scaling multipliers:
* `damage_multiplier` (default `1.0`): Scales all enemy attack damage.
* `health_multiplier` (default `1.0`): Scales all enemy max health.
* `heal_multiplier` (default `1.0`): Scales all death heal amounts.

To adjust game difficulty globally:
1. Open `Resources/enemy_balance.tres` in the Godot Inspector.
2. Adjust `damage_multiplier`, `health_multiplier`, or `heal_multiplier`.
3. All enemies automatically read these values on initialization (`_ready()`).
