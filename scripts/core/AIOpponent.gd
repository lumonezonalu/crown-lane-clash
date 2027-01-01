class_name AIOpponent
extends RefCounted

## Fair tactical AI opponent using its own DeckManager (exact same 0..10 Elixir & 6-card cycle).
## Implements the 5-tier priority tree from PRD Section 4 with strict Red deploy validation.

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _think_timer: float = 0.65


func reset(rng_seed: int = -1) -> void:
	if rng_seed >= 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	_think_timer = 0.55


func decide_action(
	dt: float,
	ai_deck: DeckManager,
	blue_units: Array,
	red_units: Array,
	blue_towers: Dictionary,
	red_towers: Dictionary,
	is_double_elixir: bool
) -> Dictionary:
	if ai_deck == null:
		return {}

	_think_timer -= dt
	if _think_timer > 0.0:
		return {}

	_think_timer = _rng.randf_range(0.35, 0.55) if is_double_elixir else _rng.randf_range(0.55, 0.90)

	var blue_left_down: bool = _is_tower_down(blue_towers, GameConfig.TOWER_PRINCESS_LEFT)
	var blue_right_down: bool = _is_tower_down(blue_towers, GameConfig.TOWER_PRINCESS_RIGHT)

	# --- Priority 1: Low-HP Blue Tower Fireball Finisher (<= 90 HP) ---
	var p1: Dictionary = _try_tower_finisher(ai_deck, blue_towers, blue_left_down, blue_right_down)
	if not p1.is_empty():
		return p1

	# --- Priority 2: High-Value Fireball on Clustered Blue Troops ---
	var p2: Dictionary = _try_value_fireball(ai_deck, blue_units, blue_towers, blue_left_down, blue_right_down)
	if not p2.is_empty():
		return p2

	# --- Priority 3: Defensive Counter Against Threatened Red Lane ---
	var p3: Dictionary = _try_lane_defense(ai_deck, blue_units, red_towers, blue_left_down, blue_right_down)
	if not p3.is_empty():
		return p3

	# --- Priority 4: Giant Beatdown Push & Support ---
	var p4: Dictionary = _try_beatdown_push(ai_deck, red_units, blue_towers, is_double_elixir, blue_left_down, blue_right_down)
	if not p4.is_empty():
		return p4

	# --- Priority 5: Anti-Leak Cycle (>= 9.2 Elixir) ---
	if ai_deck.elixir >= 9.2:
		var cycle_order: Array[String] = ["imp_swarm", "archers", "bomber", "knight", "giant"]
		var side_x: float = 148.0 if _rng.randf() < 0.5 else 242.0
		for cid: String in cycle_order:
			var act: Dictionary = _build_action(ai_deck, cid, Vector2(side_x, 165.0), blue_left_down, blue_right_down, "anti_leak")
			if not act.is_empty():
				return act

	return {}


func _try_tower_finisher(
	ai_deck: DeckManager,
	blue_towers: Dictionary,
	blue_left_down: bool,
	blue_right_down: bool
) -> Dictionary:
	var fb_slot: int = ai_deck.get_slot_index("fireball")
	if fb_slot < 0 or not ai_deck.can_play_slot(fb_slot):
		return {}

	var fb_tower_dmg: float = float(GameConfig.get_card("fireball").get("tower_damage", 90.0))
	var check_order: Array[String] = [
		GameConfig.TOWER_KING,
		GameConfig.TOWER_PRINCESS_LEFT,
		GameConfig.TOWER_PRINCESS_RIGHT,
	]
	for slot_name: String in check_order:
		var tower: CrownTower = _get_alive_tower(blue_towers, slot_name)
		if tower != null and tower.hp <= fb_tower_dmg:
			return _build_action(ai_deck, "fireball", tower.position, blue_left_down, blue_right_down, "tower_finisher")
	return {}


func _try_value_fireball(
	ai_deck: DeckManager,
	blue_units: Array,
	blue_towers: Dictionary,
	blue_left_down: bool,
	blue_right_down: bool
) -> Dictionary:
	var fb_slot: int = ai_deck.get_slot_index("fireball")
	if fb_slot < 0 or not ai_deck.can_play_slot(fb_slot):
		return {}

	var fb_radius: float = float(GameConfig.get_card("fireball").get("splash_radius", 66.0))
	var best_score: float = 0.0
	var best_center: Vector2 = Vector2.ZERO

	for item in blue_units:
		if not (item is Unit):
			continue
		var seed_u: Unit = item as Unit
		if seed_u == null or not is_instance_valid(seed_u) or seed_u.is_dead:
			continue

		var non_giant_hits: int = 0
		var total_hits: int = 0
		var score: float = 0.0
		var sum_pos: Vector2 = Vector2.ZERO

		for other_item in blue_units:
			if not (other_item is Unit):
				continue
			var u: Unit = other_item as Unit
			if u == null or not is_instance_valid(u) or u.is_dead:
				continue
			if seed_u.position.distance_to(u.position) <= fb_radius:
				total_hits += 1
				sum_pos += u.position
				if u.card_id != "giant":
					non_giant_hits += 1
					score += 2.0
				else:
					score += 1.0

		var center: Vector2 = sum_pos / float(maxi(1, total_hits))
		var hits_tower: bool = false
		for slot_name: String in [GameConfig.TOWER_PRINCESS_LEFT, GameConfig.TOWER_PRINCESS_RIGHT, GameConfig.TOWER_KING]:
			var tower: CrownTower = _get_alive_tower(blue_towers, slot_name)
			if tower != null and center.distance_to(tower.position) <= fb_radius + tower.radius * 0.5:
				hits_tower = true
				score += 2.2
				break

		if (non_giant_hits >= 2 or (total_hits >= 1 and hits_tower) or total_hits >= 3) and score > best_score:
			best_score = score
			best_center = center

	if best_score >= 4.0:
		return _build_action(ai_deck, "fireball", best_center, blue_left_down, blue_right_down, "value_fireball")
	return {}


func _try_lane_defense(
	ai_deck: DeckManager,
	blue_units: Array,
	red_towers: Dictionary,
	blue_left_down: bool,
	blue_right_down: bool
) -> Dictionary:
	var left_units: Array[Unit] = []
	var right_units: Array[Unit] = []
	var left_weight: float = 0.0
	var right_weight: float = 0.0

	for item in blue_units:
		if not (item is Unit):
			continue
		var u: Unit = item as Unit
		if u == null or not is_instance_valid(u) or u.is_dead:
			continue
		# Threatening if crossed river or approaching bridge (y < 430).
		if u.position.y >= 430.0:
			continue
		var w: float = _unit_threat_weight(u)
		if u.position.x < GameConfig.CENTER_X:
			left_units.append(u)
			left_weight += w
		else:
			right_units.append(u)
			right_weight += w

	if left_units.is_empty() and right_units.is_empty():
		return {}

	var defend_left: bool = left_weight >= right_weight
	var threats: Array[Unit] = left_units if defend_left else right_units
	var lane_x: float = GameConfig.LEFT_LANE_X if defend_left else GameConfig.RIGHT_LANE_X
	var princess_slot: String = GameConfig.TOWER_PRINCESS_LEFT if defend_left else GameConfig.TOWER_PRINCESS_RIGHT
	var princess_alive: bool = not _is_tower_down(red_towers, princess_slot)

	var has_giant: bool = false
	for u: Unit in threats:
		if u.card_id == "giant":
			has_giant = true
			break

	if has_giant:
		var counter_order: Array[String] = ["imp_swarm", "archers", "knight", "bomber"]
		var drop_y: float = _rng.randf_range(265.0, 295.0) if princess_alive else 205.0
		var drop_pos: Vector2 = Vector2(lane_x + _rng.randf_range(-14.0, 14.0), drop_y)
		for cid: String in counter_order:
			var act: Dictionary = _build_action(ai_deck, cid, drop_pos, blue_left_down, blue_right_down, "defend_giant")
			if not act.is_empty():
				return act
	elif threats.size() >= 2:
		var splash_order: Array[String] = ["bomber", "knight", "archers", "imp_swarm"]
		var drop_y: float = _rng.randf_range(235.0, 260.0) if princess_alive else 198.0
		var drop_pos: Vector2 = Vector2(lane_x + _rng.randf_range(-16.0, 16.0), drop_y)
		for cid: String in splash_order:
			var act: Dictionary = _build_action(ai_deck, cid, drop_pos, blue_left_down, blue_right_down, "defend_swarm")
			if not act.is_empty():
				return act
	else:
		# Single threat -> kite toward center crossfire between towers.
		var kite_order: Array[String] = ["knight", "archers", "imp_swarm", "bomber"]
		var kite_x: float = 158.0 if defend_left else 232.0
		var drop_y: float = 275.0 if princess_alive else 210.0
		for cid: String in kite_order:
			var act: Dictionary = _build_action(ai_deck, cid, Vector2(kite_x, drop_y), blue_left_down, blue_right_down, "defend_single")
			if not act.is_empty():
				return act

	return {}


func _try_beatdown_push(
	ai_deck: DeckManager,
	red_units: Array,
	blue_towers: Dictionary,
	is_double_elixir: bool,
	blue_left_down: bool,
	blue_right_down: bool
) -> Dictionary:
	# 4a: Support an existing advancing Red Giant.
	if ai_deck.elixir >= 3.0:
		for item in red_units:
			if not (item is Unit):
				continue
			var u: Unit = item as Unit
			if u == null or not is_instance_valid(u) or u.is_dead:
				continue
			if u.card_id == "giant" and u.position.y >= 155.0 and u.position.y <= 460.0:
				var support_pos: Vector2 = u.position + Vector2(_rng.randf_range(-12.0, 12.0), -36.0)
				for cid: String in ["archers", "bomber", "imp_swarm"]:
					var act: Dictionary = _build_action(ai_deck, cid, support_pos, blue_left_down, blue_right_down, "support_giant")
					if not act.is_empty():
						return act
				break

	# 4b: Start a fresh Giant beatdown push when elixir is high.
	var push_threshold: float = 5.8 if is_double_elixir else 7.2
	if ai_deck.elixir >= push_threshold:
		var lane_x: float = _pick_attack_lane_x(blue_towers)
		var giant_act: Dictionary = _build_action(ai_deck, "giant", Vector2(lane_x, 175.0), blue_left_down, blue_right_down, "giant_push")
		if not giant_act.is_empty():
			return giant_act
		# If Giant isn't in hand yet, pressure the bridge with Knight / Bomber / Archers.
		for cid: String in ["knight", "bomber", "archers"]:
			var push_act: Dictionary = _build_action(ai_deck, cid, Vector2(lane_x, 316.0), blue_left_down, blue_right_down, "lane_push")
			if not push_act.is_empty():
				return push_act

	return {}


func _pick_attack_lane_x(blue_towers: Dictionary) -> float:
	var b_left: CrownTower = _get_alive_tower(blue_towers, GameConfig.TOWER_PRINCESS_LEFT)
	var b_right: CrownTower = _get_alive_tower(blue_towers, GameConfig.TOWER_PRINCESS_RIGHT)
	if b_left != null and b_right != null:
		if b_left.hp < b_right.hp - 40.0:
			return GameConfig.LEFT_LANE_X
		if b_right.hp < b_left.hp - 40.0:
			return GameConfig.RIGHT_LANE_X
		return GameConfig.LEFT_LANE_X if _rng.randf() < 0.5 else GameConfig.RIGHT_LANE_X
	if b_left != null:
		return GameConfig.LEFT_LANE_X
	if b_right != null:
		return GameConfig.RIGHT_LANE_X
	return GameConfig.LEFT_LANE_X if _rng.randf() < 0.5 else GameConfig.RIGHT_LANE_X


func _unit_threat_weight(u: Unit) -> float:
	var base: float = 2.0
	match u.card_id:
		"giant":
			base = 5.0
		"knight":
			base = 3.0
		"bomber":
			base = 3.0
		"archers":
			base = 2.2
		"imp_swarm":
			base = 1.6
	if u.position.y < GameConfig.RIVER_TOP_Y:
		base += 1.5
	return base


func _is_tower_down(towers: Dictionary, slot_name: String) -> bool:
	return _get_alive_tower(towers, slot_name) == null


func _get_alive_tower(towers: Dictionary, slot_name: String) -> CrownTower:
	if not towers.has(slot_name):
		return null
	var obj: Variant = towers[slot_name]
	if obj is CrownTower:
		var t: CrownTower = obj as CrownTower
		if t != null and is_instance_valid(t) and not t.is_destroyed:
			return t
	return null


func _build_action(
	ai_deck: DeckManager,
	card_id: String,
	raw_pos: Vector2,
	blue_left_down: bool,
	blue_right_down: bool,
	reason: String
) -> Dictionary:
	var slot_idx: int = ai_deck.get_slot_index(card_id)
	if slot_idx < 0 or not ai_deck.can_play_slot(slot_idx):
		return {}
	var pos: Vector2 = GameConfig.clamp_to_valid_deploy(
		GameConfig.TEAM_RED,
		card_id,
		raw_pos,
		blue_left_down,
		blue_right_down
	)
	if not GameConfig.is_valid_deploy_pos(
		GameConfig.TEAM_RED,
		card_id,
		pos,
		blue_left_down,
		blue_right_down
	):
		return {}
	return {
		"slot_idx": slot_idx,
		"card_id": card_id,
		"pos": pos,
		"reason": reason,
	}
