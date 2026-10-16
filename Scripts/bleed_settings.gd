class_name BleedSettings
extends Resource

## Base rate of health drain in HP per second.
@export var base_bleed_rate: float = 2.0

## Minimum HP that bleed will not reduce below (bleed cannot kill).
@export var bleed_floor: int = 1

## Duration (in seconds) bleed is paused immediately after player spawn/respawn.
@export var grace_period_on_spawn: float = 3.0

## Duration (in seconds) bleed is paused after killing an enemy.
@export var kill_grace_duration: float = 2.0

## Additional seconds added to kill grace per successive kill in a chain.
@export var kill_chain_decay_bonus: float = 0.5

## Maximum cap for kill grace duration.
@export var max_kill_grace: float = 6.0

## Master toggle for the bleed survival mechanic.
@export var enabled_by_default: bool = true
