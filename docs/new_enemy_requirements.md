# New Enemy Requirements Template

Use this document as a specification template when requesting a new enemy. Copy the **Template** section below, fill out the fields you care about (or leave blank to accept the documented defaults), and paste it into your prompt.

---

## How to Fill This Out
1. **Copy the Template block** into your request prompt.
2. **Fill in the specifics** you have ready (asset paths, desired animations, unique attacks, etc.).
3. **Leave anything blank** that you are comfortable letting the implementation default. Defaults are stated in brackets `[Default: ...]`.
4. If your sprite asset is already imported in `Assets/Enemies/<Name>/`, mention the folder name so sprite sheet frames can be verified directly.

---

## Enemy Specification Template (Fill-in-the-Blanks)

```markdown
### 1. Identity
- **Enemy Name**: [e.g. Goblin, Mushroom, Flying Eye]
- **Scene File Path**: [Default: Scenes/<EnemyName>.tscn]
- **Script File Path**: [Default: Scripts/<EnemyName>.gd]
- **Base Node Type**: [Default: CharacterBody2D]
- **Node Structure**: [Default: Standard combat FSM structure:
    CharacterBody2D
    ├── AnimatedSprite2D
    ├── CollisionShape2D (body)
    ├── HitBox (Area2D with CollisionShape2D)
    ├── HurtBox (Area2D with CollisionShape2D)
    ├── FrontRay (RayCast2D)
    ├── BackRay (RayCast2D)
    └── LedgeRay (RayCast2D)]
- **Base Script / Class**: [Default: Extends CharacterBody2D, class_name <EnemyName>]

### 2. Animations & SpriteFrames
- **SpriteFrames Resource Path / Folder**: [Default: Assets/Enemies/<EnemyName>/]
- **Available Animations & Loop Settings**:
  - Idle: [Default: Loop = Yes, FPS = 8.0]
  - Walk / Run: [Default: Loop = Yes, FPS = 8.0]
  - Hit: [Default: Loop = No, FPS = 8.0. Plays on taking damage]
  - Death: [Default: Loop = No, FPS = 8.0. Queue_free on animation finish]
  - Attacks (List each):
    - [e.g. Attack: Loop = No, Frame Count = 8]
    - [e.g. Attack2: Loop = No, Frame Count = 8]
- **Missing Animation Handling**: [Default: If Hit is missing, flash white + knockback without playing anim; if Death is missing, queue_free immediately on zero health]

### 3. Core Stats & Tunables
- **Max Health**: [Default: 40]
- **Chase Speed**: [Default: 60.0 px/s]
- **Wander Speed**: [Default: 35.0 px/s]
- **Gravity**: [Default: 900.0 px/s²]
- **Attack Damage**: [Default: 15]
- **Attack Range (distance to trigger attack)**: [Default: 38.0 px]
- **Attack Cooldown**: [Default: 1.0 s]
- **Knockback Force (when hit by player)**: [Default: 140.0]
- **Hit Stun Duration (interruption on hit)**: [Default: 0.28 s]
- **Blink Duration (white flash)**: [Default: 0.3 s]

### 4. Finite State Machine (FSM)
- **Supported States**:
  - `IDLE`: Waits for random duration (`idle_time_min` to `idle_time_max`), then wanders.
  - `WANDER`: Moves at `wander_speed` for random duration (`wander_time_min` to `wander_time_max`). Reverses or returns to IDLE at walls and ledges.
  - `DETECT`: Entered when rays see player. Alert phase for `detect_time` (0.3s): stops, faces player. If player lost, returns to IDLE. Transitions to CHASE when timer expires.
  - `CHASE`: Pursues player at `chase_speed`. Retains target for `lose_target_time`. Stops at ledges if `chase_stops_at_ledge` is true. Transitions to ATTACK within range.
  - `ATTACK`: Melee swing with frame-driven HitBox windows. Single hit per swing. Transitions to CHASE (if player seen) or IDLE.
  - `HIT`: Physical stagger and stun. Disables HitBox, plays Hit anim, applies knockback. Recovers to CHASE or IDLE.
  - `DEAD`: Disables colliders, stops movement, spawns blood & heal orbs, plays Death anim, frees node.
- **FSM Tunables**:
  - **Idle Duration Range**: [Default: 1.0 s to 2.5 s]
  - **Wander Duration Range**: [Default: 1.5 s to 3.0 s]
  - **Detect / Alert Duration**: [Default: 0.3 s]
  - **Chase Stops at Ledge**: [Default: true]

### 5. Detection & Ledge Safety
- **Detection Method**: RayCast2D (FrontRay + BackRay)
  - **Front Detection Range**: [Default: 250.0 px, facing forward]
  - **Back Detection Range**: [Default: 100.0 px, facing backward; turns around on detect]
  - **Ray Y-Offset**: [Default: Vector2(0, 5)]
  - **Line-of-Sight Occlusion**: [Default: Yes, Layer 1 world blocks rays]
  - **Lose Target / Memory Window**: [Default: 1.5 s]
- **Ledge Detection**:
  - **LedgeRay**: [RayCast2D pointing down in front of feet, flips with facing]
  - **Ledge Offset**: [Default: 2-4 px beyond front of collision shape]
  - **Ledge Target Depth**: [Default: Vector2(0, 15)]

### 6. Attacks & Active HitBox Windows
- **Active HitBox Frame Windows (0-based inclusive: start_frame to end_frame)**:
  - Attack: [Default: Vector2i(4, 7)]
  - Attack2: [Default: Vector2i(4, 7)]
  - Attack3: [Default: Vector2i(3, 5)]
- **Attack Interruption**: [Default: Taking damage immediately cancels attack and disables HitBox]
- **Hit Frequency Per Swing**: [Default: Strictly 1 hit per swing]

### 7. Collision Layers & Masks
- **Body (CharacterBody2D)**: Layer 1, Mask 1
- **HitBox (Area2D)**: Layer 2, Mask 0
- **HurtBox (Area2D)**: Layer 0, Mask 2
- **Detection Rays (FrontRay / BackRay / LedgeRay)**: Mask 1

### 8. Combat Effects & Drops
- **Blood Particles**: [Default: Enabled via CombatEffects.spawn_blood]
- **White Flash**: [Default: Enabled via CombatEffects.blink_sprite]
- **Heal Orbs on Death**: [Default: heal_amount = 10, orb_count = 5, custom_heal_per_orb = 0 via CombatEffects.spawn_heal_orbs]
- **KillZone Behavior**: [Default: Quiet removal when falling into abyss]
- **Grappleable**: [Default: Yes (group "enemy")]
```

---

## Completed Example 1: Skeleton Enemy

Below is the filled-out specification representing the implemented **Skeleton** enemy:

```markdown
### 1. Identity
- **Enemy Name**: Skeleton
- **Scene File Path**: Scenes/Skeleton.tscn
- **Script File Path**: Scripts/Skeleton.gd
- **Base Node Type**: CharacterBody2D
- **Node Structure**:
    Skeleton (CharacterBody2D)
    ├── AnimatedSprite2D
    ├── CollisionShape2D (Vector2(3.5, 0.5), size 25x51)
    ├── HitBox (Area2D, pos Vector2(40, -0.5), size 66x53)
    ├── HurtBox (Area2D, pos Vector2(3.5, 0.5), size 29x51)
    ├── FrontRay (RayCast2D, pos Vector2(0, 5), target (250, 0))
    ├── BackRay (RayCast2D, pos Vector2(0, 5), target (-100, 0))
    └── LedgeRay (RayCast2D, pos Vector2(18, 20), target (0, 15))
- **Base Script / Class**: Extends CharacterBody2D, class_name Skeleton

### 2. Animations & SpriteFrames
- **SpriteFrames Resource Path / Folder**: Assets/Enemies/Skeleton/
- **Available Animations**:
  - Idle: Loop = Yes, FPS = 8.0 (4 frames: 0-3)
  - Walk: Loop = Yes, FPS = 8.0 (4 frames: 0-3)
  - Hit: Loop = No, FPS = 8.0 (4 frames: 0-3)
  - Death: Loop = No, FPS = 8.0 (4 frames: 0-3)
  - Attack: Loop = No, FPS = 8.0 (8 frames: 0-7)
  - Attack2: Loop = No, FPS = 8.0 (8 frames: 0-7)
  - Attack3: Loop = No, FPS = 8.0 (6 frames: 0-5)

### 3. Core Stats & Tunables
- **Max Health**: 40
- **Chase Speed**: 60.0 px/s
- **Wander Speed**: 35.0 px/s
- **Gravity**: 900.0 px/s²
- **Attack Damage**: 15
- **Attack Range**: 38.0 px
- **Attack Cooldown**: 1.0 s
- **Knockback Force**: 140.0
- **Hit Stun Duration**: 0.28 s
- **Blink Duration**: 0.3 s

### 4. Finite State Machine (FSM)
- **States**: `IDLE`, `WANDER`, `DETECT`, `CHASE`, `ATTACK`, `HIT`, `DEAD`
- **Idle Duration**: 1.0 s to 2.5 s
- **Wander Duration**: 1.5 s to 3.0 s (reverses at walls and ledges)
- **Detect Duration**: 0.3 s alert pause
- **Chase Stops at Ledge**: true (never falls into gaps)

### 5. Detection & Ledge Safety
- **FrontRay**: 250.0 px forward
- **BackRay**: 100.0 px backward (turns around immediately)
- **LedgeRay**: Vector2(18, 20), target Vector2(0, 15)
- **Lose Target Memory**: 1.5 s

### 6. Attacks & Active HitBox Windows
- **Attack**: Vector2i(4, 7)
- **Attack2**: Vector2i(4, 7)
- **Attack3**: Vector2i(3, 5)
- **Hit Frequency**: Single hit per swing

### 7. Collision Layers & Masks
- **Body**: Layer 1, Mask 1
- **HitBox**: Layer 2, Mask 0
- **HurtBox**: Layer 0, Mask 2
- **Rays**: Mask 1

### 8. Combat Effects & Drops
- **Blood**: Spawns Blood.tscn via CombatEffects.spawn_blood
- **Flash**: CombatEffects.blink_sprite (0.3 s)
- **Heal Orbs**: heal_amount = 10, orb_count = 5 via CombatEffects.spawn_heal_orbs
- **Group**: ["enemy"]
```

---

## Completed Example 2: Mushroom Enemy

Below is the filled-out specification representing the implemented **Mushroom** enemy:

```markdown
### 1. Identity
- **Enemy Name**: Mushroom
- **Scene File Path**: Scenes/Mushroom.tscn
- **Script File Path**: Scripts/Mushroom.gd
- **Base Node Type**: CharacterBody2D
- **Node Structure**:
    Mushroom (CharacterBody2D)
    ├── AnimatedSprite2D
    ├── CollisionShape2D (Vector2(0, 7.5), size 20x37)
    ├── HitBox (Area2D, pos Vector2(29.5, 6.5), size 37x39)
    ├── HurtBox (Area2D, pos Vector2(0, 7.5), size 22x37)
    ├── FrontRay (RayCast2D, pos Vector2(0, 5), target (250, 0))
    ├── BackRay (RayCast2D, pos Vector2(0, 5), target (-100, 0))
    └── LedgeRay (RayCast2D, pos Vector2(14, 20), target (0, 15))
- **Base Script / Class**: Extends CharacterBody2D, class_name Mushroom

### 2. Animations & SpriteFrames
- **SpriteFrames Resource Path / Folder**: Assets/Enemies/Mushroom/
- **Available Animations**:
  - Idle: Loop = Yes, FPS = 8.0 (4 frames: 0-3)
  - Run: Loop = Yes, FPS = 8.0 (8 frames: 0-7) [Used for Chase at 1.0x, Wander at wander_speed/chase_speed (~0.55x)]
  - Hit: Loop = No, FPS = 8.0 (4 frames: 0-3)
  - Death: Loop = No, FPS = 8.0 (4 frames: 0-3)
  - Attack: Loop = No, FPS = 8.0 (8 frames: 0-7)
  - Attack2: Loop = No, FPS = 8.0 (8 frames: 0-7)

### 3. Core Stats & Tunables
- **Max Health**: 35
- **Chase Speed**: 55.0 px/s
- **Wander Speed**: 30.0 px/s
- **Gravity**: 900.0 px/s²
- **Attack Damage**: 12
- **Attack Range**: 36.0 px
- **Attack Cooldown**: 1.0 s
- **Knockback Force**: 130.0
- **Hit Stun Duration**: 0.28 s
- **Blink Duration**: 0.3 s

### 4. Finite State Machine (FSM)
- **States**: `IDLE`, `WANDER`, `DETECT`, `CHASE`, `ATTACK`, `HIT`, `DEAD`
- **Idle Duration**: 1.0 s to 2.5 s
- **Wander Duration**: 1.5 s to 3.0 s (reverses at walls and ledges, plays slower Run anim)
- **Detect Duration**: 0.3 s alert pause
- **Chase Stops at Ledge**: true (never falls into gaps)

### 5. Detection & Ledge Safety
- **FrontRay**: 250.0 px forward
- **BackRay**: 100.0 px backward (turns around immediately)
- **LedgeRay**: Vector2(14, 20), target Vector2(0, 15)
- **Lose Target Memory**: 1.5 s

### 6. Attacks & Active HitBox Windows
- **Attack**: Vector2i(4, 7)
- **Attack2**: Vector2i(4, 7)
- **Hit Frequency**: Single hit per swing

### 7. Collision Layers & Masks
- **Body**: Layer 1, Mask 1
- **HitBox**: Layer 2, Mask 0
- **HurtBox**: Layer 0, Mask 2
- **Rays**: Mask 1

### 8. Combat Effects & Drops
- **Blood**: Spawns Blood.tscn via CombatEffects.spawn_blood
- **Flash**: CombatEffects.blink_sprite (0.3 s)
- **Heal Orbs**: heal_amount = 10, orb_count = 5 via CombatEffects.spawn_heal_orbs
- **Group**: ["enemy"]
```

---

## Completed Example 3: Goblin Companion & Enemy Duality

Below is the filled-out specification representing the implemented **Goblin** companion/enemy:

```markdown
### 1. Identity
- **Enemy Name**: Goblin
- **Scene File Path**: Scenes/Goblin.tscn
- **Script File Path**: Scripts/Goblin.gd
- **Base Node Type**: CharacterBody2D
- **Node Structure**:
    Goblin (CharacterBody2D)
    ├── AnimatedSprite2D
    ├── CollisionShape2D (Vector2(0, 7.5), size 16x31)
    ├── HitBox (Area2D, pos Vector2(18, 6), size 32x34, team ENEMY/PLAYER)
    ├── HurtBox (Area2D, pos Vector2(0, 7.5), size 18x31, team ENEMY/PLAYER)
    ├── FrontRay (RayCast2D, pos Vector2(0, 5), target (220, 0))
    ├── BackRay (RayCast2D, pos Vector2(0, 5), target (-90, 0))
    ├── LedgeRay (RayCast2D, pos Vector2(14, 20), target (0, 18))
    ├── WallRay (RayCast2D, pos Vector2(10, 4), target (16, 0))
    ├── GapRay (RayCast2D, pos Vector2(30, 20), target (0, 16))
    └── Interactable (Area2D, collision_layer 8, collision_mask 0)
- **Base Script / Class**: Extends CharacterBody2D, class_name Goblin

### 2. Animations & SpriteFrames
- **SpriteFrames Resource Path / Folder**: Assets/Enemies/Goblin/
- **Available Animations**:
  - Idle: Loop = Yes, FPS = 8.0 (4 frames: 0-3)
  - Run: Loop = Yes, FPS = 8.0 (8 frames: 0-7)
  - Hit: Loop = No, FPS = 8.0 (4 frames: 0-3)
  - Death: Loop = No, FPS = 8.0 (4 frames: 0-3)
  - Attack: Loop = No, FPS = 8.0 (8 frames: 0-7)
  - Attack2: Loop = No, FPS = 8.0 (8 frames: 0-7)

### 3. Core Stats & Tunables
- **Max Health**: 60
- **Attack Damage**: 12 (60% of player attack power)
- **Chase Speed**: 65.0 px/s
- **Follow Speed**: 95.0 px/s
- **Wander Speed**: 35.0 px/s
- **Jump Velocity**: -220.0 px/s
- **Hire Cost**: 1 Coin (Key L is the interaction key)

### 4. Duality & Hiring Mechanic
- **When Unhired**:
  - If Player has Coins (> 0): Neutral/Interactive. Idle or peaceful wandering. Displays `[L] Hire Goblin (1 Coin)`.
  - If Player has 0 Coins: Hostile Enemy. Retains full ledge traversal perks (jumps obstacles, clears gaps, chases and attacks player).
  - Can be hired via `Interactable` area using `KeyInteract` (Key L). Deducts 1 coin from `GameState.spend_coins(1)`.
- **When Hired (Ally)**:
  - Switches `HitBox.team` and `HurtBox.team` to `Team.PLAYER`.
  - Collision mask clears player layer (layer 2) so ally and player smoothly pass through each other.
  - Follows player closely; leaps over walls and gaps using ledge traversal rays (`WallRay`, `LedgeRay`, `GapRay`).
  - Fights hostile enemies in group `"enemy"`.
  - Void Recovery: If Goblin falls into a `KillZone`, respawns back to safe player position without dying or consuming player lives.
  - Multi-Ally Support: Player can hire any number of available Goblins in a level.

### 5. Active HitBox Windows
- **Attack & Attack2**: Frames 4 to 7 (0-based inclusive) driven by `AnimatedSprite2D.frame_changed`.
- **Hit Frequency**: Strictly 1 hit per swing.

### 6. Combat Effects & Drops
- **Blood**: Spawns Blood.tscn via CombatEffects.spawn_blood
- **Flash**: CombatEffects.blink_sprite (0.3 s)
- **Heal on Death**: 0 HP (allies do not drop heal orbs).
```

---

## Completed Example 4: FlyingEye (Melee & Projectile Shooter Variants)

Below is the filled-out specification representing the implemented **FlyingEye** enemies:

```markdown
### 1. Identity
- **Base Scene**: Scenes/FlyingEye.tscn
- **Melee Variant Scene**: Scenes/FlyingEye_Melee.tscn (`variant = Variant.MELEE = 0`)
- **Shooter Variant Scene**: Scenes/FlyingEye_Shooter.tscn (`variant = Variant.PROJECTILE = 1`)
- **Laser Bullet Scene**: Scenes/FlyingEye_projectile.tscn
- **Script File Paths**: Scripts/FlyingEye.gd, Scripts/FlyingEyeProjectile.gd
- **Base Node Type**: CharacterBody2D
- **Node Structure**:
    FlyingEye (CharacterBody2D)
    ├── AnimatedSprite2D
    ├── CollisionShape2D (CircleShape2D, radius 10)
    ├── HitBox (Area2D, pos Vector2(14, 0), radius 12, team ENEMY)
    ├── HurtBox (Area2D, radius 10, team ENEMY)
    ├── FrontRay (RayCast2D, pos Vector2(0, 0), target (220, 0))
    └── BackRay (RayCast2D, pos Vector2(0, 0), target (-90, 0))

### 2. Visual Differentiation & Persistent Shader
- **Melee Variant**: Default sprite palette.
- **Shooter Variant**: Purple tint shader (`Shaders/purple_tint.gdshader`, `tint_color = #c740fa`, `tint_strength = 0.7`).
  - **Persistent Shader**: The purple tint shader remains persistent until its death. The shader implements `flash_modifier` to handle hit flashes without being replaced by standard flash materials, and persists through its death animation until the node is freed.
- **Laser Projectile**: Uses matching purple tint shader.

### 3. Aerial Movement & Camera Boundaries
- Full 2D aerial motion (gravity is 0 in normal flight).
- Ambient vertical sinusoidal bobbing (`sin(time * 3.0) * 12.0`).
- Upward wander limit: Restricted from wandering above the camera top edge plus safety margin (`camera.get_screen_center_position().y - viewport_height * 0.5 + 24.0`).

### 4. Core Stats & Tunables
- **Max Health**: 40 (2 player hits to kill)
- **Melee Variant**:
  - Attack Damage: 16 (dash attack on frames 4–7)
  - Chase Speed: 55.0 px/s
  - Dash Attack Speed: 140.0 px/s
  - Attack Range: 36.0 px
- **Shooter Variant**:
  - Projectile Damage: 15
  - Standoff Distance: 90.0 px to 150.0 px
  - Projectile Speed: 180.0 px/s
  - Fire Cooldown: 1.8 s

### 5. Projectile Animations & Active HitBox Windows
- **Melee Dash Attack**: Frames 4 to 7 (0-based inclusive) driven by `AnimatedSprite2D.frame_changed`.
- **Laser Projectile Lifecycle (`FlyingEyeProjectile.gd`)**:
  - **States**: `FLYING` (plays looping `"Move"`, flies straight towards player with no gravity or homing), `EXPLODING` (stops movement, deactivates HitBox via `set_deferred`, plays non-looping `"Explosion"`, and frees upon animation finish with a 0.8s failsafe timer).
  - **Spawning**: Spawns strictly at `release_frame` (frame 3 of `"Attack3"`) at `Muzzle.global_position`.
  - **Source Collision Exception**: Projectile invokes `add_collision_exception_with(source)` on spawn to prevent self-collision with the shooter FlyingEye.
  - **Arm Time**: An exported `arm_time = 0.05s` ignores terrain contacts within 24 px of the spawn position during launch. Player hits are always valid.
  - **Dodge Interaction**: When player is dodging with active i-frames (`is_dodge_invincible == true`), the projectile deals no damage, adds a collision exception with the player, and continues traveling through to hit subsequent terrain or expire quietly.
  - **Max Lifetime / Range**: Quietly frees without explosion upon exceeding `max_lifetime` (4.0s) or `max_range` (600px).
  - **Player Death / Mid-Windup Cleanup**: If player dies, active projectiles free quietly. If the eye dies mid-wind-up, the attack is canceled and no projectile is spawned.

### 6. Combat Effects & Drops
- **Blood**: Spawns Blood.tscn via CombatEffects.spawn_blood
- **Flash**: CombatEffects.blink_sprite (0.3 s)
- **Heal on Death**: 5 HP across 5 heal orbs (1 HP each) via `CombatEffects.spawn_heal_orbs`.
```

