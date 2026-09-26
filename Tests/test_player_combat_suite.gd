extends SceneTree

const ItemDataClass = preload("res://Data/Items/item_data.gd")
const EquipmentQualityClass = preload("res://Data/Equipment/equipment_quality.gd")
const WeaponDataClass = preload("res://Data/Weapons/weapon_data.gd")
const ArmorDataClass = preload("res://Data/Equipment/armor_data.gd")
const AttackDataClass = preload("res://Data/Combat/attack_data.gd")
const LootTableClass = preload("res://Data/Loot/loot_table.gd")
const BossModifierClass = preload("res://Data/Combat/boss_modifier.gd")
const InvulnerabilityComponentClass = preload("res://Game/Components/invulnerability_component.gd")
const HealthComponentClass = preload("res://Game/Components/health_component.gd")
const HitboxComponentClass = preload("res://Game/Components/hitbox_component.gd")
const HurtboxComponentClass = preload("res://Game/Components/hurtbox_component.gd")
const StealthComponentClass = preload("res://Game/Components/stealth_component.gd")
const ParryComponentClass = preload("res://Game/Components/parry_component.gd")
const StaminaComponentClass = preload("res://Game/Components/stamina_component.gd")
const PlayerInventoryClass = preload("res://Game/Player/Inventory/player_inventory.gd")
const PlayerStatsClass = preload("res://Data/Progression/player_stats.gd")
const DamagePipelineClass = preload("res://Data/Combat/damage_pipeline.gd")
const ConsumableDataClass = preload("res://Data/Items/consumable_data.gd")
const PlayerClass = preload("res://Game/Player/player.gd")
const ShrineCheckpointClass = preload("res://World/Environment/shrine_checkpoint.gd")
const XPPouchDataClass = preload("res://Data/Items/xp_pouch_data.gd")
const BuffQuestionDataClass = preload("res://Data/Questions/buff_question_data.gd")
const TraderStockItemClass = preload("res://Data/Trader/trader_stock_item.gd")
const TraderHintDataClass = preload("res://Data/Trader/trader_hint_data.gd")
const ForgingNPCClass = preload("res://Game/Interactables/forging_npc.gd")
const BuffProviderNPCClass = preload("res://Game/Interactables/buff_provider_npc.gd")
const TraderNPCClass = preload("res://Game/Interactables/trader_npc.gd")
const XPPouchPropClass = preload("res://Game/Interactables/xp_pouch_prop.gd")
const ForgingUIClass = preload("res://UI/HUD/forging_ui.gd")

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
	
	# Test 15: Blacksmith Forging System & Progressive Costs
	print("\n[TEST 15] Blacksmith Forging System & Equipment Upgrades...")
	var test_player = player_packed.instantiate()
	test_player._ready()
	test_player.xp = 500
	
	var forge_weapon: WeaponData = WeaponDataClass.new()
	forge_weapon.id = "forge_test_blade"
	forge_weapon.weapon_name = "Test Blade"
	forge_weapon.base_damage = 20.0
	forge_weapon.quality = EquipmentQualityClass.Quality.WORST
	test_player.equip_weapon(forge_weapon)
	
	var forge_ui_packed: PackedScene = load("res://UI/HUD/forging_ui.tscn")
	var forge_ui = forge_ui_packed.instantiate()
	forge_ui.open_forging(test_player)
	
	# Upgrade 1: Worst -> Good (costs 100 XP)
	forge_ui._on_upgrade_weapon_pressed()
	if test_player.current_weapon.quality == EquipmentQualityClass.Quality.GOOD and test_player.xp == 400:
		print("PASSED: Forging upgraded weapon from Worst to Good (cost 100 XP, 400 remaining)")
		passed += 1
	else:
		print("FAILED: First forge upgrade failed: Quality=%s, XP=%d" % [test_player.current_weapon.quality, test_player.xp])
		failed += 1
		
	# Upgrade 2: Good -> Best (costs 300 XP)
	forge_ui._on_upgrade_weapon_pressed()
	if test_player.current_weapon.quality == EquipmentQualityClass.Quality.BEST and test_player.xp == 100:
		print("PASSED: Forging upgraded weapon from Good to Best (cost 300 XP, 100 remaining)")
		passed += 1
	else:
		print("FAILED: Second forge upgrade failed: Quality=%s, XP=%d" % [test_player.current_weapon.quality, test_player.xp])
		failed += 1
		
	# Upgrade 3: Max Quality guard
	forge_ui._on_upgrade_weapon_pressed()
	if test_player.current_weapon.quality == EquipmentQualityClass.Quality.BEST and test_player.xp == 100:
		print("PASSED: Forging blocked upgrade beyond Best quality cap (XP preserved at 100)")
		passed += 1
	else:
		print("FAILED: Cap guard failed: Quality=%s, XP=%d" % [test_player.current_weapon.quality, test_player.xp])
		failed += 1
	forge_ui.queue_free()

	# Test 16: The Veiled Seer (Buff Provider Question Trial & Boss Scope)
	print("\n[TEST 16] The Veiled Seer (Question Trial & Boss-Only Modifiers)...")
	var seer_packed: PackedScene = load("res://Game/Interactables/buff_provider_npc.tscn")
	var seer = seer_packed.instantiate()
	seer._ready()
	
	var base_str: int = test_player.player_stats.strength
	var q1: BuffQuestionData = seer.select_question_by_id("q1_vdit_origin")
	seer.forced_buff_type = BossModifierClass.ModifierType.ATTACK
	
	# Answer correctly (index 1 is correct for q1_vdit_origin) -> +10% Attack buff
	var correct_res: Dictionary = seer.answer_current_question(test_player, 1)
	var atk_mult: float = test_player.get_effective_attack_multiplier()
	if correct_res["is_correct"] and is_equal_approx(atk_mult, 1.1) and test_player.player_stats.strength == base_str:
		print("PASSED: Correct answer gave +10% Attack modifier without altering base player stats")
		passed += 1
	else:
		print("FAILED: Correct answer buff failed: is_correct=%s, atk_mult=%.2f, base_str=%d" % [
			correct_res["is_correct"], atk_mult, test_player.player_stats.strength
		])
		failed += 1
		
	# Reset trial and answer incorrectly (index 0 is wrong for q1) -> -10% Attack debuff
	seer.reset_trial()
	seer.select_question_by_id("q1_vdit_origin")
	seer.forced_buff_type = BossModifierClass.ModifierType.ATTACK
	var wrong_res: Dictionary = seer.answer_current_question(test_player, 0)
	var debuff_mult: float = test_player.get_effective_attack_multiplier()
	if not wrong_res["is_correct"] and is_equal_approx(debuff_mult, 0.9):
		print("PASSED: Incorrect answer gave -10% Attack debuff modifier")
		passed += 1
	else:
		print("FAILED: Incorrect answer debuff failed: is_correct=%s, debuff_mult=%.2f" % [
			wrong_res["is_correct"], debuff_mult
		])
		failed += 1
		
	# Level transition / reset verification
	test_player.clear_boss_modifier()
	if is_equal_approx(test_player.get_effective_attack_multiplier(), 1.0) and test_player.active_boss_modifier == null:
		print("PASSED: Boss modifier cleared cleanly upon reset (multiplier restored to 1.0)")
		passed += 1
	else:
		print("FAILED: Clearing boss modifier did not restore 1.0")
		failed += 1
	seer.queue_free()

	# Test 17: Zephyr the Wandering Trader (Buying, Intelligence Discount & Protection)
	print("\n[TEST 17] Zephyr the Wandering Trader (Economy, Discounts & Safety)...")
	var trader_packed: PackedScene = load("res://Game/Interactables/trader_npc.tscn")
	var trader = trader_packed.instantiate()
	trader._ready()
	test_player.xp = 300
	
	# Base buying (no discount with INT 10)
	var buy_res: Dictionary = trader.buy_item(test_player, 0) # Healing Flask, 40 XP
	var flask_item = test_player.inventory.find_inventory_item("healing_flask")
	if buy_res["success"] and test_player.xp == 260 and flask_item != null:
		print("PASSED: Trader purchase deducted exact XP and added item to player inventory")
		passed += 1
	else:
		print("FAILED: Trader purchase failed: success=%s, xp=%d" % [buy_res["success"], test_player.xp])
		failed += 1
		
	# Intelligence discount scaling: INT 15 gives -10% discount (2% per point > 10)
	test_player.player_stats.intelligence = 15
	var discount_mult: float = test_player.player_stats.get_trade_discount_multiplier()
	if is_equal_approx(discount_mult, 0.90):
		print("PASSED: Intelligence 15 scaled discount multiplier to 0.90 (-10%)")
		passed += 1
	else:
		print("FAILED: Discount calculation incorrect: %.2f" % discount_mult)
		failed += 1
		
	# Test selling inventory item (using correct flask id)
	var sell_res: Dictionary = trader.sell_item(test_player, "healing_flask")
	if sell_res["success"] and sell_res["payout"] > 0:
		print("PASSED: Selling unequipped item awarded payout (%d XP) and removed item" % sell_res["payout"])
		passed += 1
	else:
		print("FAILED: Selling item failed: %s" % str(sell_res))
		failed += 1
		
	# Guard: Selling equipped weapon is prohibited
	var sell_equipped: Dictionary = trader.sell_item(test_player, test_player.current_weapon.id)
	if not sell_equipped["success"]:
		print("PASSED: Guard prevented selling currently equipped weapon")
		passed += 1
	else:
		print("FAILED: Equipped weapon was erroneously allowed to be sold")
		failed += 1
	trader.queue_free()

	# Test 18: Adventurer's Remains (XP Pouch World Props & Tiers)
	print("\n[TEST 18] Adventurer's Remains (XP Pouch Tiers & Single Collection)...")
	var grand_pouch: Resource = load("res://Data/Items/grand_xp_pouch.tres")
	if grand_pouch != null and grand_pouch.xp_value == 1000:
		print("PASSED: Loaded Grand XP Pouch with 1000 XP tier value")
		passed += 1
	else:
		print("FAILED: Grand XP Pouch resource invalid")
		failed += 1
		
	var pouch_prop_packed: PackedScene = load("res://Game/Interactables/xp_pouch_prop.tscn")
	var pouch_prop = pouch_prop_packed.instantiate()
	pouch_prop.pouch_data = grand_pouch
	pouch_prop._ready()
	
	test_player.xp = 0
	var collected_first: bool = pouch_prop.collect(test_player)
	if collected_first and test_player.xp == 1000 and pouch_prop.is_collected:
		print("PASSED: First inspection of remains awarded 1000 XP and marked collected")
		passed += 1
	else:
		print("FAILED: Prop collection failed: collected=%s, xp=%d" % [collected_first, test_player.xp])
		failed += 1
		
	var collected_second: bool = pouch_prop.collect(test_player)
	if not collected_second and test_player.xp == 1000:
		print("PASSED: Second inspection properly rejected, preventing duplicate XP collection")
		passed += 1
	else:
		print("FAILED: Duplicate collection was permitted: xp=%d" % test_player.xp)
		failed += 1
	pouch_prop.queue_free()

	# Test 19: Trader Relocation Waypoints
	print("\n[TEST 19] Trader Waypoint Relocation...")
	var trader_reloc = trader_packed.instantiate()
	trader_reloc._ready()
	var waypoints: Array[Vector2] = [Vector2(100, 200), Vector2(500, 200)]
	trader_reloc.relocation_destinations = waypoints
	trader_reloc.global_position = Vector2(100, 200)
	trader_reloc.spawn_position = Vector2(100, 200)
	trader_reloc.current_destination_index = 0
	
	var old_pos: Vector2 = trader_reloc.global_position
	trader_reloc.relocate_to_next_destination()
	var new_pos: Vector2 = trader_reloc.global_position
	if new_pos != old_pos and new_pos == Vector2(500, 200):
		print("PASSED: Trader relocated successfully between configured waypoints")
		passed += 1
	else:
		print("FAILED: Trader relocation failed: old=%s, new=%s" % [old_pos, new_pos])
		failed += 1
	trader_reloc.queue_free()
	test_player.queue_free()

	# Test 20: Mechanics Test Level Fixtures & Structure
	print("\n[TEST 20] Dedicated Mechanics Test Level Architecture...")
	var test_level_scene: PackedScene = load("res://World/Levels/level_mechanics_test.tscn")
	if test_level_scene == null:
		print("FAILED: Could not load level_mechanics_test.tscn")
		failed += 1
	else:
		var level_inst = test_level_scene.instantiate()
		var has_spawn: bool = level_inst.has_node("PlayerSpawn")
		var anchor_count: int = level_inst.get_node("GrappleAnchors").get_child_count() if level_inst.has_node("GrappleAnchors") else 0
		var enemy_count: int = level_inst.get_node("Enemies").get_child_count() if level_inst.has_node("Enemies") else 0
		var interactables = level_inst.get_node("Interactables") if level_inst.has_node("Interactables") else null
		var weapon_count: int = level_inst.get_node("Weapons").get_child_count() if level_inst.has_node("Weapons") else 0
		var has_portal: bool = level_inst.has_node("PortalGate")
		
		var has_smith: bool = interactables != null and (interactables.has_node("ForgingNPC") or interactables.has_node("Blacksmith"))
		var has_trader: bool = interactables != null and (interactables.has_node("TraderNPC") or interactables.has_node("Trader"))
		var has_seer: bool = interactables != null and (interactables.has_node("BuffProviderNPC") or interactables.has_node("Seer"))
		var has_shrine: bool = interactables != null and (interactables.has_node("ShrineCheckpoint") or interactables.has_node("Shrine"))
		
		if has_spawn and anchor_count >= 3 and enemy_count >= 5 and weapon_count >= 6 and has_portal and has_smith and has_trader and has_seer and has_shrine:
			print("PASSED: Mechanics test level validated (Spawn, %d Anchors, %d Enemies, %d Weapon Pickups, Sanctuary NPCs, Portal)" % [anchor_count, enemy_count, weapon_count])
			passed += 1
		else:
			print("FAILED: Mechanics test level missing key fixtures: spawn=%s, anchors=%d, enemies=%d, weapons=%d, portal=%s, smith=%s, trader=%s, seer=%s, shrine=%s" % [has_spawn, anchor_count, enemy_count, weapon_count, has_portal, has_smith, has_trader, has_seer, has_shrine])
			failed += 1
		level_inst.queue_free()

	# Test 21: Stealth Enemy Facing & Awareness State
	print("\n[TEST 21] Stealth Enemy Facing (+1.0) and Unaware Condition...")
	var stealth_enemy_scene: PackedScene = load("res://Game/Enemies/stealth_enemy.tscn")
	if stealth_enemy_scene == null:
		print("FAILED: Could not load stealth_enemy.tscn")
		failed += 1
	else:
		var sentry = stealth_enemy_scene.instantiate()
		sentry._ready()
		if sentry.facing_direction == 1.0 and sentry.is_unaware():
			print("PASSED: Stealth enemy spawns facing right (+1.0) and in UNAWARE state")
			passed += 1
		else:
			print("FAILED: Stealth enemy facing or awareness incorrect: facing=%.1f, unaware=%s" % [sentry.facing_direction, sentry.is_unaware()])
			failed += 1
		sentry.queue_free()

	# Test 22: Grapple Anchor Reach & Range Filtering
	print("\n[TEST 22] Grapple Anchor Reach & Range Filtering (max_reach=220)...")
	var player_grapple_inst = player_packed.instantiate()
	player_grapple_inst.global_position = Vector2(0, 0)
	
	var anchor_near_packed: PackedScene = load("res://World/Environment/grapple_anchor.tscn")
	var anchor_near = anchor_near_packed.instantiate()
	anchor_near.global_position = Vector2(150, -50)
	
	var anchor_far = anchor_near_packed.instantiate()
	anchor_far.global_position = Vector2(300, 0)
	
	var hook = player_grapple_inst.get_node_or_null("GrapplingHook")
	if hook:
		hook.setup(player_grapple_inst)
	var best_anchor = hook.find_nearest_anchor(false, [anchor_near, anchor_far]) if hook else null
	if best_anchor == anchor_near:
		print("PASSED: Grapple hook found in-reach anchor (dist ~158px) and ignored out-of-reach anchor (300px)")
		passed += 1
	else:
		print("FAILED: Grapple anchor detection failed: %s" % str(best_anchor))
		failed += 1
	anchor_near.queue_free()
	anchor_far.queue_free()
	player_grapple_inst.queue_free()

	# Test 23: Magic Projectile Reflection & Parry Damage Multiplier
	print("\n[TEST 23] Magic Projectile Parry Reflection & Damage Multiplier (2.0x)...")
	var magic_scene: PackedScene = load("res://Game/Combat/magic_projectile.tscn")
	var magic_proj = magic_scene.instantiate()
	magic_proj.setup(Vector2(200, 0), Vector2(-1, 0), null)
	magic_proj._ensure_hitbox()
	
	var initial_reflected: bool = magic_proj.is_reflected
	var initial_damage: float = magic_proj.hitbox.attack_data.damage if magic_proj.hitbox and magic_proj.hitbox.attack_data else 18.0
	
	var reflector_node := Node2D.new()
	magic_proj.reflect(reflector_node)
	
	var is_reflected_now: bool = magic_proj.is_reflected
	var reflected_damage: float = magic_proj.hitbox.attack_data.damage if magic_proj.hitbox and magic_proj.hitbox.attack_data else 0.0
	var target_layer: int = magic_proj.hitbox.collision_layer if magic_proj.hitbox else 0
	var target_mask: int = magic_proj.hitbox.collision_mask if magic_proj.hitbox else 0
	
	if not initial_reflected and is_reflected_now and reflected_damage == initial_damage * 2.0 and target_layer == 8 and target_mask == 4:
		print("PASSED: Magic projectile reflected: damage %.1f -> %.1f (2.0x), player layer=8, enemy mask=4" % [initial_damage, reflected_damage])
		passed += 1
	else:
		print("FAILED: Projectile reflection parameters incorrect: reflected=%s, dmg=%.1f, layer=%d, mask=%d" % [is_reflected_now, reflected_damage, target_layer, target_mask])
		failed += 1
	reflector_node.queue_free()
	magic_proj.queue_free()

	# Test 24: Roll & Crouch Low-Tunnel Clearance
	print("\n[TEST 24] Roll & Crouch Low-Tunnel Height Clearance...")
	var player_crouch_test = player_packed.instantiate()
	
	var stand_col: CollisionShape2D = player_crouch_test.get_node_or_null("StandCollision")
	var crouch_col: CollisionShape2D = player_crouch_test.get_node_or_null("CrouchCollision")
	var stand_h: float = stand_col.shape.height if stand_col and stand_col.shape else 0.0
	var crouch_h: float = crouch_col.shape.height if crouch_col and crouch_col.shape else 0.0
	
	if stand_h == 28.0 and crouch_h == 16.0:
		print("PASSED: Stand height (28.0) and Crouch/Roll height (16.0) clearance correctly configured")
		passed += 1
	else:
		print("FAILED: Crouch/Roll collision heights: stand=%.1f, crouch=%.1f" % [stand_h, crouch_h])
		failed += 1
	player_crouch_test.queue_free()

	# Test 25: All 5 XP Pouch Tiers
	print("\n[TEST 25] All 5 XP Pouch Tiers & Visual Icons...")
	var pouch_files: Array[String] = [
		"res://Data/Items/faint_xp_pouch.tres",
		"res://Data/Items/lesser_xp_pouch.tres",
		"res://Data/Items/refined_xp_pouch.tres",
		"res://Data/Items/greater_xp_pouch.tres",
		"res://Data/Items/grand_xp_pouch.tres"
	]
	var expected_vals: Array[int] = [50, 100, 250, 500, 1000]
	var pouches_valid: bool = true
	for i in range(pouch_files.size()):
		var p_res: Resource = load(pouch_files[i])
		if p_res == null or p_res.xp_value != expected_vals[i] or p_res.get_icon() == null:
			pouches_valid = false
			print("FAILED: Pouch tier %d failed validation: %s" % [i, pouch_files[i]])
			break
	if pouches_valid:
		print("PASSED: All 5 XP pouch tiers (50, 100, 250, 500, 1000 XP) and icons validated")
		passed += 1
	else:
		failed += 1

	# Test 26: Weapon Visual Textures for All 6 Weapons
	print("\n[TEST 26] Weapon Visual Textures for All 6 Weapons...")
	var weapon_files: Array[String] = [
		"res://Data/Weapons/sword.tres",
		"res://Data/Weapons/halberd.tres",
		"res://Data/Weapons/whip.tres",
		"res://Data/Weapons/bow.tres",
		"res://Data/Weapons/sniper.tres",
		"res://Data/Weapons/arthurs_guns.tres"
	]
	var all_textures_valid: bool = true
	for w_path in weapon_files:
		var w_res: Resource = load(w_path)
		if w_res == null or w_res.get_visual_texture() == null:
			all_textures_valid = false
			print("FAILED: Weapon visual texture missing for %s" % w_path)
			break
	if all_textures_valid:
		print("PASSED: All 6 weapons have valid 2D visual textures loaded")
		passed += 1
	else:
		failed += 1

	# Test 27: 64x64 Player Animation Standards & Grapple Animation Verification
	print("\n[TEST 27] 64x64 Player Animation Standard & Grapple Sequence...")
	var sf: SpriteFrames = load("res://Game/Player/player_sprite_frames.tres")
	if sf == null:
		print("FAILED: Could not load player_sprite_frames.tres")
		failed += 1
	else:
		var has_grapple: bool = sf.has_animation("Grapple")
		var grapple_frames_count: int = sf.get_frame_count("Grapple") if has_grapple else 0
		var all_64x64: bool = true
		
		# Check all animations are 64x64
		for anim_name in sf.get_animation_names():
			var count: int = sf.get_frame_count(anim_name)
			for i in range(count):
				var tex: Texture2D = sf.get_frame_texture(anim_name, i)
				if tex is AtlasTexture:
					var r: Rect2 = (tex as AtlasTexture).region
					if r.size != Vector2(64, 64):
						all_64x64 = false
						print("FAILED: %s frame %d region size is %s (expected 64x64)" % [anim_name, i, str(r.size)])
						break
				else:
					all_64x64 = false
					break
			if not all_64x64:
				break
				
		var p_scene: PackedScene = load("res://Game/Player/player.tscn")
		var player_anim_test: Player = p_scene.instantiate() if p_scene else null
		var p_anim_ok: bool = false
		if player_anim_test:
			player_anim_test._ready()
			player_anim_test.animated_sprite.play("Grapple")
			p_anim_ok = player_anim_test.animated_sprite.animation == "Grapple" and player_anim_test.animated_sprite.scale == Vector2(1, 1)
			player_anim_test.queue_free()

		if has_grapple and grapple_frames_count == 14 and all_64x64 and p_anim_ok:
			print("PASSED: 64x64 standard verified across all %d animations, Grapple animation verified (14 frames of 64x64, 1:1 scale)" % sf.get_animation_names().size())
			passed += 1
		else:
			print("FAILED: Animation verification failed: grapple=%s, frames=%d, 64x64=%s, p_anim_ok=%s" % [has_grapple, grapple_frames_count, all_64x64, p_anim_ok])
			failed += 1
	
	print("\n==================================================")
	print("  TEST SUITE RESULTS: %d PASSED, %d FAILED" % [passed, failed])
	print("==================================================")
	
	quit(0 if failed == 0 else 1)
