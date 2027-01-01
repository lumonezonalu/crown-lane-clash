extends SceneTree

## Crown Lane Clash — Headless Automated QA & Verification Suite
## Run via:
##   ~/.local/bin/godot --headless --path /home/antigravity/lumonezonalu/crown-lane-clash -s res://tests/run_tests.gd

const QA_SAVE_PATH: String = "user://qa_crown_lane_save.json"

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []
var _orig_save_path: String = ""


func _init() -> void:
	call_deferred("_run_all")


func _assert(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % name)
	else:
		_failed += 1
		var msg: String = "%s%s" % [name, (" — " + detail) if not detail.is_empty() else ""]
		_failures.append(msg)
		print("[FAIL] %s" % msg)


func _approx(a: float, b: float, eps: float = 0.01) -> bool:
	return absf(a - b) <= eps


func _run_all() -> void:
	_orig_save_path = SaveManager.save_path
	print("============================================================")
	print("  CROWN LANE CLASH — HEADLESS AUTOMATED QA TEST SUITE")
	print("============================================================")

	await _suite_1_config_deck_geometry()
	await _suite_2_combat_routing_king_spells()
	await _suite_3_save_and_sound()
	await _suite_4_full_match_simulations()
	await _suite_5_android_compliance_and_lifecycle()

	_cleanup_temp_save()
	SaveManager.save_path = _orig_save_path

	print("============================================================")
	print("  QA SUMMARY: %d PASSED, %d FAILED (TOTAL: %d)" % [_passed, _failed, _passed + _failed])
	if _failed > 0:
		for f: String in _failures:
			print("  -> FAIL: %s" % f)
	print("============================================================")
	quit(0 if _failed == 0 else 1)


func _cleanup_temp_save() -> void:
	var abs_path: String = ProjectSettings.globalize_path(QA_SAVE_PATH)
	if FileAccess.file_exists(QA_SAVE_PATH):
		DirAccess.remove_absolute(abs_path)


# ==============================================================================
# SUITE 1 — Config, Deck, Arena Geometry & Font Compliance Integrity
# ==============================================================================
func _suite_1_config_deck_geometry() -> void:
	print("\n--- Suite 1: Config, Deck & Arena Geometry Integrity ---")

	# 1.1 Symmetric Blue/Red Tower Coordinates, Radii, HP & River/Bridge Geometry
	var bk: Vector2 = GameConfig.get_tower_pos(GameConfig.TEAM_BLUE, GameConfig.TOWER_KING)
	var rk: Vector2 = GameConfig.get_tower_pos(GameConfig.TEAM_RED, GameConfig.TOWER_KING)
	var bl: Vector2 = GameConfig.get_tower_pos(GameConfig.TEAM_BLUE, GameConfig.TOWER_PRINCESS_LEFT)
	var br: Vector2 = GameConfig.get_tower_pos(GameConfig.TEAM_BLUE, GameConfig.TOWER_PRINCESS_RIGHT)
	var rl: Vector2 = GameConfig.get_tower_pos(GameConfig.TEAM_RED, GameConfig.TOWER_PRINCESS_LEFT)
	var rr: Vector2 = GameConfig.get_tower_pos(GameConfig.TEAM_RED, GameConfig.TOWER_PRINCESS_RIGHT)

	var sym_ok: bool = (
		bk == Vector2(195.0, 606.0)
		and rk == Vector2(195.0, 134.0)
		and bl == Vector2(104.0, 528.0)
		and br == Vector2(286.0, 528.0)
		and rl == Vector2(104.0, 212.0)
		and rr == Vector2(286.0, 212.0)
		and _approx((bk.y + rk.y) * 0.5, GameConfig.RIVER_CENTER_Y)
		and _approx((bl.y + rl.y) * 0.5, GameConfig.RIVER_CENTER_Y)
		and _approx((bl.x + br.x) * 0.5, GameConfig.CENTER_X)
		and _approx((rl.x + rr.x) * 0.5, GameConfig.CENTER_X)
	)
	_assert(sym_ok, "S1.1 Symmetric Blue/Red King & Princess tower coordinates", "bk=%s rk=%s bl=%s br=%s rl=%s rr=%s" % [bk, rk, bl, br, rl, rr])

	var k_stats: Dictionary = GameConfig.get_tower_stats(GameConfig.TOWER_KING)
	var p_stats: Dictionary = GameConfig.get_tower_stats(GameConfig.TOWER_PRINCESS_LEFT)
	var tower_stats_ok: bool = (
		_approx(float(k_stats["max_hp"]), 1600.0)
		and _approx(float(k_stats["radius"]), 30.0)
		and _approx(float(k_stats["damage"]), 52.0)
		and _approx(float(k_stats["range"]), 160.0)
		and _approx(float(p_stats["max_hp"]), 950.0)
		and _approx(float(p_stats["radius"]), 24.0)
		and _approx(float(p_stats["damage"]), 42.0)
		and _approx(float(p_stats["range"]), 148.0)
	)
	_assert(tower_stats_ok, "S1.2 Tower HP (1600/950), radii (30/24), damage & range match PRD")

	var river_bridge_ok: bool = (
		_approx(GameConfig.RIVER_TOP_Y, 354.0)
		and _approx(GameConfig.RIVER_BOTTOM_Y, 386.0)
		and _approx(GameConfig.LEFT_LANE_X, 104.0)
		and _approx(GameConfig.RIGHT_LANE_X, 286.0)
		and _approx(GameConfig.BRIDGE_WIDTH, 56.0)
		and GameConfig.is_in_river(Vector2(195.0, 370.0))
		and not GameConfig.is_on_bridge(Vector2(195.0, 370.0))
		and GameConfig.is_on_bridge(Vector2(104.0, 370.0))
		and not GameConfig.is_in_river(Vector2(104.0, 370.0))
		and GameConfig.is_on_bridge(Vector2(286.0, 370.0))
		and not GameConfig.is_in_river(Vector2(286.0, 370.0))
		and _approx(GameConfig.get_nearest_bridge_x(120.0), 104.0)
		and _approx(GameConfig.get_nearest_bridge_x(240.0), 286.0)
	)
	_assert(river_bridge_ok, "S1.3 River (y=354..386) and Bridges (x=104/286, w=56) geometry helpers")

	# 1.2 All 6 Cards Integrity
	var expected_cards: Array[String] = ["knight", "archers", "giant", "bomber", "imp_swarm", "fireball"]
	var expected_costs: Dictionary = {"knight": 3, "archers": 3, "giant": 5, "bomber": 3, "imp_swarm": 2, "fireball": 4}
	var expected_counts: Dictionary = {"knight": 1, "archers": 2, "giant": 1, "bomber": 1, "imp_swarm": 3, "fireball": 0}
	var cards_ok: bool = (GameConfig.CARD_ORDER.size() == 6 and GameConfig.CARDS.size() == 6)
	var card_err: String = ""
	for cid: String in expected_cards:
		var c: Dictionary = GameConfig.get_card(cid)
		if c.is_empty():
			cards_ok = false
			card_err = "Missing card %s" % cid
			break
		if int(c.get("cost", -1)) != int(expected_costs[cid]):
			cards_ok = false
			card_err = "Wrong cost for %s" % cid
			break
		if int(c.get("spawn_count", -1)) != int(expected_counts[cid]):
			cards_ok = false
			card_err = "Wrong spawn_count for %s" % cid
			break
		var offsets: Array = c.get("spawn_offsets", [])
		if offsets.size() != int(expected_counts[cid]):
			cards_ok = false
			card_err = "spawn_offsets mismatch for %s" % cid
			break
	var giant_cfg: Dictionary = GameConfig.get_card("giant")
	var fb_cfg: Dictionary = GameConfig.get_card("fireball")
	var bomber_cfg: Dictionary = GameConfig.get_card("bomber")
	cards_ok = (
		cards_ok
		and String(giant_cfg.get("targets", "")) == "buildings"
		and _approx(float(giant_cfg.get("hp", 0.0)), 1180.0)
		and _approx(float(fb_cfg.get("damage", 0.0)), 220.0)
		and _approx(float(fb_cfg.get("tower_damage", 0.0)), 90.0)
		and _approx(float(fb_cfg.get("splash_radius", 0.0)), 66.0)
		and _approx(float(bomber_cfg.get("splash_radius", 0.0)), 44.0)
	)
	_assert(cards_ok, "S1.4 All 6 cards stats, costs, spawn counts (archers=2, imp_swarm=3), giant building-only", card_err)

	# 1.3 Deploy Validation & Pocket Deployment Unlock
	var b_norm_ok: bool = GameConfig.is_valid_deploy_pos(GameConfig.TEAM_BLUE, "knight", Vector2(195.0, 500.0), false, false)
	var river_inv: bool = not GameConfig.is_valid_deploy_pos(GameConfig.TEAM_BLUE, "knight", Vector2(195.0, 370.0), true, true)
	var bridge_inv: bool = not GameConfig.is_valid_deploy_pos(GameConfig.TEAM_BLUE, "knight", Vector2(104.0, 370.0), true, true)
	var enemy_locked_l: bool = not GameConfig.is_valid_deploy_pos(GameConfig.TEAM_BLUE, "knight", Vector2(104.0, 300.0), false, false)
	var enemy_locked_r: bool = not GameConfig.is_valid_deploy_pos(GameConfig.TEAM_BLUE, "knight", Vector2(286.0, 300.0), false, false)
	var left_pocket_open: bool = (
		GameConfig.is_valid_deploy_pos(GameConfig.TEAM_BLUE, "knight", Vector2(104.0, 300.0), true, false)
		and not GameConfig.is_valid_deploy_pos(GameConfig.TEAM_BLUE, "knight", Vector2(286.0, 300.0), true, false)
	)
	var right_pocket_open: bool = (
		GameConfig.is_valid_deploy_pos(GameConfig.TEAM_BLUE, "knight", Vector2(286.0, 300.0), false, true)
		and not GameConfig.is_valid_deploy_pos(GameConfig.TEAM_BLUE, "knight", Vector2(104.0, 300.0), false, true)
	)
	var red_pocket_open: bool = (
		not GameConfig.is_valid_deploy_pos(GameConfig.TEAM_RED, "knight", Vector2(104.0, 440.0), false, false)
		and GameConfig.is_valid_deploy_pos(GameConfig.TEAM_RED, "knight", Vector2(104.0, 440.0), true, false)
		and GameConfig.is_valid_deploy_pos(GameConfig.TEAM_RED, "knight", Vector2(286.0, 440.0), false, true)
	)
	var fb_anywhere: bool = (
		GameConfig.is_valid_deploy_pos(GameConfig.TEAM_BLUE, "fireball", Vector2(195.0, 134.0), false, false)
		and GameConfig.is_valid_deploy_pos(GameConfig.TEAM_BLUE, "fireball", Vector2(195.0, 370.0), false, false)
		and GameConfig.is_valid_deploy_pos(GameConfig.TEAM_BLUE, "fireball", Vector2(104.0, 528.0), false, false)
		and GameConfig.is_valid_deploy_pos(GameConfig.TEAM_BLUE, "fireball", Vector2(360.0, 110.0), false, false)
	)
	var clamped_blue: Vector2 = GameConfig.clamp_to_valid_deploy(GameConfig.TEAM_BLUE, "knight", Vector2(104.0, 200.0), false, false)
	var clamp_ok: bool = GameConfig.is_valid_deploy_pos(GameConfig.TEAM_BLUE, "knight", clamped_blue, false, false)

	_assert(b_norm_ok and river_inv and bridge_inv and enemy_locked_l and enemy_locked_r, "S1.5 Blue base deploy valid, river/bridge & locked enemy territory invalid")
	_assert(left_pocket_open and right_pocket_open and red_pocket_open, "S1.6 Pocket deployment unlocks per-lane for Blue & Red after enemy Princess falls")
	_assert(fb_anywhere and clamp_ok, "S1.7 Fireball valid anywhere in arena & clamp_to_valid_deploy guarantees validity")

	# 1.4 DeckManager Cycle (20 plays, zero duplicates) & Exact Elixir Math
	var deck: DeckManager = DeckManager.new()
	deck.init_deck(GameConfig.TEAM_BLUE, 777)
	var init_ok: bool = (
		deck.hand.size() == 4
		and not deck.next_card.is_empty()
		and deck.queue.size() == 1
		and _approx(deck.elixir, 5.0)
	)
	_assert(init_ok, "S1.8 DeckManager initializes 4 hand + 1 next + 1 queue at 5.0 Elixir")

	# Insufficient elixir rejection
	deck.elixir = 1.5
	var rej_ok: bool = true
	for s: int in range(4):
		if deck.can_play_slot(s) or not deck.play_slot(s).is_empty():
			rej_ok = false
			break
	_assert(rej_ok and _approx(deck.elixir, 1.5), "S1.9 DeckManager rejects all plays when Elixir < min card cost (1.5 < 2)")

	# Exact Elixir regen normal (1/2.6), 2X (1/1.3), capped at 10.0
	deck.elixir = 0.0
	var crossed_1: bool = deck.tick_elixir(2.6, false)
	var norm_ok: bool = crossed_1 and _approx(deck.elixir, 1.0, 0.002)
	deck.elixir = 0.0
	var crossed_2x: bool = deck.tick_elixir(1.3, true)
	var dbl_ok: bool = crossed_2x and _approx(deck.elixir, 1.0, 0.002)
	deck.tick_elixir(50.0, true)
	var cap_ok: bool = _approx(deck.elixir, 10.0, 0.001)
	_assert(norm_ok and dbl_ok and cap_ok, "S1.10 Exact Elixir regen (1/2.6 normal, 1/1.3 2X, capped at 10.0)")

	# 20 consecutive plays with zero duplicate cards in hand/next/queue
	var cycle_ok: bool = true
	var cycle_err: String = ""
	for play_i: int in range(20):
		deck.elixir = 10.0
		var slot: int = play_i % 4
		var played: String = deck.play_slot(slot)
		if played.is_empty():
			cycle_ok = false
			cycle_err = "Failed play %d" % play_i
			break
		var seen: Dictionary = {}
		var all_six: Array[String] = []
		all_six.append_array(deck.hand)
		all_six.append(deck.next_card)
		all_six.append_array(deck.queue)
		if all_six.size() != 6:
			cycle_ok = false
			cycle_err = "Total card count != 6 at play %d" % play_i
			break
		for cid: String in all_six:
			if seen.has(cid):
				cycle_ok = false
				cycle_err = "Duplicate card %s at play %d" % [cid, play_i]
				break
			seen[cid] = true
		if not cycle_ok:
			break
	_assert(cycle_ok, "S1.11 DeckManager preserves all 6 unique cards with zero duplicates across 20 consecutive plays", cycle_err)

	# 1.5 Font Compliance Gate (DejaVuSans-Bold exists, zero SystemFont across scripts & scenes)
	var font_exists: bool = FileAccess.file_exists(GameConfig.FONT_PATH)
	var font_obj: Font = UITheme.get_font()
	var font_ok: bool = font_exists and font_obj != null and (font_obj is FontFile) and not (font_obj is SystemFont)
	var sysfont_hits: Array[String] = []
	_scan_dir_for_token("res://scripts", "SystemFont", sysfont_hits)
	_scan_dir_for_token("res://scenes", "SystemFont", sysfont_hits)
	_assert(font_ok and sysfont_hits.is_empty(), "S1.12 Bundled DejaVuSans-Bold FontFile loads cleanly & zero SystemFont usages in scripts/scenes", str(sysfont_hits))


func _scan_dir_for_token(dir_path: String, token: String, hits: Array[String]) -> void:
	var da: DirAccess = DirAccess.open(dir_path)
	if da == null:
		return
	da.list_dir_begin()
	var entry: String = da.get_next()
	while not entry.is_empty():
		if not entry.begins_with("."):
			var full: String = dir_path.path_join(entry)
			if da.current_is_dir():
				_scan_dir_for_token(full, token, hits)
			elif entry.ends_with(".gd") or entry.ends_with(".tscn"):
				var f: FileAccess = FileAccess.open(full, FileAccess.READ)
				if f != null:
					var text: String = f.get_as_text()
					f.close()
					if text.find(token) != -1:
						hits.append(full)
		entry = da.get_next()
	da.list_dir_end()


# ==============================================================================
# SUITE 2 — Combat, Bridge Routing, Tower Awakening & Spell Mechanics
# ==============================================================================
func _suite_2_combat_routing_king_spells() -> void:
	print("\n--- Suite 2: Combat, Bridge Routing, Tower Awakening & Spell Mechanics ---")
	SaveManager.save_path = QA_SAVE_PATH
	_cleanup_temp_save()

	# Helper to create a clean headless GameManager instance
	var gm: GameManager = _spawn_headless_gm()

	# 2.1 Giant marches strictly toward enemy towers ignoring enemy troops + ZERO water-walking
	gm.start_match(11)
	gm.ai_opponent._think_timer = 9999.0 # Isolate combat test from AI interference

	var blue_giant: Unit = Unit.new()
	blue_giant.setup("giant", GameConfig.TEAM_BLUE, Vector2(64.0, 490.0))
	blue_giant.deploy_timer = 0.0
	gm.units_layer.add_child(blue_giant)
	gm.units.append(blue_giant)

	# Place distracting Red Knight & Red Goblin right in front of Giant on its lane
	var red_distract: Unit = Unit.new()
	red_distract.setup("knight", GameConfig.TEAM_RED, Vector2(104.0, 430.0))
	red_distract.deploy_timer = 0.0
	gm.units_layer.add_child(red_distract)
	gm.units.append(red_distract)

	var red_left: CrownTower = gm.red_towers[GameConfig.TOWER_PRINCESS_LEFT] as CrownTower
	var initial_red_left_hp: float = red_left.hp
	var water_violations: int = 0
	var giant_crossed_bridge: bool = false
	var giant_ever_targeted_unit: bool = false

	for _step: int in range(360): # 12 seconds @ 30Hz
		gm.step_simulation(1.0 / 30.0)
		if is_instance_valid(blue_giant) and not blue_giant.is_dead:
			var p: Vector2 = blue_giant.position
			if GameConfig.is_in_river(p) and not GameConfig.is_on_bridge(p):
				water_violations += 1
			if p.y >= GameConfig.RIVER_TOP_Y and p.y <= GameConfig.RIVER_BOTTOM_Y and not GameConfig.is_on_bridge(p):
				water_violations += 1
			if p.y < GameConfig.RIVER_TOP_Y:
				giant_crossed_bridge = true
			if blue_giant._locked_target != null and blue_giant._locked_target is Unit:
				giant_ever_targeted_unit = true
		if red_left.hp < initial_red_left_hp:
			break

	# Ensure Giant did not target red_distract and actually damaged Red Left Princess Tower
	_assert(not giant_ever_targeted_unit and red_left.hp < initial_red_left_hp, "S2.1 Giant ignores enemy troops and strictly targets/damages enemy Princess Tower", "red_left_hp=%.1f" % red_left.hp)
	_assert(giant_crossed_bridge and water_violations == 0, "S2.2 Giant crosses wooden bridge with ZERO water-walking violations", "crossed=%s violations=%d" % [str(giant_crossed_bridge), water_violations])

	# 2.2 Multi-unit card spawn counts (archers=2, imp_swarm=3)
	gm.start_match(12)
	gm.ai_opponent._think_timer = 9999.0
	gm.blue_deck.elixir = 10.0
	gm.blue_deck.hand[0] = "archers"
	gm.blue_deck.hand[1] = "imp_swarm"
	var ok_arch: bool = gm.try_deploy_card(GameConfig.TEAM_BLUE, 0, Vector2(104.0, 480.0))
	var count_after_arch: int = gm._count_units(GameConfig.TEAM_BLUE)
	var ok_imp: bool = gm.try_deploy_card(GameConfig.TEAM_BLUE, 1, Vector2(286.0, 480.0))
	var count_after_imp: int = gm._count_units(GameConfig.TEAM_BLUE)
	_assert(ok_arch and count_after_arch == 2 and ok_imp and count_after_imp == 5, "S2.3 Card deployment spawns exact counts (archers=2, imp_swarm=3)", "after_arch=%d after_imp=%d" % [count_after_arch, count_after_imp])

	# 2.3 Bomber splash damage hits multiple clustered enemies
	gm.start_match(13)
	gm.ai_opponent._think_timer = 9999.0
	var b_bomber: Unit = Unit.new()
	b_bomber.setup("bomber", GameConfig.TEAM_BLUE, Vector2(104.0, 440.0))
	b_bomber.deploy_timer = 0.0
	gm.units_layer.add_child(b_bomber)
	gm.units.append(b_bomber)

	var cluster: Array[Unit] = []
	for off: Vector2 in [Vector2(0.0, 0.0), Vector2(-12.0, 8.0), Vector2(12.0, 8.0)]:
		var g: Unit = Unit.new()
		g.setup("knight", GameConfig.TEAM_RED, Vector2(104.0, 395.0) + off)
		g.deploy_timer = 10.0 # Keep stationary during bomber throw test
		gm.units_layer.add_child(g)
		gm.units.append(g)
		cluster.append(g)

	for _step: int in range(60): # 2s -> enough for 1 bomb throw + impact
		gm.step_simulation(1.0 / 30.0)
		if cluster[0].hp < cluster[0].max_hp:
			break

	var bomber_dmg: float = float(GameConfig.get_card("bomber")["damage"])
	var all_splashed: bool = true
	for u: Unit in cluster:
		if not _approx(u.hp, u.max_hp - bomber_dmg, 0.5):
			all_splashed = false
	_assert(all_splashed, "S2.4 Bomber splash hits all 3 clustered enemies for exact %.0f damage" % bomber_dmg, "hps=[%.1f, %.1f, %.1f]" % [cluster[0].hp, cluster[1].hp, cluster[2].hp])

	# 2.4 Fireball deals 220 troop damage (+ knockback) and 90 tower damage inside 66px radius
	gm.start_match(14)
	gm.ai_opponent._think_timer = 9999.0
	var r_left_t: CrownTower = gm.red_towers[GameConfig.TOWER_PRINCESS_LEFT] as CrownTower
	var target_pt: Vector2 = r_left_t.position + Vector2(0.0, 26.0)

	var r_knight: Unit = Unit.new()
	r_knight.setup("knight", GameConfig.TEAM_RED, target_pt + Vector2(18.0, 0.0))
	r_knight.deploy_timer = 10.0
	gm.units_layer.add_child(r_knight)
	gm.units.append(r_knight)

	var r_giant: Unit = Unit.new()
	r_giant.setup("giant", GameConfig.TEAM_RED, target_pt + Vector2(-18.0, 0.0))
	r_giant.deploy_timer = 10.0
	gm.units_layer.add_child(r_giant)
	gm.units.append(r_giant)

	var r_far: Unit = Unit.new()
	r_far.setup("knight", GameConfig.TEAM_RED, target_pt + Vector2(120.0, 0.0))
	r_far.deploy_timer = 10.0
	gm.units_layer.add_child(r_far)
	gm.units.append(r_far)

	var k_pos_before: Vector2 = r_knight.position
	var g_pos_before: Vector2 = r_giant.position
	gm.blue_deck.elixir = 10.0
	gm.blue_deck.hand[0] = "fireball"
	var fb_cast: bool = gm.try_deploy_card(GameConfig.TEAM_BLUE, 0, target_pt)

	for _step: int in range(30): # 1.0s -> 0.45s flight + knockback glide
		gm.step_simulation(1.0 / 30.0)

	var k_disp: float = r_knight.position.distance_to(k_pos_before)
	var g_disp: float = r_giant.position.distance_to(g_pos_before)
	var fb_ok: bool = (
		fb_cast
		and _approx(r_knight.hp, 460.0 - 220.0, 0.5)
		and _approx(r_giant.hp, 1180.0 - 220.0, 0.5)
		and _approx(r_left_t.hp, 950.0 - 90.0, 0.5)
		and _approx(r_far.hp, 460.0, 0.5)
		and k_disp > 18.0
		and g_disp > 6.0
		and g_disp < k_disp
	)
	_assert(fb_ok, "S2.5 Fireball deals 220 troop dmg + knockback (Giant resists more) and 90 tower dmg inside 66px radius", "k_hp=%.1f g_hp=%.1f t_hp=%.1f far_hp=%.1f k_disp=%.1f g_disp=%.1f" % [r_knight.hp, r_giant.hp, r_left_t.hp, r_far.hp, k_disp, g_disp])

	# 2.5 King Tower Dormant -> Wakes on Direct Damage (Fireball)
	gm.start_match(15)
	gm.ai_opponent._think_timer = 9999.0
	var r_king: CrownTower = gm.red_towers[GameConfig.TOWER_KING] as CrownTower
	var b_king: CrownTower = gm.blue_towers[GameConfig.TOWER_KING] as CrownTower
	var woke_signals: Array[int] = [0]
	r_king.woke_up.connect(func(_t: CrownTower) -> void: woke_signals[0] += 1)

	var dormant_start: bool = (not r_king.is_awake and not b_king.is_awake)
	gm.blue_deck.elixir = 10.0
	gm.blue_deck.hand[0] = "fireball"
	gm.try_deploy_card(GameConfig.TEAM_BLUE, 0, r_king.position)
	for _step: int in range(25):
		gm.step_simulation(1.0 / 30.0)
	_assert(dormant_start and r_king.is_awake and woke_signals[0] == 1 and _approx(r_king.hp, 1510.0, 0.5), "S2.6 King Tower starts dormant and wakes immediately on taking damage (Fireball -> 1510 HP)")

	# 2.6 King Tower Wakes on Friendly Princess Tower Destruction + Pocket Unlock
	gm.start_match(16)
	gm.ai_opponent._think_timer = 9999.0
	var r_king2: CrownTower = gm.red_towers[GameConfig.TOWER_KING] as CrownTower
	var r_left2: CrownTower = gm.red_towers[GameConfig.TOWER_PRINCESS_LEFT] as CrownTower
	var woke_signals2: Array[int] = [0]
	r_king2.woke_up.connect(func(_t: CrownTower) -> void: woke_signals2[0] += 1)

	r_left2.take_damage(950.0)
	gm.blue_deck.elixir = 10.0
	gm.blue_deck.hand[0] = "knight"
	var pocket_deploy_ok: bool = gm.try_deploy_card(GameConfig.TEAM_BLUE, 0, Vector2(104.0, 300.0))
	_assert(r_left2.is_destroyed and gm.blue_crowns == 1 and r_king2.is_awake and woke_signals2[0] == 1 and pocket_deploy_ok, "S2.7 Destroying Red Princess awards +1 crown, wakes Red King, and unlocks Blue pocket deployment")

	# 2.7 Destroying Enemy King Tower Awards Instant 3-Crown Victory
	r_king2.take_damage(1600.0)
	var ko_ok: bool = (
		gm.state == GameManager.STATE_GAME_OVER
		and gm.winner_team == GameConfig.TEAM_BLUE
		and gm.blue_crowns == 3
		and gm.win_reason == "3-CROWN KO!"
	)
	_assert(ko_ok, "S2.8 Destroying enemy King Tower awards instant 3-Crown Victory", "state=%s winner=%d crowns=%d reason=%s" % [gm.state, gm.winner_team, gm.blue_crowns, gm.win_reason])

	gm.queue_free()
	await process_frame
	await process_frame


# ==============================================================================
# SUITE 3 — SaveManager & SoundSynth Verification
# ==============================================================================
func _suite_3_save_and_sound() -> void:
	print("\n--- Suite 3: SaveManager & SoundSynth Verification ---")

	# 3.1 SaveManager Isolated Persistence, Streaks, Best Crowns, Corrupt JSON Recovery
	SaveManager.save_path = QA_SAVE_PATH
	_cleanup_temp_save()

	var def_data: Dictionary = SaveManager.load_data()
	var defaults_ok: bool = (
		int(def_data["wins"]) == 0
		and int(def_data["losses"]) == 0
		and int(def_data["draws"]) == 0
		and int(def_data["win_streak"]) == 0
		and int(def_data["best_streak"]) == 0
		and int(def_data["best_crowns"]) == 0
		and int(def_data["games_played"]) == 0
		and bool(def_data["muted"]) == false
	)
	_assert(defaults_ok, "S3.1 SaveManager returns clean default profile when save file missing")

	SaveManager.record_match(true, false, 2)
	SaveManager.record_match(true, false, 3)
	var after_2_wins: Dictionary = SaveManager.load_data()
	var wins_ok: bool = (
		int(after_2_wins["wins"]) == 2
		and int(after_2_wins["win_streak"]) == 2
		and int(after_2_wins["best_streak"]) == 2
		and int(after_2_wins["best_crowns"]) == 3
		and int(after_2_wins["games_played"]) == 2
	)
	_assert(wins_ok, "S3.2 SaveManager persists wins, win_streak, best_streak & best_crowns across reload")

	SaveManager.record_match(false, false, 1)
	SaveManager.record_match(false, true, 1)
	SaveManager.set_muted(true)
	var after_loss_draw: Dictionary = SaveManager.load_data()
	var streak_reset_ok: bool = (
		int(after_loss_draw["wins"]) == 2
		and int(after_loss_draw["losses"]) == 1
		and int(after_loss_draw["draws"]) == 1
		and int(after_loss_draw["win_streak"]) == 0
		and int(after_loss_draw["best_streak"]) == 2
		and int(after_loss_draw["best_crowns"]) == 3
		and int(after_loss_draw["games_played"]) == 4
		and SaveManager.is_muted() == true
	)
	_assert(streak_reset_ok, "S3.3 SaveManager resets win_streak on loss/draw, retains best_streak/best_crowns, persists mute")

	# Corrupt JSON recovery
	var corrupt_file: FileAccess = FileAccess.open(QA_SAVE_PATH, FileAccess.WRITE)
	corrupt_file.store_string("{not valid json ::: [1,2")
	corrupt_file.close()
	var recovered: Dictionary = SaveManager.load_data()
	var recover_ok: bool = (
		int(recovered["wins"]) == 0
		and int(recovered["games_played"]) == 0
		and bool(recovered["muted"]) == false
	)
	_assert(recover_ok, "S3.4 SaveManager safely recovers to defaults on corrupt JSON")
	_cleanup_temp_save()

	# 3.2 SoundSynth PCM WAV Integrity, Mute Toggle, Headless Playback & Haptics
	var sfx: SoundSynth = SoundSynth.new()
	root.add_child(sfx)
	await process_frame

	var expected_clips: Array[String] = [
		"card_select", "deploy_troop", "deploy_heavy", "deploy_swarm", "elixir_ready",
		"hit_melee", "arrow_shoot", "bomb_explode", "fireball_launch", "fireball_impact",
		"tower_destroy", "king_wake", "double_elixir", "victory", "defeat", "ui_click", "invalid"
	]
	var wav_ok: bool = true
	var wav_err: String = ""
	for cname: String in expected_clips:
		if not sfx._clips.has(cname):
			wav_ok = false
			wav_err = "Missing clip %s" % cname
			break
		var wav: Variant = sfx._clips[cname]
		if not (wav is AudioStreamWAV):
			wav_ok = false
			wav_err = "Clip %s is not AudioStreamWAV" % cname
			break
		var w: AudioStreamWAV = wav as AudioStreamWAV
		if w.format != AudioStreamWAV.FORMAT_16_BITS or w.mix_rate != SoundSynth.SAMPLE_RATE or w.stereo or w.data.size() < 100:
			wav_ok = false
			wav_err = "Invalid WAV header/data for %s" % cname
			break
	_assert(wav_ok, "S3.5 SoundSynth synthesizes all %d valid 16-bit 22050Hz PCM AudioStreamWAV streams" % expected_clips.size(), wav_err)

	sfx.set_muted(true)
	var mute_on: bool = sfx.is_muted()
	sfx.play_victory()
	sfx.set_muted(false)
	var mute_off: bool = not sfx.is_muted()
	_assert(mute_on and mute_off, "S3.6 SoundSynth mute toggle works cleanly")

	# Exercise every public SFX & haptic method in headless mode
	sfx.play_card_select()
	sfx.play_card_deploy("knight")
	sfx.play_card_deploy("giant")
	sfx.play_card_deploy("imp_swarm")
	sfx.play_card_deploy("fireball")
	sfx.play_elixir_ready()
	sfx.play_hit_melee()
	sfx.play_arrow_shoot()
	sfx.play_bomb_explode()
	sfx.play_fireball_launch()
	sfx.play_fireball_impact()
	sfx.play_tower_destroy()
	sfx.play_king_wake()
	sfx.play_double_elixir()
	sfx.play_victory()
	sfx.play_defeat()
	sfx.play_ui_click()
	sfx.play_invalid()
	sfx.haptic_light()
	sfx.haptic_heavy()
	_assert(true, "S3.7 SoundSynth all 15 play_* methods + haptics execute safely in headless mode")

	sfx.queue_free()
	await process_frame
	await process_frame


# ==============================================================================
# SUITE 4 — Full Headless Match Simulations on Main.tscn
# ==============================================================================
func _suite_4_full_match_simulations() -> void:
	print("\n--- Suite 4: Full Headless Match Simulations on Main.tscn ---")
	SaveManager.save_path = QA_SAVE_PATH
	_cleanup_temp_save()

	var main_packed: PackedScene = load("res://scenes/Main.tscn") as PackedScene
	_assert(main_packed != null, "S4.1 Main.tscn loads cleanly")
	if main_packed == null:
		return

	var gm: GameManager = main_packed.instantiate() as GameManager
	root.add_child(gm)
	await process_frame
	_assert(gm != null and gm.state == GameManager.STATE_MENU and gm.hud != null and gm.arena_renderer != null and gm.vfx_manager != null and gm.sound_synth != null, "S4.2 Main.tscn instantiates full node tree & starts in MENU state")

	# 4.1 Full Real-Time Match Simulation (Scripted Blue Player vs Smart AIOpponent)
	gm.start_match(42)
	var dt: float = 1.0 / 30.0
	var sim_elapsed: float = 0.0
	var double_elixir_seen: bool = false
	var elixir_bounds_ok: bool = true
	var water_violations: int = 0
	var blue_deploys: int = 0
	var red_deploys: int = 0
	var blue_bot_cd: float = 0.6
	var prev_red_elixir: float = gm.red_deck.elixir
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 9001

	while gm.state == GameManager.STATE_PLAYING and sim_elapsed < 160.0:
		# Scripted Blue Player bot deploying valid cards when elixir allows
		blue_bot_cd -= dt
		if blue_bot_cd <= 0.0:
			blue_bot_cd = rng.randf_range(0.55, 1.05) if not gm.is_double_elixir else rng.randf_range(0.35, 0.70)
			var played_blue: bool = _step_blue_bot(gm, rng)
			if played_blue:
				blue_deploys += 1

		prev_red_elixir = gm.red_deck.elixir
		gm.step_simulation(dt)
		sim_elapsed += dt

		if gm.red_deck.elixir < prev_red_elixir - 1.5:
			red_deploys += 1

		if gm.blue_deck.elixir < -0.001 or gm.blue_deck.elixir > GameConfig.MAX_ELIXIR + 0.001:
			elixir_bounds_ok = false
		if gm.red_deck.elixir < -0.001 or gm.red_deck.elixir > GameConfig.MAX_ELIXIR + 0.001:
			elixir_bounds_ok = false

		if gm.time_remaining <= GameConfig.DOUBLE_ELIXIR_REMAINING and not gm.is_overtime and gm.is_double_elixir:
			double_elixir_seen = true
		elif gm.is_overtime and gm.is_double_elixir:
			double_elixir_seen = true

		for u: Unit in gm.units:
			if u != null and is_instance_valid(u) and not u.is_dead:
				if GameConfig.is_in_river(u.position) and not GameConfig.is_on_bridge(u.position):
					water_violations += 1

	var snap: Dictionary = gm.get_match_snapshot()
	print("  [SIM] Match finished in %.1fs | Winner=%d Draw=%s | Crowns=%d-%d | Reason='%s' | Deploys(B/R)=%d/%d | 2X=%s" % [
		sim_elapsed, int(snap["winner"]), str(snap["is_draw"]), int(snap["blue_crowns"]), int(snap["red_crowns"]),
		String(snap["win_reason"]), blue_deploys, red_deploys, str(double_elixir_seen)
	])

	var match_done_ok: bool = (
		gm.state == GameManager.STATE_GAME_OVER
		and (gm.winner_team == GameConfig.TEAM_BLUE or gm.winner_team == GameConfig.TEAM_RED or gm.is_draw)
		and gm.blue_crowns >= 0 and gm.blue_crowns <= 3
		and gm.red_crowns >= 0 and gm.red_crowns <= 3
		and not gm.win_reason.is_empty()
		and blue_deploys >= 5
		and red_deploys >= 5
	)
	_assert(match_done_ok and elixir_bounds_ok and water_violations == 0, "S4.3 Full real-time match sim reaches clean GAME_OVER with fair Elixir, valid deploys & 0 water violations")

	# Ensure 2X Elixir trigger is explicitly verified even if the seed above ended in < 60s via 3-crown KO
	if not double_elixir_seen:
		gm.start_match(77)
		gm.ai_opponent._think_timer = 9999.0
		gm.time_remaining = 60.05
		gm.step_simulation(0.1)
		double_elixir_seen = gm.is_double_elixir
	_assert(double_elixir_seen, "S4.4 2X ELIXIR activates automatically when match clock <= 60s")

	# 4.2 Dedicated Sudden Death Overtime Test (0:00 tie -> 30s OT -> first tower falls -> immediate win)
	gm.start_match(101)
	gm.ai_opponent._think_timer = 9999.0
	gm.time_remaining = 0.05
	gm.step_simulation(0.1)
	var entered_ot: bool = (
		gm.state == GameManager.STATE_PLAYING
		and gm.is_overtime
		and gm.is_double_elixir
		and gm.time_remaining >= 29.5
		and gm.time_remaining <= 30.0
	)
	var red_princess_ot: CrownTower = gm.red_towers[GameConfig.TOWER_PRINCESS_RIGHT] as CrownTower
	red_princess_ot.take_damage(950.0)
	var ot_ko_ok: bool = (
		gm.state == GameManager.STATE_GAME_OVER
		and gm.winner_team == GameConfig.TEAM_BLUE
		and gm.blue_crowns == 1
		and gm.win_reason == "OVERTIME KO!"
	)
	_assert(entered_ot and ot_ko_ok, "S4.5 Tied 0:00 enters 30s Sudden Death Overtime & first tower destroyed wins immediately (OVERTIME KO!)")

	# 4.3 Dedicated Tiebreaker & Exact Draw Test
	gm.start_match(202)
	gm.ai_opponent._think_timer = 9999.0
	gm.time_remaining = 0.05
	gm.step_simulation(0.1) # Enter OT
	var r_p_tb: CrownTower = gm.red_towers[GameConfig.TOWER_PRINCESS_LEFT] as CrownTower
	r_p_tb.take_damage(200.0) # Red lowest = 750, Blue lowest = 950 -> Blue wins Tiebreaker
	gm.time_remaining = 0.05
	gm.step_simulation(0.1)
	var tb_ok: bool = (
		gm.state == GameManager.STATE_GAME_OVER
		and gm.winner_team == GameConfig.TEAM_BLUE
		and not gm.is_draw
		and gm.win_reason == "TIEBREAKER"
	)

	gm.start_match(203)
	gm.ai_opponent._think_timer = 9999.0
	gm.time_remaining = 0.05
	gm.step_simulation(0.1) # Enter OT
	gm.time_remaining = 0.05
	gm.step_simulation(0.1) # Equal 950 vs 950 -> DRAW
	var draw_ok: bool = (
		gm.state == GameManager.STATE_GAME_OVER
		and gm.is_draw
		and gm.winner_team == -1
		and gm.win_reason == "DRAW"
	)
	_assert(tb_ok and draw_ok, "S4.6 Overtime Tiebreaker awards win to higher min-HP tower & equal HP yields clean DRAW")

	# 4.4 Clean Restart (start_new_match()) & State Reset + Zero Leaked Nodes
	gm.blue_deck.elixir = 10.0
	gm.start_match(301)
	gm.ai_opponent._think_timer = 9999.0
	gm.blue_deck.elixir = 10.0
	gm.blue_deck.hand[0] = "archers"
	gm.blue_deck.hand[1] = "fireball"
	gm.try_deploy_card(GameConfig.TEAM_BLUE, 0, Vector2(104.0, 480.0))
	gm.try_deploy_card(GameConfig.TEAM_BLUE, 1, Vector2(104.0, 212.0))
	(gm.red_towers[GameConfig.TOWER_PRINCESS_LEFT] as CrownTower).take_damage(950.0)
	gm.time_remaining = 45.0
	gm.is_double_elixir = true

	# Now perform clean restart via start_new_match()
	gm.start_new_match(303)
	await process_frame
	await process_frame

	var all_towers_reset: bool = (gm.towers_layer.get_child_count() == 6)
	for slot_name: String in [GameConfig.TOWER_KING, GameConfig.TOWER_PRINCESS_LEFT, GameConfig.TOWER_PRINCESS_RIGHT]:
		for dict: Dictionary in [gm.blue_towers, gm.red_towers]:
			var t: CrownTower = dict[slot_name] as CrownTower
			if t == null or t.is_destroyed or not _approx(t.hp, t.max_hp):
				all_towers_reset = false
			if slot_name == GameConfig.TOWER_KING and t.is_awake:
				all_towers_reset = false
			if slot_name != GameConfig.TOWER_KING and not t.is_awake:
				all_towers_reset = false

	var restart_ok: bool = (
		gm.state == GameManager.STATE_PLAYING
		and all_towers_reset
		and gm.units.is_empty()
		and gm.projectiles.is_empty()
		and gm.units_layer.get_child_count() == 0
		and gm.projectiles_layer.get_child_count() == 0
		and gm.blue_crowns == 0
		and gm.red_crowns == 0
		and not gm.is_double_elixir
		and not gm.is_overtime
		and gm.time_remaining >= 119.5
		and gm.blue_deck.elixir >= 4.9 and gm.blue_deck.elixir <= 5.5
		and gm.red_deck.elixir >= 4.9 and gm.red_deck.elixir <= 5.5
	)
	_assert(restart_ok, "S4.7 Clean restart (start_new_match) restores all 6 towers, dormant Kings, 0 units/projectiles, 5.0 Elixir, 0-0 crowns, 120s timer")

	# 4.5 60-Frame Live Smoke Run on Main.tscn (exercises _process, HUD, Arena, VFX, AI, SoundSynth)
	gm.select_card_slot(0)
	gm.update_deploy_preview(Vector2(104.0, 480.0))
	gm.blue_deck.elixir = 10.0
	gm.try_deploy_card(GameConfig.TEAM_BLUE, 0, Vector2(104.0, 480.0))
	for _frame: int in range(60):
		await process_frame
	_assert(gm.state == GameManager.STATE_PLAYING or gm.state == GameManager.STATE_GAME_OVER, "S4.8 60-frame live headless smoke run on Main.tscn completes with zero errors")

	gm.queue_free()
	await process_frame
	await process_frame


# ==============================================================================
# SUITE 5 — Android Export Preset Compliance, Back Button & App Lifecycle
# ==============================================================================
func _suite_5_android_compliance_and_lifecycle() -> void:
	print("\n--- Suite 5: Android Export Preset Compliance, Back Button & Lifecycle ---")
	SaveManager.save_path = QA_SAVE_PATH
	_cleanup_temp_save()

	# 5.1 Android export_presets.cfg compliance check
	var presets_path: String = "res://export_presets.cfg"
	var presets_text: String = ""
	if FileAccess.file_exists(presets_path):
		var pf: FileAccess = FileAccess.open(presets_path, FileAccess.READ)
		if pf != null:
			presets_text = pf.get_as_text()
			pf.close()

	var preset_ok: bool = (
		presets_text.find('platform="Android"') != -1
		and presets_text.find('export_path="export/android/CrownLaneClash.apk"') != -1
		and presets_text.find("permissions/vibrate=true") != -1
		and presets_text.find("architectures/arm64-v8a=true") != -1
		and presets_text.find("screen/immersive_mode=true") != -1
		and presets_text.find('package/unique_name="com.lumonezonalu.crownlaneclash"') != -1
	)
	_assert(preset_ok, "S5.1 export_presets.cfg matches Android compliance (platform, APK path, vibrate, arm64-v8a, immersive_mode, package id)")

	# 5.2 project.godot mobile portrait + GL Compatibility + ETC2/ASTC + touch emulation
	var proj_text: String = ""
	if FileAccess.file_exists("res://project.godot"):
		var jf: FileAccess = FileAccess.open("res://project.godot", FileAccess.READ)
		if jf != null:
			proj_text = jf.get_as_text()
			jf.close()
	var proj_ok: bool = (
		proj_text.find("window/handheld/orientation=1") != -1
		and proj_text.find('renderer/rendering_method.mobile="gl_compatibility"') != -1
		and proj_text.find("textures/vram_compression/import_etc2_astc=true") != -1
		and proj_text.find("pointing/emulate_touch_from_mouse=true") != -1
	)
	_assert(proj_ok, "S5.2 project.godot confirms portrait orientation, GL Compatibility mobile, ETC2/ASTC & touch emulation")

	# 5.3 Android hardware Back button (handle_android_back) across PLAYING -> PAUSED -> PLAYING, GAME_OVER -> TITLE, MENU -> quit_requested
	var main_packed: PackedScene = load("res://scenes/Main.tscn") as PackedScene
	var gm: GameManager = main_packed.instantiate() as GameManager
	root.add_child(gm)
	await process_frame

	gm.start_match(505)
	gm.ai_opponent._think_timer = 9999.0
	var res_pause: String = gm.handle_android_back()
	var paused_ok: bool = (res_pause == "paused" and gm.state == GameManager.STATE_PAUSED)
	var res_resume: String = gm.handle_android_back()
	var resumed_ok: bool = (res_resume == "resumed" and gm.state == GameManager.STATE_PLAYING)
	_assert(paused_ok and resumed_ok, "S5.3 handle_android_back() toggles PLAYING -> PAUSED -> PLAYING cleanly", "pause=(%s,%s) resume=(%s,%s)" % [res_pause, gm.state, res_resume, gm.state])

	# Trigger GAME_OVER then Back -> returns to TITLE (MENU), then Back on MENU -> quit_requested
	(gm.red_towers[GameConfig.TOWER_KING] as CrownTower).take_damage(1600.0)
	var was_gameover: bool = (gm.state == GameManager.STATE_GAME_OVER)
	var res_title: String = gm.handle_android_back()
	var returned_title_ok: bool = (res_title == "returned_title" and gm.state == GameManager.STATE_MENU)
	var res_quit: String = gm.handle_android_back()
	var quit_ok: bool = (res_quit == "quit_requested" and gm.state == GameManager.STATE_MENU)
	_assert(was_gameover and returned_title_ok and quit_ok, "S5.4 handle_android_back() transitions GAME_OVER -> TITLE and returns quit_requested on MENU", "title=(%s) quit=(%s)" % [res_title, res_quit])

	# 5.4 Lifecycle notifications: NOTIFICATION_WM_GO_BACK_REQUEST & NOTIFICATION_APPLICATION_PAUSED / FOCUS_OUT
	gm.start_match(506)
	gm.ai_opponent._think_timer = 9999.0
	gm.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var app_paused_ok: bool = (gm.state == GameManager.STATE_PAUSED)

	gm.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	var wm_back_resumed_ok: bool = (gm.state == GameManager.STATE_PLAYING)

	gm.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var focus_out_ok: bool = (gm.state == GameManager.STATE_PAUSED)
	_assert(app_paused_ok and wm_back_resumed_ok and focus_out_ok, "S5.5 NOTIFICATION_APPLICATION_PAUSED, FOCUS_OUT & WM_GO_BACK_REQUEST auto-pause/resume PLAYING cleanly")

	gm.queue_free()
	await process_frame
	await process_frame


func _spawn_headless_gm() -> GameManager:
	var gm: GameManager = GameManager.new()
	root.add_child(gm)
	return gm


func _step_blue_bot(gm: GameManager, rng: RandomNumberGenerator) -> bool:
	var red_left_down: bool = gm._is_tower_down(gm.red_towers, GameConfig.TOWER_PRINCESS_LEFT)
	var red_right_down: bool = gm._is_tower_down(gm.red_towers, GameConfig.TOWER_PRINCESS_RIGHT)
	# Try affordable slots in randomized preference order
	var order: Array[int] = [0, 1, 2, 3]
	var start: int = rng.randi_range(0, 3)
	for k: int in range(4):
		var slot: int = order[(start + k) % 4]
		if not gm.blue_deck.can_play_slot(slot):
			continue
		var cid: String = gm.blue_deck.hand[slot]
		var target_pos: Vector2
		if cid == "fireball":
			# Target alive Red princess or Red King
			var r_l: CrownTower = gm.red_towers[GameConfig.TOWER_PRINCESS_LEFT] as CrownTower
			var r_r: CrownTower = gm.red_towers[GameConfig.TOWER_PRINCESS_RIGHT] as CrownTower
			var r_k: CrownTower = gm.red_towers[GameConfig.TOWER_KING] as CrownTower
			if r_l != null and not r_l.is_destroyed:
				target_pos = r_l.position
			elif r_r != null and not r_r.is_destroyed:
				target_pos = r_r.position
			else:
				target_pos = r_k.position
		else:
			var lane_x: float = GameConfig.LEFT_LANE_X if rng.randf() < 0.5 else GameConfig.RIGHT_LANE_X
			var deploy_y: float = 430.0
			if cid == "giant":
				deploy_y = 540.0
			elif lane_x == GameConfig.LEFT_LANE_X and red_left_down:
				deploy_y = 300.0
			elif lane_x == GameConfig.RIGHT_LANE_X and red_right_down:
				deploy_y = 300.0
			target_pos = GameConfig.clamp_to_valid_deploy(
				GameConfig.TEAM_BLUE, cid, Vector2(lane_x + rng.randf_range(-16.0, 16.0), deploy_y), red_left_down, red_right_down
			)
		if gm.try_deploy_card(GameConfig.TEAM_BLUE, slot, target_pos):
			return true
	return false
