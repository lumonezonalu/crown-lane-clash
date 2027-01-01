class_name Unit
extends Node2D

## Troop unit entity supporting all 5 archetypes (knight, archers, giant, bomber, imp_swarm)
## with deploy countdown, bridge-crossing river avoidance, separation, knockback, and combat.

signal died(unit: Unit)

var card_id: String = "knight"
var team: int = GameConfig.TEAM_BLUE
var hp: float = 460.0
var max_hp: float = 460.0
var damage: float = 58.0
var attack_interval: float = 1.1
var move_speed: float = 56.0
var attack_range: float = 26.0
var aggro_range: float = 115.0
var splash_radius: float = 0.0
var radius: float = 13.0
var targets_buildings_only: bool = false
var deploy_timer: float = 0.8
var deploy_duration: float = 0.8
var is_dead: bool = false
var facing_dir: Vector2 = Vector2.UP

var projectile_type: String = ""
var projectile_speed: float = 0.0
var knockback_resist: float = 0.0

var anim_phase: float = 0.0
var attack_pulse: float = 0.0
var hit_flash: float = 0.0

var _attack_cooldown: float = 0.0
var _knockback_vel: Vector2 = Vector2.ZERO
var _knockback_decel: float = 0.0
var _locked_target: Node2D = null


func setup(p_card_id: String, p_team: int, p_pos: Vector2) -> void:
	card_id = p_card_id
	team = p_team
	var cfg: Dictionary = GameConfig.get_card(p_card_id)
	max_hp = float(cfg.get("hp", 300.0))
	hp = max_hp
	damage = float(cfg.get("damage", 40.0))
	attack_interval = float(cfg.get("attack_interval", 1.1))
	move_speed = float(cfg.get("move_speed", 56.0))
	attack_range = float(cfg.get("attack_range", 26.0))
	aggro_range = float(cfg.get("aggro_range", 115.0))
	splash_radius = float(cfg.get("splash_radius", 0.0))
	radius = float(cfg.get("radius", 12.0))
	targets_buildings_only = (String(cfg.get("targets", "any")) == "buildings")
	deploy_duration = maxf(0.05, float(cfg.get("deploy_delay", 0.8)))
	deploy_timer = deploy_duration
	projectile_type = String(cfg.get("projectile_type", ""))
	projectile_speed = float(cfg.get("projectile_speed", 0.0))
	knockback_resist = clampf(float(cfg.get("knockback_resist", 0.0)), 0.0, 0.95)

	is_dead = false
	facing_dir = Vector2.UP if team == GameConfig.TEAM_BLUE else Vector2.DOWN
	position = _sanitize_ground_pos(p_pos, p_pos)
	anim_phase = 0.0
	attack_pulse = 0.0
	hit_flash = 0.0
	_attack_cooldown = 0.0
	_knockback_vel = Vector2.ZERO
	_knockback_decel = 0.0
	_locked_target = null
	queue_redraw()


func take_damage(amount: float) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	var actual: float = minf(hp, amount)
	hp = maxf(0.0, hp - amount)
	hit_flash = 1.0
	if hp <= 0.0 and not is_dead:
		is_dead = true
		_locked_target = null
		died.emit(self)
	queue_redraw()
	return actual


func apply_knockback(impulse: Vector2) -> void:
	if is_dead or impulse.length_squared() < 0.001:
		return
	var effective: Vector2 = impulse * (1.0 - knockback_resist)
	if effective.length_squared() < 0.01:
		return
	# Immediate impact jolt + smooth glide for remaining knockback distance.
	var immediate_step: Vector2 = effective * 0.35
	position = _sanitize_ground_pos(position + immediate_step, position)
	var glide_dist: Vector2 = effective * 0.65
	var glide_dur: float = 0.16
	_knockback_vel = (glide_dist * 2.0) / glide_dur
	_knockback_decel = _knockback_vel.length() / glide_dur
	# Knockback briefly resets target lock so troops re-evaluate cleanly.
	_locked_target = null
	queue_redraw()


func is_deploying() -> bool:
	return deploy_timer > 0.0


func step_ai(
	dt: float,
	enemy_units: Array,
	enemy_towers: Array,
	all_units: Array,
	all_towers: Array,
	attack_cb: Callable
) -> void:
	if is_dead:
		return

	hit_flash = maxf(0.0, hit_flash - dt * 5.0)
	attack_pulse = maxf(0.0, attack_pulse - dt * 4.2)

	# Process active knockback glide first (respects river & arena bounds).
	if _knockback_vel.length_squared() > 1.0:
		var kb_next: Vector2 = position + _knockback_vel * dt
		kb_next = _resolve_tower_collisions(kb_next, all_towers)
		position = _sanitize_ground_pos(kb_next, position)
		_knockback_vel = _knockback_vel.move_toward(Vector2.ZERO, maxf(180.0, _knockback_decel) * dt)

	# Deploy countdown: unit cannot march or attack until summoned.
	if deploy_timer > 0.0:
		deploy_timer = maxf(0.0, deploy_timer - dt)
		queue_redraw()
		return

	_attack_cooldown = maxf(0.0, _attack_cooldown - dt)

	var target: Node2D = _acquire_target(enemy_units, enemy_towers)
	_locked_target = target

	if target == null:
		queue_redraw()
		return

	if _is_in_attack_range(target):
		var to_t: Vector2 = target.position - position
		if to_t.length_squared() > 0.001:
			facing_dir = to_t.normalized()
		if _attack_cooldown <= 0.0:
			_attack_cooldown = attack_interval
			attack_pulse = 1.0
			if attack_cb.is_valid():
				attack_cb.call(self, target)
	else:
		_step_movement(dt, target, all_units, all_towers)

	queue_redraw()


func _acquire_target(enemy_units: Array, enemy_towers: Array) -> Node2D:
	if targets_buildings_only:
		# Giants strictly target enemy Crown Towers and ignore enemy troops.
		if _is_valid_tower_target(_locked_target) and _is_in_attack_range(_locked_target):
			return _locked_target
		return _find_nearest_enemy_tower(enemy_towers)

	# Stay locked on current valid target while actively in attack range.
	if _is_valid_any_target(_locked_target) and _is_in_attack_range(_locked_target):
		return _locked_target

	# Engage nearby opposing troops within aggro radius.
	var near_unit: Unit = _find_nearest_enemy_unit(enemy_units, aggro_range)
	if near_unit != null:
		return near_unit

	# Otherwise march toward the nearest alive enemy Crown Tower.
	return _find_nearest_enemy_tower(enemy_towers)


func _is_valid_tower_target(node: Node2D) -> bool:
	if node == null or not is_instance_valid(node):
		return false
	if node is CrownTower:
		var t: CrownTower = node as CrownTower
		return not t.is_destroyed and t.team != team
	return false


func _is_valid_any_target(node: Node2D) -> bool:
	if node == null or not is_instance_valid(node):
		return false
	if node is Unit:
		var u: Unit = node as Unit
		return not u.is_dead and u.team != team
	if node is CrownTower:
		var t: CrownTower = node as CrownTower
		return not t.is_destroyed and t.team != team
	return false


func _get_target_radius(node: Node2D) -> float:
	if node is CrownTower:
		return (node as CrownTower).radius
	if node is Unit:
		return (node as Unit).radius
	return 10.0


func _is_in_attack_range(target: Node2D) -> bool:
	var reach: float = attack_range + _get_target_radius(target)
	return position.distance_squared_to(target.position) <= reach * reach


func _find_nearest_enemy_unit(enemy_units: Array, max_range: float) -> Unit:
	var best: Unit = null
	var best_dist_sq: float = max_range * max_range
	for item in enemy_units:
		if not (item is Unit):
			continue
		var u: Unit = item as Unit
		if u == null or not is_instance_valid(u) or u.is_dead or u.team == team:
			continue
		var d_sq: float = position.distance_squared_to(u.position)
		if d_sq <= best_dist_sq:
			best_dist_sq = d_sq
			best = u
	return best


func _find_nearest_enemy_tower(enemy_towers: Array) -> CrownTower:
	var best: CrownTower = null
	var best_dist_sq: float = INF
	for item in enemy_towers:
		if not (item is CrownTower):
			continue
		var t: CrownTower = item as CrownTower
		if t == null or not is_instance_valid(t) or t.is_destroyed or t.team == team:
			continue
		var d_sq: float = position.distance_squared_to(t.position)
		if d_sq < best_dist_sq:
			best_dist_sq = d_sq
			best = t
	return best


func _step_movement(dt: float, target: Node2D, all_units: Array, all_towers: Array) -> void:
	var waypoint: Vector2 = _compute_bridge_waypoint(target.position)
	var to_goal: Vector2 = waypoint - position
	var desired_dir: Vector2 = to_goal.normalized() if to_goal.length_squared() > 0.001 else facing_dir
	facing_dir = desired_dir

	var move_vec: Vector2 = desired_dir * move_speed * dt
	var sep_vec: Vector2 = _compute_separation(dt, all_units)

	var next_pos: Vector2 = position + move_vec + sep_vec
	next_pos = _resolve_tower_collisions(next_pos, all_towers)
	position = _sanitize_ground_pos(next_pos, position)
	anim_phase += dt * (move_speed / 46.0)


func _compute_bridge_waypoint(goal: Vector2) -> Vector2:
	var self_above: bool = position.y < GameConfig.RIVER_TOP_Y
	var self_below: bool = position.y > GameConfig.RIVER_BOTTOM_Y
	var goal_above: bool = goal.y < GameConfig.RIVER_CENTER_Y
	var goal_below: bool = goal.y >= GameConfig.RIVER_CENTER_Y

	# Already inside the bridge river band -> funnel straight across onto destination bank.
	if not self_above and not self_below:
		var bx_mid: float = GameConfig.get_nearest_bridge_x(position.x)
		var exit_y: float = (GameConfig.BRIDGE_TOP_Y - 10.0) if goal_above else (GameConfig.BRIDGE_BOTTOM_Y + 10.0)
		var clamped_x: float = clampf(position.x, bx_mid - 16.0, bx_mid + 16.0)
		return Vector2(clamped_x, exit_y)

	# Need to cross river to reach target on opposite bank.
	if (self_below and goal_above) or (self_above and goal_below):
		var bx: float = GameConfig.get_nearest_bridge_x(position.x)
		if self_below:
			if absf(position.x - bx) > 16.0:
				return Vector2(bx, GameConfig.BRIDGE_BOTTOM_Y + 4.0)
			return Vector2(bx, GameConfig.BRIDGE_TOP_Y - 10.0)
		else:
			if absf(position.x - bx) > 16.0:
				return Vector2(bx, GameConfig.BRIDGE_TOP_Y - 4.0)
			return Vector2(bx, GameConfig.BRIDGE_BOTTOM_Y + 10.0)

	return goal


func _compute_separation(dt: float, all_units: Array) -> Vector2:
	var push: Vector2 = Vector2.ZERO
	var weight_scale: float = 0.35 if card_id == "giant" else 1.0
	for item in all_units:
		if not (item is Unit):
			continue
		var other: Unit = item as Unit
		if other == self or other == null or not is_instance_valid(other) or other.is_dead:
			continue
		var diff: Vector2 = position - other.position
		var min_sep: float = radius + other.radius + 3.0
		var d_sq: float = diff.length_squared()
		if d_sq < min_sep * min_sep:
			if d_sq < 0.01:
				var fallback_ang: float = float(get_instance_id() % 360) * (TAU / 360.0)
				diff = Vector2(cos(fallback_ang), sin(fallback_ang))
				d_sq = 1.0
			var d: float = sqrt(d_sq)
			var overlap: float = min_sep - d
			push += (diff / d) * overlap * 3.4 * weight_scale * dt
	var max_push: float = move_speed * 0.75 * dt
	if push.length() > max_push:
		push = push.normalized() * max_push
	return push


func _resolve_tower_collisions(candidate: Vector2, all_towers: Array) -> Vector2:
	var p: Vector2 = candidate
	for item in all_towers:
		if not (item is CrownTower):
			continue
		var t: CrownTower = item as CrownTower
		if t == null or not is_instance_valid(t) or t.is_destroyed:
			continue
		var min_dist: float = t.radius + radius + 2.0
		var diff: Vector2 = p - t.position
		var d_sq: float = diff.length_squared()
		if d_sq < min_dist * min_dist:
			var dir: Vector2 = (diff / sqrt(d_sq)) if d_sq > 0.001 else (Vector2.UP if team == GameConfig.TEAM_BLUE else Vector2.DOWN)
			p = t.position + dir * min_dist
	return p


func _sanitize_ground_pos(candidate: Vector2, fallback: Vector2) -> Vector2:
	var pad: float = radius + 2.0
	var p: Vector2 = Vector2(
		clampf(candidate.x, GameConfig.ARENA_RECT.position.x + pad, GameConfig.ARENA_RECT.end.x - pad),
		clampf(candidate.y, GameConfig.ARENA_RECT.position.y + pad, GameConfig.ARENA_RECT.end.y - pad)
	)
	if GameConfig.is_in_river(p):
		# If previously on a bridge, constrain X to bridge deck so units never slip into water.
		if GameConfig.is_on_bridge(fallback):
			var bx: float = GameConfig.get_nearest_bridge_x(fallback.x)
			var half_deck: float = maxf(6.0, GameConfig.BRIDGE_HALF_W - radius * 0.4)
			p.x = clampf(p.x, bx - half_deck, bx + half_deck)
		else:
			# Keep unit cleanly on its current riverbank while sliding along X toward bridge.
			if fallback.y < GameConfig.RIVER_CENTER_Y:
				p.y = GameConfig.RIVER_TOP_Y - 2.0
			else:
				p.y = GameConfig.RIVER_BOTTOM_Y + 2.0
	return p


func _draw() -> void:
	var deploy_prog: float = 1.0 - clampf(deploy_timer / maxf(0.05, deploy_duration), 0.0, 1.0)
	UnitRenderer.draw_unit(
		self,
		card_id,
		team,
		Vector2.ZERO,
		facing_dir,
		anim_phase,
		attack_pulse,
		hit_flash,
		deploy_prog,
		1.0
	)
	# Crisp mini HP bar above damaged units (or always for Giant tank).
	if hp < max_hp or card_id == "giant":
		var bar_w: float = 34.0 if card_id == "giant" else 22.0
		var bar_h: float = 5.5 if card_id == "giant" else 4.5
		var y_off: float = -(radius + 13.0)
		SupercellDraw.draw_hp_bar(
			self,
			Vector2(0.0, y_off),
			bar_w,
			bar_h,
			hp / maxf(1.0, max_hp),
			team,
			false
		)
