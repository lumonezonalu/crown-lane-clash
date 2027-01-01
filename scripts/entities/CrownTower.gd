class_name CrownTower
extends Node2D

## Crown Tower entity (Princess Left/Right & King Tower) for Blue and Red teams.
## King Tower starts dormant and wakes up when damaged or when a friendly Princess falls.

signal destroyed(tower: CrownTower)
signal damaged(tower: CrownTower, amount: float)
signal woke_up(tower: CrownTower)

var team: int = GameConfig.TEAM_BLUE
var tower_slot: String = GameConfig.TOWER_PRINCESS_LEFT
var hp: float = 950.0
var max_hp: float = 950.0
var damage: float = 42.0
var attack_interval: float = 0.85
var attack_range: float = 148.0
var radius: float = 24.0
var projectile_speed: float = 380.0
var projectile_type: String = "tower_arrow"
var is_awake: bool = true
var is_destroyed: bool = false

var aim_dir: Vector2 = Vector2.UP
var aim_angle: float = -PI * 0.5
var recoil: float = 0.0
var hit_flash: float = 0.0
var anim_time: float = 0.0

var _attack_cooldown: float = 0.0
var _target: Unit = null


func setup(p_team: int, p_slot: String) -> void:
	team = p_team
	tower_slot = p_slot
	var stats: Dictionary = GameConfig.get_tower_stats(p_slot)
	max_hp = float(stats.get("max_hp", 950.0))
	hp = max_hp
	damage = float(stats.get("damage", 42.0))
	attack_interval = float(stats.get("attack_interval", 0.85))
	attack_range = float(stats.get("range", 148.0))
	radius = float(stats.get("radius", 24.0))
	projectile_speed = float(stats.get("projectile_speed", 380.0))
	projectile_type = String(stats.get("projectile_type", "tower_arrow"))
	is_awake = bool(stats.get("starts_awake", p_slot != GameConfig.TOWER_KING))
	is_destroyed = false

	position = GameConfig.get_tower_pos(team, tower_slot)
	aim_dir = Vector2.UP if team == GameConfig.TEAM_BLUE else Vector2.DOWN
	aim_angle = aim_dir.angle()
	recoil = 0.0
	hit_flash = 0.0
	anim_time = 0.0
	_attack_cooldown = 0.2
	_target = null
	queue_redraw()


func take_damage(amount: float) -> float:
	if is_destroyed or amount <= 0.0:
		return 0.0

	if tower_slot == GameConfig.TOWER_KING and not is_awake:
		wake_up()

	var actual: float = minf(hp, amount)
	hp = maxf(0.0, hp - amount)
	hit_flash = 1.0
	damaged.emit(self, actual)

	if hp <= 0.0 and not is_destroyed:
		is_destroyed = true
		_target = null
		destroyed.emit(self)

	queue_redraw()
	return actual


func apply_damage(amount: float) -> float:
	return take_damage(amount)


func wake_up() -> void:
	if is_destroyed or is_awake:
		return
	is_awake = true
	_attack_cooldown = minf(_attack_cooldown, 0.25)
	woke_up.emit(self)
	queue_redraw()


func get_hp_ratio() -> float:
	if max_hp <= 0.0:
		return 0.0
	return clampf(hp / max_hp, 0.0, 1.0)


func step_combat(dt: float, enemies: Array, spawn_proj_cb: Callable) -> void:
	anim_time += dt
	recoil = maxf(0.0, recoil - dt * 4.5)
	hit_flash = maxf(0.0, hit_flash - dt * 4.5)

	if is_destroyed:
		queue_redraw()
		return

	if not is_awake:
		queue_redraw()
		return

	_attack_cooldown = maxf(0.0, _attack_cooldown - dt)

	# Keep locked target while valid and still within tower range.
	if not _is_unit_targetable(_target):
		_target = _find_nearest_enemy(enemies)

	if _target != null:
		var delta_vec: Vector2 = _target.position - position
		if delta_vec.length_squared() > 0.001:
			aim_dir = delta_vec.normalized()
			aim_angle = aim_dir.angle()
		if _attack_cooldown <= 0.0:
			_attack_cooldown = attack_interval
			recoil = 1.0
			if spawn_proj_cb.is_valid():
				spawn_proj_cb.call(self, _target)

	queue_redraw()


func _is_unit_targetable(u: Unit) -> bool:
	if u == null or not is_instance_valid(u):
		return false
	if u.is_dead or u.team == team:
		return false
	return position.distance_to(u.position) <= attack_range + u.radius


func _find_nearest_enemy(enemies: Array) -> Unit:
	var best: Unit = null
	var best_dist_sq: float = INF
	for item in enemies:
		if not (item is Unit):
			continue
		var u: Unit = item as Unit
		if u == null or not is_instance_valid(u) or u.is_dead or u.team == team:
			continue
		var reach: float = attack_range + u.radius
		var d_sq: float = position.distance_squared_to(u.position)
		if d_sq <= reach * reach and d_sq < best_dist_sq:
			best_dist_sq = d_sq
			best = u
	return best


func _draw() -> void:
	TowerRenderer.draw_tower(
		self,
		tower_slot,
		team,
		Vector2.ZERO,
		radius,
		hp,
		max_hp,
		is_awake,
		is_destroyed,
		aim_dir,
		recoil,
		hit_flash,
		anim_time,
		UITheme.get_font()
	)
