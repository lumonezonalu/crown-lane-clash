class_name GameConfig
extends RefCounted

## Crown Lane Clash — Single source of truth for arena geometry, card stats,
## tower stats, match timers, elixir rates, and deploy/bridge helpers.

# --- Viewport & Layout (390x844 Portrait) ---
const VIEWPORT_WIDTH: float = 390.0
const VIEWPORT_HEIGHT: float = 844.0
const HUD_TOP_HEIGHT: float = 92.0
const ARENA_RECT: Rect2 = Rect2(16.0, 96.0, 358.0, 548.0)
const DOCK_RECT: Rect2 = Rect2(0.0, 648.0, 390.0, 196.0)

# --- River, Lanes & Bridges (Symmetric around x=195, y=370) ---
const RIVER_TOP_Y: float = 354.0
const RIVER_BOTTOM_Y: float = 386.0
const RIVER_CENTER_Y: float = 370.0
const LEFT_LANE_X: float = 104.0
const RIGHT_LANE_X: float = 286.0
const CENTER_X: float = 195.0
const BRIDGE_WIDTH: float = 56.0
const BRIDGE_HALF_W: float = 28.0
const BRIDGE_TOP_Y: float = 350.0
const BRIDGE_BOTTOM_Y: float = 390.0

const RIVER_RECT: Rect2 = Rect2(16.0, 354.0, 358.0, 32.0)
const LEFT_BRIDGE_RECT: Rect2 = Rect2(76.0, 350.0, 56.0, 40.0)
const RIGHT_BRIDGE_RECT: Rect2 = Rect2(258.0, 350.0, 56.0, 40.0)

# --- Deploy Zones ---
const DEPLOY_X_MIN: float = 26.0
const DEPLOY_X_MAX: float = 364.0
const BLUE_DEPLOY_Y_MIN: float = 392.0
const BLUE_DEPLOY_Y_MAX: float = 626.0
const BLUE_POCKET_Y_MIN: float = 260.0
const RED_DEPLOY_Y_MIN: float = 114.0
const RED_DEPLOY_Y_MAX: float = 348.0
const RED_POCKET_Y_MAX: float = 480.0

const SPELL_DEPLOY_RECT: Rect2 = Rect2(20.0, 100.0, 350.0, 540.0)
const BLUE_BASE_DEPLOY_RECT: Rect2 = Rect2(26.0, 392.0, 338.0, 234.0)
const BLUE_LEFT_POCKET_RECT: Rect2 = Rect2(26.0, 260.0, 169.0, 88.0)
const BLUE_RIGHT_POCKET_RECT: Rect2 = Rect2(195.0, 260.0, 169.0, 88.0)
const RED_BASE_DEPLOY_RECT: Rect2 = Rect2(26.0, 114.0, 338.0, 234.0)
const RED_LEFT_POCKET_RECT: Rect2 = Rect2(26.0, 392.0, 169.0, 88.0)
const RED_RIGHT_POCKET_RECT: Rect2 = Rect2(195.0, 392.0, 169.0, 88.0)

# --- Teams & Tower Slots ---
const TEAM_BLUE: int = 0
const TEAM_RED: int = 1
const TOWER_KING: String = "king"
const TOWER_PRINCESS_LEFT: String = "princess_left"
const TOWER_PRINCESS_RIGHT: String = "princess_right"

# --- Match Timers & Elixir ---
const MATCH_DURATION: float = 120.0
const DOUBLE_ELIXIR_REMAINING: float = 60.0
const OVERTIME_DURATION: float = 30.0
const MAX_ELIXIR: float = 10.0
const START_ELIXIR: float = 5.0
const ELIXIR_REGEN_NORMAL: float = 1.0 / 2.6
const ELIXIR_REGEN_DOUBLE: float = 1.0 / 1.3
const FONT_PATH: String = "res://assets/fonts/DejaVuSans-Bold.ttf"

# --- Card Deck & Balance Data ---
const CARD_ORDER: Array[String] = ["knight", "archers", "giant", "bomber", "imp_swarm", "fireball"]

const CARDS: Dictionary = {
	"knight": {
		"id": "knight",
		"name": "KNIGHT",
		"cost": 3,
		"type": "troop",
		"spawn_count": 1,
		"hp": 460.0,
		"damage": 58.0,
		"attack_interval": 1.1,
		"move_speed": 56.0,
		"attack_range": 26.0,
		"aggro_range": 115.0,
		"splash_radius": 0.0,
		"targets": "any",
		"deploy_delay": 0.8,
		"radius": 13.0,
		"projectile_type": "",
		"projectile_speed": 0.0,
		"knockback_resist": 0.0,
		"spawn_offsets": [Vector2.ZERO],
		"description": "Tough melee brawler",
	},
	"archers": {
		"id": "archers",
		"name": "ARCHERS",
		"cost": 3,
		"type": "troop",
		"spawn_count": 2,
		"hp": 155.0,
		"damage": 34.0,
		"attack_interval": 1.0,
		"move_speed": 60.0,
		"attack_range": 120.0,
		"aggro_range": 135.0,
		"splash_radius": 0.0,
		"targets": "any",
		"deploy_delay": 0.8,
		"radius": 10.0,
		"projectile_type": "arrow",
		"projectile_speed": 340.0,
		"knockback_resist": 0.0,
		"spawn_offsets": [Vector2(-14.0, 0.0), Vector2(14.0, 0.0)],
		"description": "Ranged duo support",
	},
	"giant": {
		"id": "giant",
		"name": "GIANT",
		"cost": 5,
		"type": "troop",
		"spawn_count": 1,
		"hp": 1180.0,
		"damage": 88.0,
		"attack_interval": 1.5,
		"move_speed": 40.0,
		"attack_range": 28.0,
		"aggro_range": 999.0,
		"splash_radius": 0.0,
		"targets": "buildings",
		"deploy_delay": 1.0,
		"radius": 18.0,
		"projectile_type": "",
		"projectile_speed": 0.0,
		"knockback_resist": 0.5625,
		"spawn_offsets": [Vector2.ZERO],
		"description": "Heavy tower tank",
	},
	"bomber": {
		"id": "bomber",
		"name": "BOMBER",
		"cost": 3,
		"type": "troop",
		"spawn_count": 1,
		"hp": 175.0,
		"damage": 72.0,
		"attack_interval": 1.5,
		"move_speed": 58.0,
		"attack_range": 105.0,
		"aggro_range": 130.0,
		"splash_radius": 44.0,
		"targets": "any",
		"deploy_delay": 0.8,
		"radius": 11.0,
		"projectile_type": "bomb",
		"projectile_speed": 240.0,
		"knockback_resist": 0.0,
		"spawn_offsets": [Vector2.ZERO],
		"description": "Splash bomb thrower",
	},
	"imp_swarm": {
		"id": "imp_swarm",
		"name": "GOBLINS",
		"cost": 2,
		"type": "troop",
		"spawn_count": 3,
		"hp": 95.0,
		"damage": 28.0,
		"attack_interval": 0.9,
		"move_speed": 88.0,
		"attack_range": 22.0,
		"aggro_range": 115.0,
		"splash_radius": 0.0,
		"targets": "any",
		"deploy_delay": 0.6,
		"radius": 9.0,
		"projectile_type": "",
		"projectile_speed": 0.0,
		"knockback_resist": 0.0,
		"spawn_offsets": [Vector2(0.0, -12.0), Vector2(-14.0, 10.0), Vector2(14.0, 10.0)],
		"description": "Fast 3-unit swarm",
	},
	"fireball": {
		"id": "fireball",
		"name": "FIREBALL",
		"cost": 4,
		"type": "spell",
		"spawn_count": 0,
		"hp": 0.0,
		"damage": 220.0,
		"tower_damage": 90.0,
		"attack_interval": 0.0,
		"move_speed": 0.0,
		"attack_range": 999.0,
		"aggro_range": 0.0,
		"splash_radius": 66.0,
		"targets": "any",
		"deploy_delay": 0.0,
		"radius": 66.0,
		"flight_time": 0.45,
		"knockback": 32.0,
		"giant_knockback": 14.0,
		"projectile_type": "fireball",
		"projectile_speed": 0.0,
		"spawn_offsets": [],
		"description": "Fiery area blast",
	},
}

# --- Crown Tower Stats & Symmetric Layout ---
const TOWER_STATS: Dictionary = {
	"princess": {
		"max_hp": 950.0,
		"damage": 42.0,
		"attack_interval": 0.85,
		"range": 148.0,
		"attack_range": 148.0,
		"projectile_speed": 380.0,
		"radius": 24.0,
		"projectile_type": "tower_arrow",
		"starts_awake": true,
		"crowns_value": 1,
	},
	"king": {
		"max_hp": 1600.0,
		"damage": 52.0,
		"attack_interval": 1.00,
		"range": 160.0,
		"attack_range": 160.0,
		"projectile_speed": 360.0,
		"radius": 30.0,
		"projectile_type": "king_cannon",
		"starts_awake": false,
		"crowns_value": 3,
	},
}

const TOWER_LAYOUT: Dictionary = {
	TEAM_BLUE: {
		TOWER_KING: Vector2(195.0, 606.0),
		TOWER_PRINCESS_LEFT: Vector2(104.0, 528.0),
		TOWER_PRINCESS_RIGHT: Vector2(286.0, 528.0),
	},
	TEAM_RED: {
		TOWER_KING: Vector2(195.0, 134.0),
		TOWER_PRINCESS_LEFT: Vector2(104.0, 212.0),
		TOWER_PRINCESS_RIGHT: Vector2(286.0, 212.0),
	},
}


static func get_card(card_id: String) -> Dictionary:
	return CARDS.get(card_id, {})


static func get_tower_stats(tower_slot: String) -> Dictionary:
	if tower_slot == TOWER_KING:
		return TOWER_STATS["king"]
	if tower_slot == TOWER_PRINCESS_LEFT or tower_slot == TOWER_PRINCESS_RIGHT or tower_slot == "princess":
		return TOWER_STATS["princess"]
	return {}


static func get_tower_pos(team: int, tower_slot: String) -> Vector2:
	var team_layout: Dictionary = TOWER_LAYOUT.get(team, {})
	if team_layout.has(tower_slot):
		return team_layout[tower_slot]
	return Vector2(CENTER_X, RIVER_CENTER_Y)


static func is_on_bridge(pos: Vector2) -> bool:
	if pos.y < BRIDGE_TOP_Y or pos.y > BRIDGE_BOTTOM_Y:
		return false
	return absf(pos.x - LEFT_LANE_X) <= BRIDGE_HALF_W or absf(pos.x - RIGHT_LANE_X) <= BRIDGE_HALF_W


static func is_in_river(pos: Vector2) -> bool:
	if pos.y < RIVER_TOP_Y or pos.y > RIVER_BOTTOM_Y:
		return false
	return not is_on_bridge(pos)


static func get_nearest_bridge_x(x: float) -> float:
	if absf(x - LEFT_LANE_X) <= absf(x - RIGHT_LANE_X):
		return LEFT_LANE_X
	return RIGHT_LANE_X


static func get_valid_deploy_rects(
	team: int,
	card_id: String,
	enemy_left_down: bool,
	enemy_right_down: bool
) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var card: Dictionary = get_card(card_id)
	if card.get("type", "") == "spell":
		rects.append(SPELL_DEPLOY_RECT)
		return rects

	if team == TEAM_BLUE:
		rects.append(BLUE_BASE_DEPLOY_RECT)
		if enemy_left_down:
			rects.append(BLUE_LEFT_POCKET_RECT)
		if enemy_right_down:
			rects.append(BLUE_RIGHT_POCKET_RECT)
	else:
		rects.append(RED_BASE_DEPLOY_RECT)
		if enemy_left_down:
			rects.append(RED_LEFT_POCKET_RECT)
		if enemy_right_down:
			rects.append(RED_RIGHT_POCKET_RECT)
	return rects


static func is_valid_deploy_pos(
	team: int,
	card_id: String,
	pos: Vector2,
	enemy_left_down: bool,
	enemy_right_down: bool
) -> bool:
	var card: Dictionary = get_card(card_id)
	if card.is_empty():
		return false
	if card.get("type", "") != "spell":
		# Ground troops can never be deployed into the river/bridge strip (y: 350..390).
		if pos.y >= BRIDGE_TOP_Y and pos.y <= BRIDGE_BOTTOM_Y:
			return false
	var rects: Array[Rect2] = get_valid_deploy_rects(team, card_id, enemy_left_down, enemy_right_down)
	for rect: Rect2 in rects:
		if _rect_contains_inclusive(rect, pos):
			return true
	return false


static func clamp_to_valid_deploy(
	team: int,
	card_id: String,
	pos: Vector2,
	enemy_left_down: bool,
	enemy_right_down: bool
) -> Vector2:
	var rects: Array[Rect2] = get_valid_deploy_rects(team, card_id, enemy_left_down, enemy_right_down)
	if rects.is_empty():
		return pos
	var best_pos: Vector2 = pos
	var best_dist_sq: float = INF
	for rect: Rect2 in rects:
		var candidate: Vector2 = Vector2(
			clampf(pos.x, rect.position.x, rect.end.x),
			clampf(pos.y, rect.position.y, rect.end.y)
		)
		var dist_sq: float = pos.distance_squared_to(candidate)
		if dist_sq < best_dist_sq:
			best_dist_sq = dist_sq
			best_pos = candidate
	return best_pos


static func _rect_contains_inclusive(rect: Rect2, pos: Vector2) -> bool:
	return (
		pos.x >= rect.position.x
		and pos.x <= rect.end.x
		and pos.y >= rect.position.y
		and pos.y <= rect.end.y
	)
