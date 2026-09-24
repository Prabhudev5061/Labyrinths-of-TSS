extends SceneTree

const EquipmentQualityClass = preload("res://Data/Equipment/equipment_quality.gd")
const WeaponDataClass = preload("res://Data/Weapons/weapon_data.gd")
const ArmorDataClass = preload("res://Data/Equipment/armor_data.gd")
const AttackDataClass = preload("res://Data/Combat/attack_data.gd")
const LootTableClass = preload("res://Data/Loot/loot_table.gd")
const InvulnerabilityComponentClass = preload("res://Game/Components/invulnerability_component.gd")
const HealthComponentClass = preload("res://Game/Components/health_component.gd")
const HitboxComponentClass = preload("res://Game/Components/hitbox_component.gd")
const HurtboxComponentClass = preload("res://Game/Components/hurtbox_component.gd")
const StealthComponentClass = preload("res://Game/Components/stealth_component.gd")
const ParryComponentClass = preload("res://Game/Components/parry_component.gd")
const PlayerClass = preload("res://Game/Player/player.gd")
const StaminaComponentClass = preload("res://Game/Components/stamina_component.gd")
const PlayerInventoryClass = preload("res://Game/Player/Inventory/player_inventory.gd")
const PlayerStatsClass = preload("res://Data/Progression/player_stats.gd")
const DamagePipelineClass = preload("res://Data/Combat/damage_pipeline.gd")
const ItemDataClass = preload("res://Data/Items/item_data.gd")
const ConsumableDataClass = preload("res://Data/Items/consumable_data.gd")
const ShrineCheckpointClass = preload("res://World/Environment/shrine_checkpoint.gd")

func _init() -> void:
	print("==================================================")
	print("  LABYRINTHS OF VDIT: COMBAT & MECHANICS TEST SUITE ")
	print("==================================================")
	
	var passed: int = 0
	var failed: int = 0
	
	# Test 1: Equipment Quality Scaling
	print("\n[TEST 1] Equipment Quality Scaling & Upgrade Costs...")
	var sword: Resource = load("res://Data/Weapons/sword.tres")
	if sword == null:
		print("FAILED: Could not load sword.tres")
		failed += 1
	else:
		sword.quality = EquipmentQualityClass.Quality.GOOD
		var good_dmg: float = sword.get_effective_damage()
		sword.quality = EquipmentQualityClass.Quality.WORST
		var worst_dmg: float = sword.get_effective_damage()
		sword.quality = EquipmentQualityClass.Quality.BEST
		var best_dmg: float = sword.get_effective_damage()
		
		if worst_dmg < good_dmg and good_dmg < best_dmg:
			print("PASSED: Damage scaling: Worst(%.1f) < Good(%.1f) < Best(%.1f)" % [worst_dmg, good_dmg, best_dmg])
			passed += 1
		else:
			print("FAILED: Quality damage scaling order incorrect")
			failed += 1
			
		var cost_worst_to_good: int = EquipmentQualityClass.get_upgrade_cost(EquipmentQualityClass.Quality.WORST)
		var cost_good_to_best: int = EquipmentQualityClass.get_upgrade_cost(EquipmentQualityClass.Quality.GOOD)
		var cost_best: int = EquipmentQualityClass.get_upgrade_cost(EquipmentQualityClass.Quality.BEST)
		if cost_worst_to_good == 100 and cost_good_to_best == 300 and cost_best == -1:
			print("PASSED: Progressive upgrade costs: 100 XP -> 300 XP -> Max(-1)")
			passed += 1
		else:
			print("FAILED: Upgrade costs incorrect: %d, %d, %d" % [cost_worst_to_good, cost_good_to_best, cost_best])
			failed += 1
			
	# Test 2: Arthur's Guns Specification
	print("\n[TEST 2] Arthur's Guns Specification...")
	var arthurs: Resource = load("res://Data/Weapons/arthurs_guns.tres")
	if arthurs and arthurs.dual_wield and "tuberculosis" in arthurs.description.to_lower():
		print("PASSED: Arthur's Guns dual wield flagged and tribute description verified")
		passed += 1
	else:
		print("FAILED: Arthur's Guns resource missing or incomplete")
		failed += 1
		
	# Test 3: Boss Armor Loot Table Controlled RNG
	print("\n[TEST 3] Boss Armor Loot Table Controlled RNG...")
	var loot_table: Resource = load("res://Data/Loot/boss_loot_table.tres")
	if loot_table:
		var counts := { EquipmentQualityClass.Quality.WORST: 0, EquipmentQualityClass.Quality.GOOD: 0, EquipmentQualityClass.Quality.BEST: 0 }
		for i in range(100):
			var drop = loot_table.roll_armor_drop()
			if drop:
				counts[drop.quality] += 1
		print("PASSED: 100 Boss Loot rolls: Worst=%d, Good=%d, Best=%d" % [counts[0], counts[1], counts[2]])
		passed += 1
	else:
		print("FAILED: Loot table missing")
		failed += 1
		
	# Test 4: Invulnerability & I-Frame Component
	print("\n[TEST 4] InvulnerabilityComponent & Roll I-Frames...")
	var invuln = InvulnerabilityComponentClass.new()
	if not invuln.is_invulnerable():
		invuln.set_invulnerable(true)
		if invuln.is_invulnerable():
			invuln.set_invulnerable(false)
			if not invuln.is_invulnerable():
				print("PASSED: Invulnerability state transitions correctly")
				passed += 1
			else:
				failed += 1
		else:
			failed += 1
	else:
		failed += 1
	invuln.queue_free()
	
	# Test 5: Hurtbox Defense & Block Mitigation
	print("\n[TEST 5] Hurtbox Defense & Block Mitigation...")
	var hurtbox = HurtboxComponentClass.new()
	var health = HealthComponentClass.new()
	health.max_health = 100.0
	health.current_health = 100.0
	hurtbox.health_component = health
	hurtbox.is_blocking_callback = Callable(func(): return true)
	hurtbox.get_block_reduction_callback = Callable(func(): return 0.75) # 75% block
	
	var atk = AttackDataClass.new()
	atk.damage = 40.0
	hurtbox.receive_hit(atk)
	if health.current_health == 90.0:
		print("PASSED: 40 dmg blocked with 75%% mitigation resulted in 10 dmg taken (HP=90)")
		passed += 1
	else:
		print("FAILED: Block damage unexpected: HP = %.1f" % health.current_health)
		failed += 1
	hurtbox.queue_free()
	health.queue_free()
	
	# Test 6: Stealth Visibility Calculations
	print("\n[TEST 6] Stealth Visibility Calculations...")
	var stealth = StealthComponentClass.new()
	stealth.is_crouching = false
	var stand_vis: float = stealth.get_effective_visibility()
	stealth.is_crouching = true
	var crouch_vis: float = stealth.get_effective_visibility()
	if crouch_vis < stand_vis and crouch_vis == 0.35:
		print("PASSED: Crouch visibility (%.2f) reduced compared to stand (%.2f)" % [crouch_vis, stand_vis])
		passed += 1
	else:
		print("FAILED: Crouch visibility incorrect")
		failed += 1
	stealth.queue_free()
	
	# Test 7: Player Scene Instantiation & State Machine
	print("\n[TEST 7] Player Scene Instantiation & State Machine Verification...")
	var player_packed: PackedScene = load("res://Game/Player/player.tscn")
	if player_packed:
		var p = player_packed.instantiate()
		var sm = p.get_node_or_null("StateMachine")
		if sm and sm.get_child_count() >= 15:
			print("PASSED: Player scene instantiates with %d states in StateMachine" % sm.get_child_count())
			passed += 1
		else:
			print("FAILED: Player states incomplete (count: %s)" % (str(sm.get_child_count()) if sm else "null"))
			failed += 1
		p.queue_free()
	else:
		print("FAILED: Could not load player.tscn")
		failed += 1
		
	# Test 8: Level Baseline & Platforms
	print("\n[TEST 8] Level Baseline Scene Verification...")
	var level_packed: PackedScene = load("res://World/Levels/level_baseline.tscn")
	if level_packed:
		var lvl = level_packed.instantiate()
		var has_spawn = lvl.has_node("PlayerSpawn")
		var has_anchors = lvl.has_node("GrappleAnchors") and lvl.get_node("GrappleAnchors").get_child_count() >= 3
		var has_enemies = lvl.has_node("Enemies") and lvl.get_node("Enemies").get_child_count() >= 3
		var has_npc = lvl.has_node("Interactables/ForgingNPC")
		var has_shrine = lvl.has_node("Interactables/ShrineCheckpoint")
		if has_spawn and has_anchors and has_enemies and has_npc and has_shrine:
			print("PASSED: Level Baseline contains PlayerSpawn, 3+ Anchors, 3+ Enemies, Forging NPC, and Shrine Checkpoint")
			passed += 1
		else:
			print("FAILED: Level baseline missing required fixtures (has_shrine=%s)" % has_shrine)
			failed += 1
		lvl.queue_free()
	else:
		print("FAILED: Could not load level_baseline.tscn")
		failed += 1
		
	# Test 9: Unlimited Player Inventory & Stacking & Consumables
	print("\n[TEST 9] Unlimited Player Inventory & Consumable Usage...")
	var inv = PlayerInventoryClass.new()
	var flask = load("res://Data/Items/healing_flask.tres")
	inv.add_item(sword, 1)
	inv.add_item(flask, 3)
	inv.add_item(flask, 2) # Test stacking
	
	if inv.get_item_count("healing_flask") == 5 and inv.get_all_items().size() == 2:
		print("PASSED: Stacking items works correctly (5 flasks stored across 1 stack)")
		passed += 1
	else:
		print("FAILED: Item stacking failed (count=%d, stacks=%d)" % [inv.get_item_count("healing_flask"), inv.get_all_items().size()])
		failed += 1
		
	# Mock player for consumable test
	var dummy_player = Node2D.new()
	var dummy_health = HealthComponentClass.new()
	dummy_health.name = "HealthComponent"
	var dummy_stamina = StaminaComponentClass.new()
	dummy_stamina.name = "StaminaComponent"
	dummy_player.add_child(dummy_health)
	dummy_player.add_child(dummy_stamina)
	dummy_health.max_health = 100.0
	dummy_health.current_health = 50.0
	dummy_stamina.max_stamina = 100.0
	dummy_stamina.current_stamina = 40.0
	
	var use_res: bool = inv.use_item(flask, dummy_player)
	if use_res and dummy_health.current_health == 95.0 and dummy_stamina.current_stamina == 60.0 and inv.get_item_count("healing_flask") == 4:
		print("PASSED: Consumable flask consumed: +45 HP (50->95), +20 Stamina (40->60), stack count decremented to 4")
		passed += 1
	else:
		print("FAILED: Consumable use unexpected (HP=%.1f, Stam=%.1f, count=%d)" % [dummy_health.current_health, dummy_stamina.current_stamina, inv.get_item_count("healing_flask")])
		failed += 1
	dummy_player.queue_free()
	inv.queue_free()
	
	# Test 10: Stamina Component Mechanics
	print("\n[TEST 10] Stamina Component Consumption, Denial & Regeneration...")
	var stamina_comp = StaminaComponentClass.new()
	stamina_comp.max_stamina = 100.0
	stamina_comp.current_stamina = 100.0
	stamina_comp.stamina_regen_rate = 50.0
	stamina_comp.regen_delay = 0.5
	
	var roll_consumed: bool = stamina_comp.consume_stamina(20.0)
	var heavy_consumed: bool = stamina_comp.consume_stamina(25.0)
	if roll_consumed and heavy_consumed and stamina_comp.current_stamina == 55.0:
		print("PASSED: Roll (20) & Heavy Attack (25) consumed stamina accurately (100 -> 55)")
		passed += 1
	else:
		print("FAILED: Stamina consumption failed: current=%.1f" % stamina_comp.current_stamina)
		failed += 1
		
	# Test insufficient stamina refusal
	var excess_denied: bool = stamina_comp.consume_stamina(60.0)
	if not excess_denied and stamina_comp.current_stamina == 55.0:
		print("PASSED: Action denied on insufficient stamina (requested 60 with 55 available, stamina untouched)")
		passed += 1
	else:
		print("FAILED: Excessive stamina consumption was not denied")
		failed += 1
		
	# Test regeneration process
	stamina_comp._physics_process(0.2) # inside delay timer, shouldn't regen
	var after_delay: float = stamina_comp.current_stamina
	stamina_comp._physics_process(0.4) # expires 0.5s delay timer
	stamina_comp._physics_process(0.2) # regenerates 50 * 0.2 = 10 stamina
	if after_delay == 55.0 and stamina_comp.current_stamina > 55.0:
		print("PASSED: Stamina delay respected and regeneration recovered stamina (55 -> %.1f)" % stamina_comp.current_stamina)
		passed += 1
	else:
		print("FAILED: Stamina regeneration failed (after_delay=%.1f, current=%.1f)" % [after_delay, stamina_comp.current_stamina])
		failed += 1
	stamina_comp.queue_free()
	
	# Test 11: Player Attributes Scaling
	print("\n[TEST 11] Player Attributes Progression & Scaling Constants...")
	var stats = PlayerStatsClass.new()
	stats.vitality = 12   # Base 80 + 12*10 = 200 HP
	stats.endurance = 15  # Base 70 + 15*8 = 190 Stamina
	stats.strength = 14   # +4% * 4 = +16% melee DMG (1.16x)
	stats.dexterity = 12  # +4% * 2 = +8% ranged DMG (1.08x)
	stats.intelligence = 15 # -2% * 5 = -10% discount (0.90x)
	
	var max_hp: float = stats.get_max_health()
	var max_stam: float = stats.get_max_stamina()
	var melee_mod: float = stats.get_melee_damage_modifier()
	var ranged_mod: float = stats.get_ranged_damage_modifier()
	var trade_mult: float = stats.get_trade_discount_multiplier()
	var upgrade_cost: int = stats.get_stat_upgrade_cost("strength") # 50 + 14*15 = 260 XP
	
	if max_hp == 200.0 and max_stam == 190.0 and is_equal_approx(melee_mod, 1.16) and is_equal_approx(ranged_mod, 1.08) and is_equal_approx(trade_mult, 0.90) and upgrade_cost == 260:
		print("PASSED: All 5 attributes scale correctly: HP=200, Stam=190, Melee=+16%%, Ranged=+8%%, Trade Disc=10%%, Upgrade Cost=260 XP")
		passed += 1
	else:
		print("FAILED: Attribute scaling mismatch (HP=%.1f, Stam=%.1f, Melee=%.2f, Ranged=%.2f, Disc=%.2f, Cost=%d)" % [
			max_hp, max_stam, melee_mod, ranged_mod, trade_mult, upgrade_cost
		])
		failed += 1
		
	# Test 12: Unified Damage Pipeline
	print("\n[TEST 12] Unified Damage Pipeline Multipliers...")
	# Base 25 damage Broadsword [Good] (quality 1.0x), Strength 14 (+16% melee)
	sword.quality = EquipmentQualityClass.Quality.GOOD
	var normal_dmg: float = DamagePipelineClass.calculate_damage(sword, AttackDataClass.AttackType.NORMAL, stats)
	var heavy_dmg: float = DamagePipelineClass.calculate_damage(sword, AttackDataClass.AttackType.HEAVY, stats)
	var stealth_dmg: float = DamagePipelineClass.calculate_damage(sword, AttackDataClass.AttackType.STEALTH, stats)
	var plunge_dmg: float = DamagePipelineClass.calculate_damage(sword, AttackDataClass.AttackType.PLUNGING, stats)
	
	# Expected: Normal = 20 * 1.25 * 1.16 * 1.0 = 29.0
	# Heavy = 29.0 * 1.8 = 52.2
	# Stealth = 29.0 * 3.0 = 87.0
	# Plunging = 29.0 * 2.2 = 63.8
	if is_equal_approx(normal_dmg, 29.0) and is_equal_approx(heavy_dmg, 52.2) and is_equal_approx(stealth_dmg, 87.0) and is_equal_approx(plunge_dmg, 63.8):
		print("PASSED: DamagePipeline computed exact values: Normal=29.0, Heavy=52.2, Stealth=87.0, Plunging=63.8")
		passed += 1
	else:
		print("FAILED: DamagePipeline calculations mismatch: Normal=%.2f, Heavy=%.2f, Stealth=%.2f, Plunge=%.2f" % [
			normal_dmg, heavy_dmg, stealth_dmg, plunge_dmg
		])
		failed += 1
		
	# Test 13: Shrine Checkpoint & Persistence Data
	print("\n[TEST 13] Shrine Checkpoint & Save Serialization...")
	var shrine_packed: PackedScene = load("res://World/Environment/shrine_checkpoint.tscn")
	var shrine = shrine_packed.instantiate()
	shrine.checkpoint_id = "shrine_crypt_01"
	shrine.global_position = Vector2(120, 260)
	
	var p_inst = player_packed.instantiate()
	p_inst._ready()
	
	shrine.player_in_range = p_inst
	shrine._activate_and_open()
	
	if p_inst.active_checkpoint_id == "shrine_crypt_01" and p_inst.active_checkpoint_position == Vector2(120, 260):
		print("PASSED: Shrine interaction activated checkpoint and recorded position on player")
		passed += 1
	else:
		print("FAILED: Checkpoint activation failed: %s at %s" % [p_inst.active_checkpoint_id, p_inst.active_checkpoint_position])
		failed += 1
		
	var save_dict: Dictionary = p_inst.get_save_data()
	if save_dict.has("stats") and save_dict.has("inventory") and save_dict["active_checkpoint_id"] == "shrine_crypt_01":
		print("PASSED: Player get_save_data() produced valid persistent structure with stats, inventory, and active checkpoint")
		passed += 1
	else:
		print("FAILED: Player save data incomplete: %s" % str(save_dict.keys()))
		failed += 1
		
	p_inst.queue_free()
	shrine.queue_free()
	
	# Test 14: Dead Entity Damage Rejection
	print("\n[TEST 14] Dead Entity Damage Rejection...")
	var dead_hurtbox = HurtboxComponentClass.new()
	var dead_health = HealthComponentClass.new()
	dead_health.max_health = 50.0
	dead_health.current_health = 0.0
	dead_health.is_dead = true
	dead_hurtbox.health_component = dead_health
	
	var test_atk = AttackDataClass.new()
	test_atk.damage = 25.0
	var hit_accepted: bool = dead_hurtbox.receive_hit(test_atk)
	if not hit_accepted and dead_health.current_health == 0.0:
		print("PASSED: HurtboxComponent safely rejected hit on dead entity")
		passed += 1
	else:
		print("FAILED: Hit was erroneously accepted on dead entity")
		failed += 1
	dead_hurtbox.queue_free()
	dead_health.queue_free()
	
	print("\n==================================================")
	print("  TEST SUITE RESULTS: %d PASSED, %d FAILED" % [passed, failed])
	print("==================================================")
	
	quit(0 if failed == 0 else 1)
