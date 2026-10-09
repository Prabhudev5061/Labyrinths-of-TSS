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
- **Node Structure**: [Default: Standard combat structure:
    CharacterBody2D
    ├── AnimatedSprite2D
    ├── CollisionShape2D (body)
    ├── HitBox (Area2D with CollisionShape2D)
    ├── HurtBox (Area2D with CollisionShape2D)
    ├── FrontRay (RayCast2D)
    └── BackRay (RayCast2D)]
- **Base Script / Class**: [Default: Extends CharacterBody2D standalone, matches existing project architecture]

### 2. Animations & SpriteFrames
- **SpriteFrames Resource Path / Folder**: [Default: Assets/Enemies/<EnemyName>/]
- **Available Animations**:
  - Idle: [Default: Loop = Yes, FPS = 8.0]
  - Walk / Run: [Default: Loop = Yes, FPS = 8.0]
  - Hit: [Default: Loop = No, FPS = 8.0. If no Hit animation exists, enemy will stun/blink/bleed without playing one]
  - Death: [Default: Loop = No, FPS = 8.0. Queue_free on animation finish]
  - Attacks (List each):
    - [e.g. Attack: Loop = No, Frame Count = 8]
    - [e.g. Attack2: Loop = No, Frame Count = 8]
- **Missing Animation Handling**: [Default: If Hit is missing, flash white + knockback without playing anim; if Death is missing, queue_free immediately on zero health]

### 3. Core Stats & Tunables
- **Max Health**: [Default: 40]
- **Move / Chase Speed**: [Default: 60.0 px/s]
- **Gravity**: [Default: 900.0 px/s²]
- **Attack Damage**: [Default: 15]
- **Knockback Force (when hit by player)**: [Default: 140.0]
- **Hit Stun Duration (interruption on hit)**: [Default: 0.28 s]
- **Attack Cooldown**: [Default: 1.0 s]
- **Enemy Invincibility Window**: [Default: None (0.0 s, enemy can be combo'd)]

### 4. Detection & Awareness
- **Detection Method**: [Default: RayCast2D front + back (RayCast2D / Distance Radius / Area2D)]
  - If RayCast2D:
    - **Front Detection Range**: [Default: 250.0 px]
    - **Back Detection Range**: [Default: 100.0 px]
    - **Ray Y-Offset (torso height)**: [Default: Vector2(0, 5)]
  - If Distance Radius:
    - **Detection Radius**: [Default: 200.0 px]
- **Lose Target / Memory Time**: [Default: 1.5 s (continues chase in last direction before returning to idle)]
- **Patrol Behavior**: [Default: None (idle when no player in sight); specify waypoint/ping-pong/turn-at-ledge if desired]
- **Line-of-Sight Occlusion**: [Default: Yes (solid terrain on Layer 1 blocks detection)]

### 5. Attacks & Active HitBox Windows
- **Attack Range (distance to trigger attack)**: [Default: 38.0 px]
- **Attack Type**: [Default: Melee single-hit swing (Melee / Ranged Projectile / Touch / JumpPad)]
- **Active HitBox Frame Windows (0-based inclusive: start_frame to end_frame)**:
  - Attack: [Default: (4, 7)]
  - Attack2: [Default: (4, 7)]
  - Attack3: [Default: (3, 5)]
  - [Specify any custom windows for new attack animations]
- **Attack Interruption**: [Default: Taking damage immediately cancels active attack and disables HitBox]
- **Hit Frequency Per Swing**: [Default: Strictly 1 hit per swing (disables on hit until next swing)]

### 6. Collision Layers & Masks
- **Body (CharacterBody2D)**:
  - Collision Layer: [Default: 1 (World / Bodies)]
  - Collision Mask: [Default: 1 (Terrain & Solids)]
- **HitBox (Area2D)**:
  - Collision Layer: [Default: 2 (HitBoxes)]
  - Collision Mask: [Default: 0 (HitBox is detected by HurtBoxes)]
- **HurtBox (Area2D)**:
  - Collision Layer: [Default: 0]
  - Collision Mask: [Default: 2 (Detects HitBoxes)]
- **Detection Rays (FrontRay / BackRay)**:
  - Collision Mask: [Default: 1 (Terrain + Player CharacterBody2D on Layer 1, self excluded)]

### 7. Combat Effects & Audio/Visual Feedback
- **Blood Particles on Hit**: [Default: Enabled (spawns Blood.tscn via CombatEffects.spawn_blood)]
- **Sprite White Flash Blink**: [Default: Enabled (CombatEffects.blink_sprite, duration 0.3s)]
- **Camera Shake**: [Default: Disabled for enemy taking hits; only player hits shake camera]
- **Death Behavior**: [Default: Plays Death animation, disables colliders immediately, frees node on anim finish]
- **Item Drops / XP**: [Default: None]

### 8. Grapple Interaction & Groups
- **Group Names**: [Default: "enemy"]
- **Grappleable with Hook**: [Default: Yes (grapple targets group "enemy" and "grapple_block")]
- **Grapple Launch Behavior**: [Default: Pulls player toward enemy position, or launches player]

### 9. Special Mechanics / Variations
- **Unique Traits**: [Default: Standard ground melee chaser]
  - [Examples: flying enemy (gravity = 0), jump pad bounce (JumpPadEnemy), ranged shooter, explosive on death, shield block]
```

---

## Completed Example: Skeleton Enemy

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
    └── BackRay (RayCast2D, pos Vector2(0, 5), target (-100, 0))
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
- **Missing Animation Handling**: All core animations exist for Skeleton.

### 3. Core Stats & Tunables
- **Max Health**: 40
- **Move / Chase Speed**: 60.0 px/s
- **Gravity**: 900.0 px/s²
- **Attack Damage**: 15
- **Knockback Force (when hit by player)**: 140.0
- **Hit Stun Duration (interruption on hit)**: 0.28 s
- **Attack Cooldown**: 1.0 s
- **Enemy Invincibility Window**: None (0.0 s)

### 4. Detection & Awareness
- **Detection Method**: RayCast2D (FrontRay + BackRay)
  - **Front Detection Range**: 250.0 px (points forward, flips with facing)
  - **Back Detection Range**: 100.0 px (points backward, turns around immediately on detection)
  - **Ray Y-Offset (torso height)**: Vector2(0, 5)
- **Lose Target / Memory Time**: 1.5 s
- **Patrol Behavior**: None (stands idle until player detected)
- **Line-of-Sight Occlusion**: Yes (Layer 1 world terrain blocks rays)

### 5. Attacks & Active HitBox Windows
- **Attack Range**: 38.0 px
- **Attack Type**: Melee slash with 3 random variations (Attack, Attack2, Attack3)
- **Active HitBox Frame Windows (0-based inclusive: start_frame to end_frame)**:
  - Attack: Vector2i(4, 7)
  - Attack2: Vector2i(4, 7)
  - Attack3: Vector2i(3, 5)
- **Attack Interruption**: Yes (taking damage or dying immediately cancels attack and disables HitBox)
- **Hit Frequency Per Swing**: Strictly 1 hit per swing (tracked via _has_hit_current_swing and hit_landed signal)

### 6. Collision Layers & Masks
- **Body (CharacterBody2D)**: Layer 1, Mask 1
- **HitBox (Area2D)**: Layer 2, Mask 0
- **HurtBox (Area2D)**: Layer 0, Mask 2
- **Detection Rays (FrontRay / BackRay)**: Mask 1 (TileMap terrain and Player CharacterBody2D)

### 7. Combat Effects & Audio/Visual Feedback
- **Blood Particles on Hit**: Yes (spawns Blood.tscn at hit_pos facing away from attacker)
- **Sprite White Flash Blink**: Yes (CombatEffects.blink_sprite with hit_flash shader, 3-pulse 0.3s)
- **Camera Shake**: No (reserved for player taking hits)
- **Death Behavior**: Plays Death animation, disables collision immediately, frees on finish
- **Item Drops / XP**: None

### 8. Grapple Interaction & Groups
- **Group Names**: ["enemy"]
- **Grappleable with Hook**: Yes
- **Grapple Launch Behavior**: Normal grapple target; pulls player toward skeleton

### 9. Special Mechanics / Variations
- **Unique Traits**: Turns around instantly when player steps into back ray (100 px). Directional flipping mirrors body, HurtBox, HitBox, and both detection rays across the X-axis.
```
