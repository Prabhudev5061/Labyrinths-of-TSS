# Labyrinths of VDIT — Game Design Baseline

## 1. Project Overview

- **Title**: Labyrinths of VDIT
- **Genre**: 2D Side-Scrolling Action Platformer
- **Perspective**: 2D Side View
- **Core Focus**: Action-oriented platforming, tight movement, deliberate timing, and tactical encounters.

---

## 2. Difficulty & Player Mastery Philosophy

The design philosophy prioritizes player skill, observation, and earned accomplishment:

```text
Easy to understand
        ↓
Difficult to master
        ↓
Mistakes have consequences
        ↓
Failure provides information
        ↓
Practice improves the player
        ↓
Mastery feels rewarding
```

### Key Pillars:
1. **Challenging but Fair**: The game avoids arbitrary or cheap hazards. Every death or failed encounter should clearly teach the player something about timing, positioning, or attack patterns.
2. **Observation & Pattern Recognition**: Enemies and bosses telegraph attacks with readable tells. Success stems from studying patterns rather than relying purely on frantic reflexes.
3. **Deliberate Movement**: Commitments to jumps, attacks, and evasive actions carry weight and recovery frames, discouraging reckless button-mashing.
4. **Rewarding Mastery**: Overcoming difficult platforming sections and formidable bosses provides genuine satisfaction through earned competence.

*Design Reference Note*: Challenge and mastery curves draw inspiration from respected high-difficulty benchmarks such as *Hollow Knight* and *Dark Souls* purely as design-philosophy references. *Labyrinths of VDIT* develops its own completely original world, characters, lore, art, and mechanics with zero copied elements.

---

## 3. Art & Visual Presentation Direction

- **Stylized 2D Presentation**: Clean, readable silhouettes for fast-paced gameplay.
- **Support for Multi-Layered Visuals**:
  - Distinct foreground collision tilesets.
  - Parallax background depth.
  - 2D lighting and subtle particle ambience.
  - High-clarity animation states that distinctly communicate windup, active hitboxes, and recovery.

---

## 4. Current Phase: Architecture Foundation

This phase establishes solely the architectural skeleton, collision layers, input abstractions, and decoupled coordinator scenes. No gameplay mechanics (combat, jumping physics, AI state trees, level designs) are implemented at this stage, ensuring a clean baseline for future iterations.
