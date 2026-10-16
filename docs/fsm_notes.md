# Finite State Machine (FSM) Documentation

## 1. Player FSM Overview

The Player character uses an explicit, guarded finite state machine defined in [`Scripts/player.gd`](file:///d:/Godot/labyrinth-of-tss/Scripts/player.gd).

### States (`enum State`)
- `IDLE`: Grounded rest state with zero horizontal input velocity.
- `RUN`: Grounded horizontal locomotion driven by `KeyLeft` / `KeyRight`.
- `JUMP`: Airborne upward movement initiating from jump press, coyote window, jump buffer, or grapple boost.
- `FALL`: Airborne downward movement under gravity.
- `ATTACK`: Grounded or airborne melee weapon attack (`Attack1` or `Attack2`).
- `HIT`: Stunned state reacting to incoming damage with knockback impulse.
- `DODGE`: Grounded roll with invincible window (i-frames).
- `GRAPPLE`: Pendulum swing physics constrained to an anchored `GrappleBlock` or enemy target.
- `DEAD`: Terminal state stopping all movement and input upon zero health or void damage.

---

## 2. Allowed Transitions Table

| Current State | Permitted Next States | Trigger / Condition |
| :--- | :--- | :--- |
| **IDLE** | `RUN`, `JUMP`, `FALL`, `ATTACK`, `DODGE`, `GRAPPLE`, `HIT`, `DEAD` | Horizontal input (`RUN`), jump input (`JUMP`), walking off edge (`FALL`), attack input (`ATTACK`), down key grounded (`DODGE`), grapple key anchor (`GRAPPLE`), damage received (`HIT`), health <= 0 or void (`DEAD`) |
| **RUN** | `IDLE`, `JUMP`, `FALL`, `ATTACK`, `DODGE`, `GRAPPLE`, `HIT`, `DEAD` | Zero input (`IDLE`), jump input (`JUMP`), falling off edge (`FALL`), attack input (`ATTACK`), dodge input (`DODGE`), grapple key anchor (`GRAPPLE`), damage received (`HIT`), health <= 0 or void (`DEAD`) |
| **JUMP** | `FALL`, `IDLE`, `RUN`, `ATTACK`, `GRAPPLE`, `HIT`, `DEAD` | `velocity.y >= 0` (`FALL`), landing on ceiling/floor (`IDLE`/`RUN`), attack input (`ATTACK`), grapple anchor (`GRAPPLE`), damage received (`HIT`), void/fatal (`DEAD`) |
| **FALL** | `IDLE`, `RUN`, `JUMP`, `ATTACK`, `GRAPPLE`, `HIT`, `DEAD` | Floor landing (`IDLE` or `RUN`), coyote/buffered jump (`JUMP`), attack input (`ATTACK`), grapple anchor (`GRAPPLE`), damage received (`HIT`), void/fatal (`DEAD`) |
| **ATTACK** | `IDLE`, `RUN`, `FALL`, `HIT`, `DEAD` | Attack animation completion or safety timeout via `_recover_to_locomotion()`; interrupted by damage (`HIT`) or death (`DEAD`) |
| **HIT** | `IDLE`, `RUN`, `FALL`, `DEAD` | Stun timer expiration (`hit_stun_timer <= 0.0`) or safety cap (`max_hit_time`) via `_recover_to_locomotion()`; fatal damage (`DEAD`) |
| **DODGE** | `IDLE`, `RUN`, `FALL`, `HIT`, `DEAD` | Dodge duration expiration or safety cap (`max_dodge_time`) via `_recover_to_locomotion()`; damage outside i-frames (`HIT`); death (`DEAD`) |
| **GRAPPLE** | `IDLE`, `RUN`, `FALL`, `JUMP`, `HIT`, `DEAD` | Grapple release via `_recover_to_locomotion()`, jump off rope (`JUMP`), damage interruption (`HIT`), death (`DEAD`) |
| **DEAD** | *(None - Terminal)* | Scene reload on timeout or death animation finish |

---

## 3. Player FSM State Diagram

```mermaid
stateDiagram-v2
    [*] --> IDLE
    
    IDLE --> RUN : move input
    RUN --> IDLE : no input
    
    IDLE --> JUMP : jump input
    RUN --> JUMP : jump input
    JUMP --> FALL : velocity.y >= 0
    FALL --> IDLE : land (moveDirection == 0)
    FALL --> RUN : land (moveDirection != 0)
    
    IDLE --> ATTACK : attack input
    RUN --> ATTACK : attack input
    JUMP --> ATTACK : attack input
    FALL --> ATTACK : attack input
    ATTACK --> IDLE : anim finished (on floor)
    ATTACK --> RUN : anim finished (on floor, moving)
    ATTACK --> FALL : anim finished (in air)
    
    IDLE --> DODGE : down input (grounded)
    RUN --> DODGE : down input (grounded)
    DODGE --> IDLE : timer expired (moveDirection == 0)
    DODGE --> RUN : timer expired (moveDirection != 0)
    DODGE --> FALL : timer expired (in air)
    
    IDLE --> GRAPPLE : grapple attached
    RUN --> GRAPPLE : grapple attached
    JUMP --> GRAPPLE : grapple attached
    FALL --> GRAPPLE : grapple attached
    GRAPPLE --> JUMP : jump off rope
    GRAPPLE --> IDLE : release (grounded)
    GRAPPLE --> FALL : release (airborne)
    
    IDLE --> HIT : take_damage()
    RUN --> HIT : take_damage()
    JUMP --> HIT : take_damage()
    FALL --> HIT : take_damage()
    ATTACK --> HIT : take_damage()
    DODGE --> HIT : take_damage() [outside i-frames]
    GRAPPLE --> HIT : take_damage()
    
    HIT --> IDLE : stun expired (on floor)
    HIT --> FALL : stun expired (in air)
    
    IDLE --> DEAD : Health <= 0 / Void
    RUN --> DEAD : Health <= 0 / Void
    JUMP --> DEAD : Health <= 0 / Void
    FALL --> DEAD : Health <= 0 / Void
    ATTACK --> DEAD : Health <= 0 / Void
    DODGE --> DEAD : Health <= 0 / Void
    GRAPPLE --> DEAD : Health <= 0 / Void
    HIT --> DEAD : Health <= 0 / Void
```

---

## 4. State Invariants: What Each State Sets & Clears

| State | Entry Actions (`_enter_state`) | Exit Actions (`_exit_state`) |
| :--- | :--- | :--- |
| **IDLE** | Plays `"Idle"` animation. Resets `jump = 0` on floor. | Clears horizontal zero clamp. |
| **RUN** | Plays `"Run"` animation. | None. |
| **JUMP** | Plays `"Jump"` animation. Applies `JumpVelocity`. Increments `jump`. | None. |
| **FALL** | Plays `"Fall"` animation. | None. |
| **ATTACK** | Sets `IsAttacking = true`. Randomly plays `"Attack1"` or `"Attack2"`. | Sets `IsAttacking = false`. Disables attack `hit_box.set_active(false)`. |
| **HIT** | Sets `is_hit_stunned = true`, `hit_stun_timer = hit_stun_duration`, `is_invincible = true`, `invincibility_timer = invincibility_duration`. Disables `hit_box`. Plays `"Hit"`. | Clears `is_hit_stunned = false`, `hit_stun_timer = 0.0`. |
| **DODGE** | Sets `is_dodging = true`, `dodge_timer = dodge_duration`. Plays `"Dodge"`. Computes dodge direction from input. | Calls `_exit_dodge()`: clears `is_dodging = false`, `is_dodge_invincible = false`, sets `dodge_cooldown_timer = dodge_cooldown`. |
| **GRAPPLE** | Sets `is_grappling = true`. Plays `"Grapple"` animation. | Sets `is_grappling = false`. Calls `grapple_control.retract()`. |
| **DEAD** | Sets `IsDead = true`, `velocity = Vector2.ZERO`. Disables `hit_box`, `hurt_box`. Plays `"Death"`. Frees active heal orbs. | None (terminal). |

---

## 5. Safety Net Caps

To prevent any character state from ever becoming permanently locked due to missing animation signals, collision anomalies, or frame drops, the following exported safety maximum durations are enforced in `_check_safety_caps()`:

- `max_hit_time: float = 0.6s`: If the player remains in `HIT` longer than 0.6s (normal stun is 0.25s), logs a warning and forces `_recover_to_locomotion()`.
- `max_attack_time: float = 1.0s`: If the attack animation does not signal finish within 1.0s, forces attack hitbox off and executes `_recover_to_locomotion()`.
- `max_dodge_time: float = 1.0s`: If dodge exceeds 1.0s (normal duration is ~0.67s), clears dodge flags and executes `_recover_to_locomotion()`.
- `max_grapple_time: float = 8.0s`: Generous failsafe releasing the grapple if continuously attached for 8.0 seconds.

---

## 6. Enemy FSM Overview (Skeleton & Mushroom)

Both `Skeleton.gd` and `Mushroom.gd` share a common state architecture with distinct animations and hit timings.

### States (`enum State`)
- `IDLE`: Resting in place, waiting for idle duration or player detection.
- `WANDER`: Patrolling back and forth between walls and ledge drops.
- `DETECT`: Alert phase on detecting player; plays alert animation before committing to chase.
- `CHASE`: Moving towards detected player while respecting ledge/wall boundaries.
- `ATTACK`: Melee attack sequence with frame-accurate hitbox activation.
- `HIT`: Stunned by incoming damage, plays hit reaction and takes knockback.
- `DEAD`: Fatal damage state, deactivates collisions and queues removal after death animation.

### Allowed Transitions Table (Skeleton & Mushroom)
| Current State | Permitted Next States | Trigger / Condition |
| :--- | :--- | :--- |
| **IDLE** | `WANDER`, `DETECT`, `CHASE`, `HIT`, `DEAD` | Idle timer timeout (`WANDER`), player in detection zone (`DETECT` or `CHASE`), damage (`HIT`), death (`DEAD`) |
| **WANDER** | `IDLE`, `DETECT`, `CHASE`, `HIT`, `DEAD` | Wander timer timeout or wall/ledge (`IDLE`), player detected (`DETECT`/`CHASE`), damage (`HIT`), death (`DEAD`) |
| **DETECT** | `CHASE`, `IDLE`, `HIT`, `DEAD` | Detect animation finished (`CHASE`), player lost/dead (`IDLE`), damage (`HIT`), death (`DEAD`) |
| **CHASE** | `ATTACK`, `IDLE`, `WANDER`, `HIT`, `DEAD` | In attack range (`ATTACK`), player lost/dead or ledge blocked (`IDLE`), damage (`HIT`), death (`DEAD`) |
| **ATTACK** | `CHASE`, `IDLE`, `HIT`, `DEAD` | Attack animation finished or safety timeout (`CHASE` if player in range, else `IDLE`), damage (`HIT`), death (`DEAD`) |
| **HIT** | `CHASE`, `IDLE`, `WANDER`, `DEAD` | Hit stun timer expired (`CHASE` if player near, else `WANDER`/`IDLE`), fatal damage (`DEAD`) |
| **DEAD** | *(None - Terminal)* | Queues free after death animation completes |

### Enemy State Invariants
- **Entering ATTACK**: Resets hitbox tracking; ensures hitbox is initially inactive until exact strike frames.
- **Exiting ATTACK**: Guarantees `hit_box.set_active(false)` regardless of exit reason (interrupted by hit, dead, or animation end).
- **Entering HIT**: Sets `is_stunned = true`, stun timer (Skeleton 0.25s, Mushroom 0.25s), disables hitbox.
- **Exiting HIT**: Clears `is_stunned = false`, clears velocity.
- **Entering DEAD**: Immediately disables `collision_layer = 0`, `collision_mask = 0`, disables hurtbox & hitbox, prevents any further state changes.

### Enemy Safety Net Caps
- `max_hit_time: float = 0.6s`: Recovers from HIT if stun timer or animation is disrupted.
- `max_attack_time: float = 1.2s`: Forces attack hitbox off and returns to IDLE/CHASE if animation fails to signal finish.
- `max_detect_time: float = 1.0s`: Avoids getting stuck in alert pose if animation signal drops.

---

## 7. JumpPadEnemy FSM Overview

Defined in [`Scripts/JumpPadEnemy.gd`](file:///d:/Godot/labyrinth-of-tss/Scripts/JumpPadEnemy.gd).

### States (`enum State`)
- `IDLE`: Resting on ground waiting for player detection or stomp trigger.
- `ATTACK`: Bouncing/jumping upwards towards player with hitbox enabled.
- `HIT`: Stunned by damage.
- `DEAD`: Disabled upon fatal damage.

### Invariants & Safety
- Stomp detector always triggers player bounce impulse even if enemy is stunned or attacking.
- `max_attack_time: float = 1.5s`: Ensures JumpPadEnemy never stays stuck in mid-air or attack state.
- `max_hit_time: float = 0.6s`: Ensures stunned JumpPadEnemy reliably recovers to IDLE.

---

## 8. Goblin FSM Overview (Companion & Enemy Duality)

Defined in [`Scripts/Goblin.gd`](file:///d:/Godot/labyrinth-of-tss/Scripts/Goblin.gd).

### States (`enum State`)
- `IDLE`: Resting in place. When hired, waits near the player. When unhired with coins, awaits interaction (`[L] Hire Goblin (1 Coin)`). When unhired with 0 coins, scans for player.
- `WANDER`: Peaceful patrol within bounds or exploring local terrain.
- `FOLLOW`: Active companion movement keeping pace with the player within `follow_distance_min` to `follow_distance_max`.
- `CHASE`: Hostile pursuit of detected combat target (player if unhired enemy, hostile enemy if hired companion).
- `JUMP`: Obstacle traversal or gap-clearing jump triggered by `WallRay`, `LedgeRay`, or `GapRay`.
- `ATTACK`: Melee weapon swing using weighted random selection (`Attack` or `Attack2`) with frame-driven HitBox windows.
- `HIT`: Stunned by incoming damage, plays hit reaction and takes knockback.
- `DEAD`: Fatal damage state, deactivates collisions and frees node after death animation.

### Allowed Transitions Table (Goblin)
| Current State | Permitted Next States | Trigger / Condition |
| :--- | :--- | :--- |
| **IDLE** | `WANDER`, `FOLLOW`, `CHASE`, `JUMP`, `HIT`, `DEAD` | Idle timeout (`WANDER`), player moves far when hired (`FOLLOW`), target spotted (`CHASE`), obstacle navigation (`JUMP`), damage (`HIT`), death (`DEAD`) |
| **WANDER** | `IDLE`, `FOLLOW`, `CHASE`, `JUMP`, `HIT`, `DEAD` | Wander timer expired or wall (`IDLE`), player distance (`FOLLOW`), target spotted (`CHASE`), damage (`HIT`), death (`DEAD`) |
| **FOLLOW** | `IDLE`, `CHASE`, `JUMP`, `HIT`, `DEAD` | Reached close follow range (`IDLE`), enemy spotted (`CHASE`), wall/gap obstacle (`JUMP`), damage (`HIT`), death (`DEAD`) |
| **CHASE** | `ATTACK`, `FOLLOW`, `IDLE`, `JUMP`, `HIT`, `DEAD` | Within attack range (`ATTACK`), target lost or dead (`FOLLOW` or `IDLE`), wall/gap obstacle (`JUMP`), damage (`HIT`), death (`DEAD`) |
| **JUMP** | `FOLLOW`, `CHASE`, `IDLE`, `HIT`, `DEAD` | Landing on floor (`FOLLOW`, `CHASE`, or `IDLE`), damage (`HIT`), death (`DEAD`) |
| **ATTACK** | `FOLLOW`, `CHASE`, `IDLE`, `HIT`, `DEAD` | Attack animation finished or safety timeout (`FOLLOW` if ally, `CHASE` if target in range, else `IDLE`), damage (`HIT`), death (`DEAD`) |
| **HIT** | `FOLLOW`, `CHASE`, `IDLE`, `DEAD` | Stun timer expired (`FOLLOW` if ally, `CHASE` if hostile target nearby, else `IDLE`), fatal damage (`DEAD`) |
| **DEAD** | *(None - Terminal)* | Queues free after death animation completes |

### Invariants & Safety Net Caps
- **Frame-Driven HitBox**: Active only during frames 4 to 7 (0-based inclusive) driven by `AnimatedSprite2D.frame_changed`.
- **Exit Cleanup**: `hit_box.set_active(false)` is guaranteed upon exiting `ATTACK` or transitioning to `HIT`/`DEAD`.
- **Hiring & Teams**: When hired via `interactable` (Key L), toggles `HitBox.team` and `HurtBox.team` to `Team.PLAYER`, disables player collision layer to allow walking through player, and targets group `"enemy"`.
- **Void Recovery**: Registered in `KillZone`; when falling into void as an ally, teleports back to player position without counting as a player death or losing health.
- **FSM Safety Caps**:
  - `max_hit_time: float = 0.6s`: Recovers from HIT if stun disrupted.
  - `max_attack_time: float = 1.2s`: Forces attack hitbox off and returns to locomotion if animation drops.
  - `max_jump_time: float = 1.5s`: Resets vertical lock if landing fails.

---

## 9. FlyingEye FSM Overview (Melee & Shooter Variants)

Defined in [`Scripts/FlyingEye.gd`](file:///d:/Godot/labyrinth-of-tss/Scripts/FlyingEye.gd).

### Variants (`enum Variant`)
- `Variant.MELEE (0)`: Default sprite coloration. High-speed dash attack on frames 4–7.
- `Variant.PROJECTILE (1)`: Purple tint shader (`Shaders/purple_tint.gdshader`). Standoff ranged attack firing purple laser projectile (`FlyingEyeProjectile.gd`). The purple shader remains persistent throughout its lifecycle, including during hit flash tweens (via `flash_modifier` uniform) and throughout the death animation.

### States (`enum State`)
- `IDLE`: Airborne hover with sinusoidal vertical bobbing (`sin(time * 3.0) * 12.0`).
- `WANDER`: Flying between aerial wander waypoints; clamped below camera ceiling.
- `DETECT`: Alert pause upon sighting player with front or rear raycasts.
- `CHASE`: Pursuing target in 2D space. Melee closes to melee range; Shooter maintains 90–140 px standoff distance.
- `ATTACK`: Melee variant executes forward dash strike; Shooter variant triggers muzzle flash and spawns laser projectile.
- `HIT`: Stunned by incoming damage; knocks back and flashes white without stripping shader.
- `DEAD`: Fatal damage state; disables colliders and frees node after death animation.

### Allowed Transitions Table (FlyingEye)
| Current State | Permitted Next States | Trigger / Condition |
| :--- | :--- | :--- |
| **IDLE** | `WANDER`, `DETECT`, `CHASE`, `HIT`, `DEAD` | Idle timer timeout (`WANDER`), player detected by raycasts (`DETECT`), damage (`HIT`), death (`DEAD`) |
| **WANDER** | `IDLE`, `DETECT`, `CHASE`, `HIT`, `DEAD` | Wander timer timeout (`IDLE`), player detected (`DETECT`), damage (`HIT`), death (`DEAD`) |
| **DETECT** | `CHASE`, `IDLE`, `HIT`, `DEAD` | Detect duration finished (`CHASE`), target lost (`IDLE`), damage (`HIT`), death (`DEAD`) |
| **CHASE** | `ATTACK`, `IDLE`, `HIT`, `DEAD` | Within attack/firing range (`ATTACK`), target lost or dead (`IDLE`), damage (`HIT`), death (`DEAD`) |
| **ATTACK** | `CHASE`, `IDLE`, `HIT`, `DEAD` | Attack animation finished (`CHASE` if target near, else `IDLE`), damage (`HIT`), death (`DEAD`) |
| **HIT** | `CHASE`, `IDLE`, `DEAD` | Stun timer expired (`CHASE` if target near, else `IDLE`), fatal damage (`DEAD`) |
| **DEAD** | *(None - Terminal)* | Queues free after death animation completes |

### Invariants & Safety Net Caps
- **Camera Boundary Lock**: FlyingEye checks active camera bounds each frame and clamps `position.y >= camera_top + margin` so it never escapes upward out of player sight.
- **Melee HitBox**: Active strictly during frames 4 to 7 of `"Attack"` animation. `hit_box.set_active(false)` on exit.
- **Projectile Spawning & Lifecycle**: Shooter variant spawns projectile at `Muzzle` on frame 3 of `"Attack3"` animation.
- **Persistent Shader**: ShaderMaterial is preserved during hit-flash via `flash_modifier` shader uniform, preventing replacement by standard white hit-flash shader.
- **FSM Safety Caps**:
  - `max_hit_time: float = 0.6s`: Recovers from HIT if stun disrupted.
  - `max_attack_time: float = 1.4s`: Restores fly locomotion if attack animation stalls.
  - `max_detect_time: float = 1.0s`: Forces chase if alert pose hangs.

---

## 10. FlyingEyeProjectile FSM & Lifecycle

Defined in [`Scripts/FlyingEyeProjectile.gd`](file:///d:/Godot/labyrinth-of-tss/Scripts/FlyingEyeProjectile.gd).

### States (`enum State`)
- `FLYING`: Traverses in a straight trajectory towards the target position acquired at firing without gravity or homing.
  - Animation: Looping `"Move"` animation.
  - HitBox: Active (`team = ENEMY`, damage = 15).
  - Rotated to match flight angle.
- `EXPLODING`: Impact reaction state.
  - Movement: Velocity zeroed (`Vector2.ZERO`).
  - HitBox: Immediately deactivated via `set_deferred("monitoring", false)` and `set_deferred("monitorable", false)`.
  - Collision: `collision_shape.set_deferred("disabled", true)`.
  - Animation: Non-looping `"Explosion"` animation.
  - Cleanup: `queue_free()` called upon `sprite.animation_finished`, with a 0.8s failsafe timer in case animation is missing or stalls.

### Lifecycle Guards & Collision Rules
1. **Source Collision Exception**: Shooter passes `self` to `proj.setup()`, which calls `add_collision_exception_with(source)` on spawn to prevent the projectile from detonating inside the shooter's own collider or hurtbox.
2. **Arm Time (`arm_time = 0.05s`)**: Wall and terrain contacts within 24 px of the spawn position are ignored during the first 0.05 seconds of flight. Player hits remain valid at all times.
3. **Friendly Fire Exception**: Projectile ignores colliders belonging to the `"enemy"` group (`team = ENEMY`).
4. **Player Dodge Interaction**: If the projectile collides with a player who is currently dodging with active i-frames (`is_dodge_invincible == true`), the projectile deals no damage, adds a collision exception with the player, continues flying in a straight line, and detonates against the next terrain obstacle or expires quietly.
5. **Quiet Free on Max Lifetime / Range**: At `max_lifetime` (4.0s) or `max_range` (600.0px), the projectile is freed quietly without playing the explosion animation.
6. **Cancellation on Player Death**: Projectile connects to player's `died` signal; if player dies while projectile is in flight, it frees quietly.
7. **Single Explosion Guard**: A boolean `_exploding` flag guarantees explosion logic and animation only start once.

