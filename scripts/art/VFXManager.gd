class_name VFXManager
extends Node2D

## Lightweight batched _process / _draw stylized Supercell VFX & screen shake manager.
## Strictly implements all PRD Section 6.3 methods with zero per-particle node allocations
## and zero OS font usage (strictly UITheme.get_font()).

const MAX_RINGS: int = 40
const MAX_SPARKS: int = 120
const MAX_PUFFS: int = 90
const MAX_DEBRIS: int = 64
const MAX_SCORCHES: int = 12
const MAX_CROWNS: int = 12
const MAX_TEXTS: int = 36
const MAX_SLASHES: int = 24

var _rings: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
var _puffs: Array[Dictionary] = []
var _debris: Array[Dictionary] = []
var _scorches: Array[Dictionary] = []
var _crowns: Array[Dictionary] = []
var _texts: Array[Dictionary] = []
var _slashes: Array[Dictionary] = []

var _shake_amp: float = 0.0
var _shake_dur: float = 0.0
var _shake_timer: float = 0.0
var _shake_offset: Vector2 = Vector2.ZERO
var _time: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	set_process(true)


func _process(delta: float) -> void:
	_time += delta
	var has_active: bool = false

	# Update screen shake
	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		var decay: float = (_shake_timer / maxf(0.001, _shake_dur))
		var cur_amp: float = _shake_amp * decay * decay
		_shake_offset = Vector2(
			sin(_time * 68.0) * cur_amp + _rng.randf_range(-0.35, 0.35) * cur_amp,
			cos(_time * 79.0) * cur_amp + _rng.randf_range(-0.35, 0.35) * cur_amp
		)
		has_active = true
	else:
		_shake_offset = Vector2.ZERO

	# Update scorch marks (fade slowly)
	if _step_list(_scorches, delta):
		has_active = true

	# Update expanding rings
	if _step_list(_rings, delta):
		has_active = true

	# Update melee slash arcs
	if _step_list(_slashes, delta):
		has_active = true

	# Update cartoon puffs
	for i in range(_puffs.size() - 1, -1, -1):
		var p: Dictionary = _puffs[i]
		p["age"] = float(p["age"]) + delta
		if float(p["age"]) >= float(p["life"]):
			_puffs.remove_at(i)
		else:
			p["pos"] = Vector2(p["pos"]) + Vector2(p["vel"]) * delta
			p["vel"] = Vector2(p["vel"]) * pow(0.18, delta)
			has_active = true

	# Update sparks
	for i in range(_sparks.size() - 1, -1, -1):
		var sp: Dictionary = _sparks[i]
		sp["age"] = float(sp["age"]) + delta
		if float(sp["age"]) >= float(sp["life"]):
			_sparks.remove_at(i)
		else:
			sp["pos"] = Vector2(sp["pos"]) + Vector2(sp["vel"]) * delta
			sp["vel"] = Vector2(sp["vel"]) * pow(0.08, delta)
			has_active = true

	# Update 2.5D bouncing stone debris
	for i in range(_debris.size() - 1, -1, -1):
		var d: Dictionary = _debris[i]
		d["age"] = float(d["age"]) + delta
		if float(d["age"]) >= float(d["life"]):
			_debris.remove_at(i)
		else:
			d["pos"] = Vector2(d["pos"]) + Vector2(d["vel"]) * delta
			var vz: float = float(d["vz"]) - 420.0 * delta
			var z: float = float(d["z"]) + vz * delta
			if z < 0.0:
				z = 0.0
				vz = absf(vz) * 0.42
				d["vel"] = Vector2(d["vel"]) * 0.65
			d["z"] = z
			d["vz"] = vz
			d["rot"] = float(d["rot"]) + float(d["rot_spd"]) * delta
			has_active = true

	# Update celebration crowns
	for i in range(_crowns.size() - 1, -1, -1):
		var c: Dictionary = _crowns[i]
		c["age"] = float(c["age"]) + delta
		if float(c["age"]) >= float(c["life"]):
			_crowns.remove_at(i)
		else:
			c["pos"] = Vector2(c["pos"]) + Vector2(c["vel"]) * delta
			c["vel"] = Vector2(c["vel"]) * pow(0.28, delta)
			has_active = true

	# Update floating damage / callout texts
	for i in range(_texts.size() - 1, -1, -1):
		var t: Dictionary = _texts[i]
		t["age"] = float(t["age"]) + delta
		if float(t["age"]) >= float(t["life"]):
			_texts.remove_at(i)
		else:
			t["pos"] = Vector2(t["pos"]) + Vector2(t["vel"]) * delta
			t["vel"] = Vector2(t["vel"]) * pow(0.30, delta)
			has_active = true

	if has_active:
		queue_redraw()


func _step_list(list: Array[Dictionary], delta: float) -> bool:
	var active: bool = false
	for i in range(list.size() - 1, -1, -1):
		var item: Dictionary = list[i]
		item["age"] = float(item["age"]) + delta
		if float(item["age"]) >= float(item["life"]):
			list.remove_at(i)
		else:
			active = true
	return active


## PRD Section 6.3: Team-colored portal summon ring & orbiting sparkles on card deploy.
func spawn_deploy_ring(pos: Vector2, team: int, radius: float = 28.0) -> void:
	var team_col: Color = ArtPalette.get_team_light(team)
	var accent_col: Color = ArtPalette.get_team_primary(team)
	_push_capped(_rings, MAX_RINGS, {
		"pos": pos,
		"start_r": radius * 0.25,
		"end_r": radius * 1.18,
		"color": team_col,
		"width": 4.0,
		"age": 0.0,
		"life": 0.42,
		"fill_alpha": 0.28,
	})
	_push_capped(_rings, MAX_RINGS, {
		"pos": pos,
		"start_r": radius * 0.15,
		"end_r": radius * 0.85,
		"color": Color.WHITE,
		"width": 2.2,
		"age": 0.0,
		"life": 0.28,
		"fill_alpha": 0.0,
	})
	for i in range(6):
		var ang: float = (TAU * float(i)) / 6.0 + _rng.randf_range(-0.2, 0.2)
		var spd: float = _rng.randf_range(38.0, 68.0)
		_push_capped(_sparks, MAX_SPARKS, {
			"pos": pos + Vector2(cos(ang), sin(ang)) * (radius * 0.25),
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"color": accent_col if (i % 2 == 0) else Color.WHITE,
			"size": _rng.randf_range(3.0, 4.8),
			"star": true,
			"age": 0.0,
			"life": _rng.randf_range(0.28, 0.44),
		})
	queue_redraw()


## PRD Section 6.3: Crisp cartoon starburst hit sparks.
func spawn_hit_sparks(pos: Vector2, color: Color, count: int = 6) -> void:
	_push_capped(_rings, MAX_RINGS, {
		"pos": pos,
		"start_r": 2.0,
		"end_r": 14.0,
		"color": color.lightened(0.35),
		"width": 2.8,
		"age": 0.0,
		"life": 0.18,
		"fill_alpha": 0.35,
	})
	var n: int = clampi(count, 2, 16)
	for i in range(n):
		var ang: float = _rng.randf_range(0.0, TAU)
		var spd: float = _rng.randf_range(55.0, 125.0)
		_push_capped(_sparks, MAX_SPARKS, {
			"pos": pos,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"color": Color.WHITE if (i == 0) else color,
			"size": _rng.randf_range(2.6, 5.2),
			"star": (i % 2 == 0),
			"age": 0.0,
			"life": _rng.randf_range(0.18, 0.32),
		})
	queue_redraw()


## Optional melee slash arc VFX for extra combat punch.
func spawn_melee_slash(pos: Vector2, dir: Vector2, color: Color, radius: float = 20.0) -> void:
	var ang: float = dir.angle() if dir.length_squared() > 0.001 else -PI * 0.5
	_push_capped(_slashes, MAX_SLASHES, {
		"pos": pos,
		"angle": ang,
		"radius": radius,
		"color": color,
		"age": 0.0,
		"life": 0.18,
	})
	queue_redraw()


## PRD Section 6.3: Bomber splash & epic Fireball explosion (core flash + shockwave + scorch + puffs + embers).
func spawn_splash_explosion(pos: Vector2, radius: float, is_fireball: bool = false) -> void:
	if is_fireball:
		# Lingering dark scorch crater on the grass
		_push_capped(_scorches, MAX_SCORCHES, {
			"pos": pos,
			"radius": radius * 0.72,
			"age": 0.0,
			"life": 3.4,
		})
		# Bright white-gold core flash ring
		_push_capped(_rings, MAX_RINGS, {
			"pos": pos,
			"start_r": 10.0,
			"end_r": radius * 0.78,
			"color": ArtPalette.FIRE_CORE,
			"width": 6.0,
			"age": 0.0,
			"life": 0.22,
			"fill_alpha": 0.72,
		})
		# Outer fiery orange-red shockwave
		_push_capped(_rings, MAX_RINGS, {
			"pos": pos,
			"start_r": 12.0,
			"end_r": radius * 1.12,
			"color": ArtPalette.FIRE_ORANGE,
			"width": 5.2,
			"age": 0.0,
			"life": 0.42,
			"fill_alpha": 0.26,
		})
		# Secondary gold shockwave ring
		_push_capped(_rings, MAX_RINGS, {
			"pos": pos,
			"start_r": 8.0,
			"end_r": radius * 0.96,
			"color": ArtPalette.FIRE_YELLOW,
			"width": 3.2,
			"age": 0.0,
			"life": 0.34,
			"fill_alpha": 0.0,
		})
		# Dramatic puffy cartoon fire & smoke clouds
		for i in range(12):
			var ang: float = (TAU * float(i)) / 12.0 + _rng.randf_range(-0.22, 0.22)
			var dist: float = _rng.randf_range(4.0, radius * 0.35)
			var spd: float = _rng.randf_range(55.0, 125.0)
			var col: Color = ArtPalette.FIRE_ORANGE if (i % 3 == 0) else (ArtPalette.FIRE_YELLOW if (i % 3 == 1) else ArtPalette.SMOKE_LIGHT)
			_push_capped(_puffs, MAX_PUFFS, {
				"pos": pos + Vector2(cos(ang), sin(ang)) * dist,
				"vel": Vector2(cos(ang), sin(ang)) * spd,
				"start_r": _rng.randf_range(10.0, 17.0),
				"end_r": _rng.randf_range(18.0, 28.0),
				"color": col,
				"age": 0.0,
				"life": _rng.randf_range(0.36, 0.58),
			})
		# Flying blazing embers
		for i in range(16):
			var ang: float = _rng.randf_range(0.0, TAU)
			var spd: float = _rng.randf_range(85.0, 195.0)
			_push_capped(_sparks, MAX_SPARKS, {
				"pos": pos,
				"vel": Vector2(cos(ang), sin(ang)) * spd,
				"color": ArtPalette.FIRE_YELLOW if (i % 2 == 0) else ArtPalette.FIRE_RED,
				"size": _rng.randf_range(3.5, 6.2),
				"star": (i % 3 == 0),
				"age": 0.0,
				"life": _rng.randf_range(0.30, 0.52),
			})
	else:
		# Bomber crisp cartoon blast
		_push_capped(_rings, MAX_RINGS, {
			"pos": pos,
			"start_r": 6.0,
			"end_r": radius * 1.04,
			"color": ArtPalette.FIRE_ORANGE,
			"width": 4.0,
			"age": 0.0,
			"life": 0.30,
			"fill_alpha": 0.25,
		})
		_push_capped(_rings, MAX_RINGS, {
			"pos": pos,
			"start_r": 4.0,
			"end_r": radius * 0.65,
			"color": ArtPalette.FIRE_CORE,
			"width": 3.0,
			"age": 0.0,
			"life": 0.16,
			"fill_alpha": 0.55,
		})
		for i in range(7):
			var ang: float = (TAU * float(i)) / 7.0 + _rng.randf_range(-0.2, 0.2)
			var spd: float = _rng.randf_range(38.0, 82.0)
			_push_capped(_puffs, MAX_PUFFS, {
				"pos": pos,
				"vel": Vector2(cos(ang), sin(ang)) * spd,
				"start_r": _rng.randf_range(7.0, 12.0),
				"end_r": _rng.randf_range(13.0, 20.0),
				"color": ArtPalette.SMOKE_LIGHT if (i % 2 == 0) else ArtPalette.FIRE_YELLOW,
				"age": 0.0,
				"life": _rng.randf_range(0.28, 0.44),
			})
		spawn_hit_sparks(pos, ArtPalette.FIRE_YELLOW, 8)
	queue_redraw()


## PRD Section 6.3: Dramatic tower collapse rubble burst + dust clouds + shockwave.
func spawn_tower_collapse(pos: Vector2, team: int, is_king: bool = false) -> void:
	var scale_m: float = 1.45 if is_king else 1.0
	var team_col: Color = ArtPalette.get_team_primary(team)

	_push_capped(_rings, MAX_RINGS, {
		"pos": pos,
		"start_r": 12.0,
		"end_r": 58.0 * scale_m,
		"color": ArtPalette.GOLD_BRIGHT,
		"width": 5.5,
		"age": 0.0,
		"life": 0.50,
		"fill_alpha": 0.35,
	})
	_push_capped(_rings, MAX_RINGS, {
		"pos": pos,
		"start_r": 8.0,
		"end_r": 46.0 * scale_m,
		"color": team_col,
		"width": 4.2,
		"age": 0.0,
		"life": 0.42,
		"fill_alpha": 0.20,
	})

	# Expanding thick cartoon dust cloud ring
	var puff_count: int = 16 if is_king else 11
	for i in range(puff_count):
		var ang: float = (TAU * float(i)) / float(puff_count) + _rng.randf_range(-0.18, 0.18)
		var spd: float = _rng.randf_range(45.0, 115.0) * scale_m
		_push_capped(_puffs, MAX_PUFFS, {
			"pos": pos + Vector2(cos(ang), sin(ang)) * 6.0,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"start_r": _rng.randf_range(10.0, 16.0) * scale_m,
			"end_r": _rng.randf_range(20.0, 30.0) * scale_m,
			"color": ArtPalette.SMOKE_LIGHT if (i % 2 == 0) else ArtPalette.SMOKE_DARK,
			"age": 0.0,
			"life": _rng.randf_range(0.45, 0.78),
		})

	# Flying 2.5D stone & wood rubble chunks bouncing off the ground
	var deb_count: int = 18 if is_king else 12
	for i in range(deb_count):
		var ang: float = _rng.randf_range(0.0, TAU)
		var spd: float = _rng.randf_range(42.0, 130.0) * scale_m
		var col: Color = ArtPalette.STONE_LIGHT if (i % 3 == 0) else (ArtPalette.STONE_MID if (i % 3 == 1) else team_col)
		_push_capped(_debris, MAX_DEBRIS, {
			"pos": pos + Vector2(_rng.randf_range(-10.0, 10.0), _rng.randf_range(-10.0, 10.0)),
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"z": _rng.randf_range(6.0, 18.0),
			"vz": _rng.randf_range(130.0, 220.0),
			"size": _rng.randf_range(5.0, 9.5) * (1.15 if is_king else 1.0),
			"rot": _rng.randf_range(0.0, TAU),
			"rot_spd": _rng.randf_range(-9.0, 9.0),
			"color": col,
			"age": 0.0,
			"life": _rng.randf_range(0.65, 1.05),
		})

	trigger_shake(12.0 if is_king else 8.5, 0.42 if is_king else 0.28)
	queue_redraw()


## PRD Section 6.3: Joyful golden Crown celebration pop with starburst halo & confetti!
func spawn_crown_burst(pos: Vector2, team: int) -> void:
	var team_col: Color = ArtPalette.get_team_light(team)
	_push_capped(_crowns, MAX_CROWNS, {
		"pos": pos + Vector2(0.0, -8.0),
		"vel": Vector2(0.0, -54.0),
		"size": 30.0,
		"age": 0.0,
		"life": 1.15,
	})
	for i in range(14):
		var ang: float = _rng.randf_range(0.0, TAU)
		var spd: float = _rng.randf_range(60.0, 145.0)
		_push_capped(_sparks, MAX_SPARKS, {
			"pos": pos,
			"vel": Vector2(cos(ang), sin(ang)) * spd + Vector2(0.0, -35.0),
			"color": ArtPalette.GOLD_BRIGHT if (i % 2 == 0) else team_col,
			"size": _rng.randf_range(4.0, 6.8),
			"star": true,
			"age": 0.0,
			"life": _rng.randf_range(0.45, 0.78),
		})
	queue_redraw()


## PRD Section 6.3: Crisp outlined floating damage / callout text using bundled DejaVuSans-Bold.
func spawn_floating_text(pos: Vector2, text: String, color: Color, font_size: int = 15) -> void:
	if text.is_empty():
		return
	_push_capped(_texts, MAX_TEXTS, {
		"pos": pos + Vector2(_rng.randf_range(-8.0, 8.0), -10.0),
		"vel": Vector2(0.0, -44.0),
		"text": text,
		"color": color,
		"font_size": maxi(10, font_size),
		"age": 0.0,
		"life": 0.85,
	})
	queue_redraw()


## PRD Section 6.3: Trigger screen shake (additive max amplitude).
func trigger_shake(amplitude: float, duration: float) -> void:
	if amplitude >= _shake_amp or _shake_timer <= 0.02:
		_shake_amp = maxf(0.0, amplitude)
		_shake_dur = maxf(0.05, duration)
		_shake_timer = _shake_dur


## PRD Section 6.3: Current screen shake displacement offset for WorldRoot.
func get_shake_offset() -> Vector2:
	return _shake_offset


## PRD Section 6.3: Reset all active particles, craters, crowns, texts, and screen shake.
func clear_all() -> void:
	_rings.clear()
	_sparks.clear()
	_puffs.clear()
	_debris.clear()
	_scorches.clear()
	_crowns.clear()
	_texts.clear()
	_slashes.clear()
	_shake_amp = 0.0
	_shake_dur = 0.0
	_shake_timer = 0.0
	_shake_offset = Vector2.ZERO
	queue_redraw()


func _push_capped(arr: Array[Dictionary], cap: int, item: Dictionary) -> void:
	if arr.size() >= cap:
		arr.remove_at(0)
	arr.append(item)


func _draw() -> void:
	# 1. Ground scorch craters
	for sc in _scorches:
		var t: float = clampf(float(sc["age"]) / maxf(0.001, float(sc["life"])), 0.0, 1.0)
		var alpha: float = (1.0 - t) * 0.42
		var r: float = float(sc["radius"])
		var pts: PackedVector2Array = SupercellDraw.build_ellipse_points(Vector2(sc["pos"]), r, r * 0.72, 18)
		if pts.size() >= 3:
			draw_colored_polygon(pts, Color(0.10, 0.07, 0.06, alpha))

	# 2. Expanding portal & shockwave rings
	for ring in _rings:
		var t: float = clampf(float(ring["age"]) / maxf(0.001, float(ring["life"])), 0.0, 1.0)
		var ease_t: float = 1.0 - pow(1.0 - t, 3.0)
		var r: float = lerpf(float(ring["start_r"]), float(ring["end_r"]), ease_t)
		var col: Color = ring["color"]
		var alpha: float = 1.0 - t
		var fill_a: float = float(ring["fill_alpha"]) * alpha
		if fill_a > 0.01:
			draw_circle(Vector2(ring["pos"]), r, Color(col.r, col.g, col.b, fill_a))
		draw_arc(Vector2(ring["pos"]), r, 0.0, TAU, 28, Color(col.r, col.g, col.b, alpha), maxf(1.2, float(ring["width"]) * (1.0 - t * 0.5)), true)

	# 3. Melee slash arcs
	for sl in _slashes:
		var t: float = clampf(float(sl["age"]) / maxf(0.001, float(sl["life"])), 0.0, 1.0)
		var col: Color = sl["color"]
		var ang: float = float(sl["angle"])
		var r: float = float(sl["radius"]) * lerpf(0.85, 1.15, t)
		draw_arc(Vector2(sl["pos"]), r, ang - 0.95, ang + 0.95, 14, Color(col.r, col.g, col.b, 1.0 - t), 4.5 * (1.0 - t * 0.6), true)

	# 4. Puffy cartoon smoke & fire clouds
	for p in _puffs:
		var t: float = clampf(float(p["age"]) / maxf(0.001, float(p["life"])), 0.0, 1.0)
		var ease_t: float = 1.0 - pow(1.0 - t, 2.0)
		var r: float = lerpf(float(p["start_r"]), float(p["end_r"]), ease_t)
		var col: Color = p["color"]
		var alpha: float = (1.0 - t * t) * 0.88
		var cpos: Vector2 = Vector2(p["pos"])
		draw_circle(cpos, r, Color(col.r, col.g, col.b, alpha))
		if alpha > 0.25:
			draw_arc(cpos, r, 0.0, TAU, 16, Color(ArtPalette.OUTLINE_PLUM.r, ArtPalette.OUTLINE_PLUM.g, ArtPalette.OUTLINE_PLUM.b, alpha * 0.45), 1.5, true)

	# 5. Bouncing 2.5D stone/wood rubble debris
	for d in _debris:
		var t: float = clampf(float(d["age"]) / maxf(0.001, float(d["life"])), 0.0, 1.0)
		var alpha: float = clampf((1.0 - t) * 1.4, 0.0, 1.0)
		var gpos: Vector2 = Vector2(d["pos"])
		var z: float = float(d["z"])
		var sz: float = float(d["size"])
		SupercellDraw.draw_shadow_ellipse(self, gpos, sz * 0.7, sz * 0.42, 0.22 * alpha)
		var pos_lifted: Vector2 = gpos + Vector2(0.0, -z)
		var col: Color = d["color"]
		var r_rect: Rect2 = Rect2(pos_lifted.x - sz * 0.5, pos_lifted.y - sz * 0.4, sz, sz * 0.8)
		SupercellDraw.draw_rounded_box(self, r_rect, 2.0, Color(col.r, col.g, col.b, alpha), Color(ArtPalette.OUTLINE_PLUM.r, ArtPalette.OUTLINE_PLUM.g, ArtPalette.OUTLINE_PLUM.b, alpha), 1.5, false)

	# 6. Sparks & starbursts
	for sp in _sparks:
		var t: float = clampf(float(sp["age"]) / maxf(0.001, float(sp["life"])), 0.0, 1.0)
		var col: Color = sp["color"]
		var alpha: float = 1.0 - t
		var sz: float = float(sp["size"]) * (1.0 - t * 0.45)
		var spos: Vector2 = Vector2(sp["pos"])
		if bool(sp["star"]):
			SupercellDraw.draw_starburst(self, spos, sz * 1.35, sz * 0.52, 4, Color(col.r, col.g, col.b, alpha), t * 4.5)
		else:
			draw_circle(spos, sz, Color(col.r, col.g, col.b, alpha))

	# 7. Celebration golden Crowns
	for c in _crowns:
		var t: float = clampf(float(c["age"]) / maxf(0.001, float(c["life"])), 0.0, 1.0)
		var pop: float = minf(1.25, t * 5.0) if t < 0.25 else lerpf(1.25, 1.0, minf(1.0, (t - 0.25) * 3.0))
		var alpha: float = 1.0 if t < 0.72 else clampf((1.0 - t) / 0.28, 0.0, 1.0)
		var cpos: Vector2 = Vector2(c["pos"])
		var sz: float = float(c["size"]) * pop
		# Golden starburst halo behind crown
		SupercellDraw.draw_starburst(self, cpos, sz * 0.95, sz * 0.50, 8, Color(1.0, 0.92, 0.35, alpha * 0.55), _time * 2.5)
		SupercellDraw.draw_crown(self, cpos, sz, Color(ArtPalette.GOLD_BRIGHT.r, ArtPalette.GOLD_BRIGHT.g, ArtPalette.GOLD_BRIGHT.b, alpha), true)

	# 8. Outlined floating damage/callout text (strictly bundled DejaVuSans-Bold)
	var font: Font = UITheme.get_font()
	for tx in _texts:
		var t: float = clampf(float(tx["age"]) / maxf(0.001, float(tx["life"])), 0.0, 1.0)
		var alpha: float = 1.0 if t < 0.60 else clampf((1.0 - t) / 0.40, 0.0, 1.0)
		var col: Color = tx["color"]
		SupercellDraw.draw_outlined_text(
			self,
			font,
			Vector2(tx["pos"]),
			String(tx["text"]),
			int(tx["font_size"]),
			Color(col.r, col.g, col.b, alpha),
			HORIZONTAL_ALIGNMENT_CENTER,
			-1.0,
			Color(0.10, 0.07, 0.06, alpha),
			2
		)
