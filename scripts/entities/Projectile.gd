class_name Projectile
extends Node2D

## Targeted and parabolic spell projectile entity (arrow, tower_arrow, king_cannon, bomb, fireball).

var proj_type: String = "arrow"
var team: int = GameConfig.TEAM_BLUE
var damage: float = 34.0
var tower_damage: float = 34.0
var splash_radius: float = 0.0
var knockback: float = 0.0
var is_finished: bool = false

var _is_spell: bool = false
var _start_pos: Vector2 = Vector2.ZERO
var _target_pos: Vector2 = Vector2.ZERO
var _target_node: Node2D = null
var _speed: float = 340.0
var _flight_time: float = 0.45
var _elapsed: float = 0.0
var _velocity: Vector2 = Vector2.UP
var _arc_height: float = 0.0
var _peak_arc: float = 0.0
var _visual_radius: float = 4.5


func setup_targeted(
	p_type: String,
	p_team: int,
	start_pos: Vector2,
	target_node: Node2D,
	p_damage: float,
	p_speed: float,
	p_splash: float = 0.0
) -> void:
	proj_type = p_type
	team = p_team
	_is_spell = false
	_start_pos = start_pos
	position = start_pos
	_target_node = target_node
	_target_pos = target_node.position if (target_node != null and is_instance_valid(target_node)) else start_pos
	damage = p_damage
	tower_damage = p_damage
	_speed = maxf(60.0, p_speed)
	splash_radius = maxf(0.0, p_splash)
	knockback = 0.0
	is_finished = false
	_elapsed = 0.0
	_arc_height = 0.0

	var dist: float = _start_pos.distance_to(_target_pos)
	_flight_time = maxf(0.05, dist / _speed)
	match proj_type:
		"bomb":
			_peak_arc = clampf(dist * 0.30, 22.0, 56.0)
			_visual_radius = 6.2
		"king_cannon":
			_peak_arc = clampf(dist * 0.12, 10.0, 26.0)
			_visual_radius = 6.5
		_:
			_peak_arc = clampf(dist * 0.08, 6.0, 18.0)
			_visual_radius = 4.2

	var delta_v: Vector2 = _target_pos - _start_pos
	_velocity = delta_v.normalized() * _speed if delta_v.length_squared() > 0.001 else (Vector2.UP if team == GameConfig.TEAM_BLUE else Vector2.DOWN) * _speed
	queue_redraw()


func setup_spell(
	p_type: String,
	p_team: int,
	start_pos: Vector2,
	target_pos: Vector2,
	p_troop_dmg: float,
	p_tower_dmg: float,
	p_radius: float,
	p_knockback: float,
	p_flight_time: float
) -> void:
	proj_type = p_type
	team = p_team
	_is_spell = true
	_start_pos = start_pos
	position = start_pos
	_target_node = null
	_target_pos = target_pos
	damage = p_troop_dmg
	tower_damage = p_tower_dmg
	splash_radius = maxf(0.0, p_radius)
	knockback = maxf(0.0, p_knockback)
	_flight_time = maxf(0.05, p_flight_time)
	is_finished = false
	_elapsed = 0.0
	_arc_height = 0.0

	var dist: float = _start_pos.distance_to(_target_pos)
	_peak_arc = clampf(dist * 0.34, 48.0, 115.0)
	_visual_radius = 14.0
	_velocity = (_target_pos - _start_pos) / _flight_time
	queue_redraw()


func step_flight(dt: float, impact_cb: Callable) -> void:
	if is_finished:
		return

	_elapsed += dt

	if _is_spell:
		var t: float = clampf(_elapsed / _flight_time, 0.0, 1.0)
		var prev_pos: Vector2 = position
		position = _start_pos.lerp(_target_pos, t)
		_arc_height = 4.0 * _peak_arc * t * (1.0 - t)
		if dt > 0.0001:
			_velocity = (position - prev_pos) / dt
		if t >= 1.0:
			is_finished = true
			_arc_height = 0.0
			if impact_cb.is_valid():
				impact_cb.call(self, _target_pos, null)
		queue_redraw()
		return

	# Track moving target cleanly while alive; null-safe if target dies mid-flight.
	if _target_node != null and is_instance_valid(_target_node):
		var alive: bool = false
		if _target_node is Unit:
			alive = not (_target_node as Unit).is_dead
		elif _target_node is CrownTower:
			alive = not (_target_node as CrownTower).is_destroyed
		if alive:
			_target_pos = _target_node.position
		else:
			_target_node = null

	var to_target: Vector2 = _target_pos - position
	var dist: float = to_target.length()
	var step_dist: float = _speed * dt
	if dist <= step_dist + 4.0:
		position = _target_pos
		_arc_height = 0.0
		is_finished = true
		if impact_cb.is_valid():
			impact_cb.call(self, _target_pos, _target_node)
	else:
		var dir: Vector2 = to_target / dist
		_velocity = dir * _speed
		position += dir * step_dist
		var total_dist: float = maxf(1.0, _start_pos.distance_to(_target_pos))
		var progress: float = clampf(1.0 - (dist / total_dist), 0.0, 1.0)
		_arc_height = 4.0 * _peak_arc * progress * (1.0 - progress)

	queue_redraw()


func _draw() -> void:
	if is_finished:
		return
	UnitRenderer.draw_projectile(
		self,
		proj_type,
		team,
		Vector2.ZERO,
		_velocity,
		_arc_height,
		_visual_radius,
		_elapsed
	)
