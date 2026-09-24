extends CanvasLayer

@onready var fps_label: Label = $MarginContainer/VBoxContainer/FPSLabel
@onready var version_label: Label = $MarginContainer/VBoxContainer/VersionLabel
@onready var player_debug_label: Label = $MarginContainer/VBoxContainer/PlayerDebugLabel

var player_ref: Player = null
var _update_timer: float = 0.0
const UPDATE_INTERVAL: float = 0.1 # Throttle telemetry string building to 10 FPS

func _ready() -> void:
	visible = false
	var version_str: String = ProjectSettings.get_setting("application/config/version", "0.1.0")
	version_label.text = "Version: " + version_str

func set_player(player: Player) -> void:
	player_ref = player

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F3:
			visible = not visible
			get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not visible:
		return
		
	_update_timer += delta
	if _update_timer < UPDATE_INTERVAL:
		return
	_update_timer = 0.0
	
	fps_label.text = "FPS: %d" % Engine.get_frames_per_second()
	
	if player_ref and is_instance_valid(player_ref) and player_debug_label:
		var state_str := player_ref.state_machine.get_current_state_name() if player_ref.state_machine else "None"
		var is_invuln := player_ref.invulnerability_component.is_invulnerable() if player_ref.invulnerability_component else false
		var is_parry := player_ref.parry_component.is_parry_active() if player_ref.parry_component else false
		var is_stealth := player_ref.stealth_component.is_crouching if player_ref.stealth_component else false
		var sta_str := "None"
		if player_ref.stamina_component:
			sta_str = "%.0f / %.0f" % [player_ref.stamina_component.current_stamina, player_ref.stamina_component.max_stamina]
			
		var stats_str := "None"
		if player_ref.player_stats:
			var s: PlayerStats = player_ref.player_stats
			stats_str = "Vit:%d End:%d Str:%d Int:%d Dex:%d" % [s.vitality, s.endurance, s.strength, s.intelligence, s.dexterity]
			
		var checkpoint_str := player_ref.active_checkpoint_id if player_ref.active_checkpoint_id != "" else "None"
		
		var target_name := "None"
		if player_ref.target_lock_system and player_ref.target_lock_system.is_locked():
			var t := player_ref.target_lock_system.get_lock_target()
			target_name = String(t.name) if t else "None"
		var anchor_dist := "None"
		if player_ref.grappling_hook:
			# Pass check_los = false for lightweight distance-only telemetry
			var anc := player_ref.grappling_hook.find_nearest_anchor(false)
			if anc:
				anchor_dist = "%.1f px" % player_ref.global_position.distance_to(anc.get_anchor_point())
				
		player_debug_label.text = (
			"State: %s | Vel: (%.0f, %.0f) | Facing: %.0f | Grounded: %s\n" % [
				state_str, player_ref.velocity.x, player_ref.velocity.y, player_ref.facing_direction, player_ref.is_on_floor()
			] +
			"Stamina: %s | Stats: [%s]\n" % [sta_str, stats_str] +
			"Invuln: %s | Parry: %s | Stealth: %s | Checkpoint: %s\n" % [is_invuln, is_parry, is_stealth, checkpoint_str] +
			"Target: %s | Nearest Anchor: %s" % [target_name, anchor_dist]
		)
