class_name BossModifier
extends Resource

enum ModifierType {
	ATTACK,
	HEALTH,
	RESISTANCE,
	RANGE,
	MOVEMENT_SPEED,
}

@export var type: ModifierType = ModifierType.ATTACK
@export var magnitude: float = 0.10 # +0.10 for +10%, -0.10 for -10%
@export var is_buff: bool = true
@export var source: String = "The Veiled Seer"
@export var scope: String = "CURRENT_LEVEL_BOSS"

static func create(mod_type: ModifierType, positive: bool, src: String = "The Veiled Seer") -> BossModifier:
	var mod := BossModifier.new()
	mod.type = mod_type
	mod.is_buff = positive
	mod.magnitude = 0.10 if positive else -0.10
	mod.source = src
	mod.scope = "CURRENT_LEVEL_BOSS"
	return mod

func get_type_name() -> String:
	match type:
		ModifierType.ATTACK: return "Attack"
		ModifierType.HEALTH: return "Health"
		ModifierType.RESISTANCE: return "Resistance"
		ModifierType.RANGE: return "Range"
		ModifierType.MOVEMENT_SPEED: return "Movement Speed"
		_: return "Unknown"

func get_formatted_text() -> String:
	var sign_str := "+" if magnitude >= 0 else ""
	var pct := int(round(magnitude * 100))
	return "%s%d%% %s" % [sign_str, pct, get_type_name()]

func get_description() -> String:
	var sign_str := "+" if magnitude >= 0 else ""
	var pct := int(round(magnitude * 100))
	var desc := ""
	match type:
		ModifierType.ATTACK:
			desc = "%s%d%% Attack Damage against level bosses." % [sign_str, pct]
		ModifierType.HEALTH:
			desc = "%s%d%% Temporary Max Health during boss encounter." % [sign_str, pct]
		ModifierType.RESISTANCE:
			desc = "%s%d%% Damage Resistance against boss attacks." % [sign_str, pct]
		ModifierType.RANGE:
			desc = "%s%d%% Attack & Projectile Range during boss encounter." % [sign_str, pct]
		ModifierType.MOVEMENT_SPEED:
			desc = "%s%d%% Movement Speed during boss encounter." % [sign_str, pct]
	return desc
