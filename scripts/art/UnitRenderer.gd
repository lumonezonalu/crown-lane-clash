class_name UnitRenderer
extends RefCounted

## Stylized 2.5D Supercell unit, card portrait, and projectile renderer.
## Supports Blue & Red team palettes, walk bounce, attack lunge/swing, hit flash,
## deploy countdown ring, card portraits/icons, and parabolic projectiles.


static func draw_unit(
	ci: CanvasItem,
	card_id: String,
	team: int,
	pos: Vector2,
	facing_dir: Vector2,
	anim_phase: float,
	attack_pulse: float,
	hit_flash: float,
	deploy_progress: float,
	scale_factor: float = 1.0
) -> void:
	var dir: Vector2 = facing_dir.normalized() if facing_dir.length_squared() > 0.001 else (Vector2.UP if team == ArtPalette.TEAM_BLUE else Vector2.DOWN)
	var atk: float = clampf(attack_pulse, 0.0, 1.0)
	var deploying: bool = deploy_progress < 0.999
	var pop_scale: float = lerpf(0.76, 1.0, clampf(deploy_progress * 2.2, 0.0, 1.0)) if deploying else 1.0
	var s: float = scale_factor * pop_scale

	# Walk bounce & attack lunge
	var stride: float = sin(anim_phase * 7.5)
	var bob: float = absf(stride) * (2.6 if card_id == "giant" else 2.0) * s
	var lunge: Vector2 = dir * (sin(atk * PI) * (5.5 if card_id == "giant" else 4.2) * s)
	var body_pos: Vector2 = pos + lunge + Vector2(0.0, -bob)

	var shadow_rx: float = _get_unit_visual_radius(card_id) * s * 1.05
	SupercellDraw.draw_shadow_ellipse(ci, pos + Vector2(0.0, 4.0 * s), shadow_rx, shadow_rx * 0.60, 0.30)

	# Subtle team ground ring for instant faction clarity in chaotic brawls
	var team_col: Color = ArtPalette.get_team_primary(team)
	var team_light: Color = ArtPalette.get_team_light(team)
	var team_dark: Color = ArtPalette.get_team_dark(team)
	ci.draw_arc(pos + Vector2(0.0, 2.5 * s), shadow_rx * 0.92, 0.0, TAU, 20, Color(team_col.r, team_col.g, team_col.b, 0.48), 1.8 * s, true)

	match card_id:
		"knight":
			_draw_knight(ci, body_pos, dir, stride, atk, team_col, team_light, team_dark, s)
		"archers":
			_draw_archer(ci, body_pos, dir, stride, atk, team_col, team_light, team_dark, s)
		"giant":
			_draw_giant(ci, body_pos, dir, stride, atk, team_col, team_light, team_dark, s)
		"bomber":
			_draw_bomber(ci, body_pos, dir, stride, atk, anim_phase, team_col, team_light, team_dark, s)
		"imp_swarm":
			_draw_goblin(ci, body_pos, dir, stride, atk, team_col, team_light, team_dark, s)
		_:
			_draw_knight(ci, body_pos, dir, stride, atk, team_col, team_light, team_dark, s)

	# White-gold hit impact flash
	if hit_flash > 0.01:
		var fr: float = _get_unit_visual_radius(card_id) * s * 1.05
		ci.draw_circle(body_pos + Vector2(0.0, -3.0 * s), fr, Color(1.0, 0.98, 0.88, clampf(hit_flash * 0.65, 0.0, 0.72)))

	# Supercell deploy countdown ring while summoning
	if deploying:
		var prog: float = clampf(deploy_progress, 0.0, 1.0)
		var ring_r: float = shadow_rx * 1.25
		ci.draw_arc(pos + Vector2(0.0, 2.0 * s), ring_r, 0.0, TAU, 24, Color(0.08, 0.08, 0.14, 0.55), 3.4, true)
		ci.draw_arc(pos + Vector2(0.0, 2.0 * s), ring_r, -PI * 0.5, -PI * 0.5 + TAU * prog, 24, team_light, 2.6, true)


static func _get_unit_visual_radius(card_id: String) -> float:
	match card_id:
		"giant":
			return 18.0
		"knight":
			return 12.0
		"bomber":
			return 10.5
		"archers":
			return 9.5
		"imp_swarm":
			return 8.5
		_:
			return 11.0


static func _draw_knight(
	ci: CanvasItem,
	pos: Vector2,
	dir: Vector2,
	stride: float,
	atk: float,
	team_col: Color,
	team_light: Color,
	team_dark: Color,
	s: float
) -> void:
	var perp: Vector2 = Vector2(-dir.y, dir.x)

	# Flowing team cape trailing behind
	var cape_pts: PackedVector2Array = PackedVector2Array([
		pos - perp * (6.5 * s),
		pos + perp * (6.5 * s),
		pos - dir * (10.5 * s) + perp * (4.5 * s),
		pos - dir * (10.5 * s) - perp * (4.5 * s),
	])
	SupercellDraw.draw_outlined_polygon(ci, cape_pts, team_dark, ArtPalette.OUTLINE_PLUM, 1.6 * s)

	# Chunky armored shoulders & team tunic
	SupercellDraw.draw_chunky_ellipse(ci, pos + Vector2(0.0, 1.5 * s), 10.2 * s, 8.2 * s, team_col, ArtPalette.OUTLINE_PLUM, 2.0 * s, true)

	# Left arm round team shield
	var shield_pos: Vector2 = pos - perp * (9.0 * s) + dir * (3.5 * s)
	SupercellDraw.draw_chunky_circle(ci, shield_pos, 5.2 * s, team_light, ArtPalette.OUTLINE_PLUM, 1.8 * s, true)
	SupercellDraw.draw_outlined_circle(ci, shield_pos, 2.4 * s, ArtPalette.GOLD_BRIGHT, ArtPalette.OUTLINE_PLUM, 1.1 * s)

	# Right arm gleaming steel broadsword swinging forward on attack_pulse
	var swing: float = sin(atk * PI) * 1.35 + stride * 0.14
	var sword_base: Vector2 = pos + perp * (8.5 * s) + dir * (2.5 * s)
	var sword_dir: Vector2 = dir.rotated(-0.45 + swing)
	var sword_tip: Vector2 = sword_base + sword_dir * (16.5 * s)
	var sw_perp: Vector2 = Vector2(-sword_dir.y, sword_dir.x)
	var blade: PackedVector2Array = PackedVector2Array([
		sword_base - sw_perp * (2.2 * s),
		sword_base + sword_dir * (12.5 * s) - sw_perp * (2.0 * s),
		sword_tip,
		sword_base + sword_dir * (12.5 * s) + sw_perp * (2.0 * s),
		sword_base + sw_perp * (2.2 * s),
	])
	SupercellDraw.draw_outlined_polygon(ci, blade, ArtPalette.STEEL_LIGHT, ArtPalette.OUTLINE_PLUM, 1.5 * s)
	ci.draw_line(sword_base - sw_perp * (4.2 * s), sword_base + sw_perp * (4.2 * s), ArtPalette.GOLD_MID, 2.6 * s, true)

	# Heroic face & shiny steel helmet with visor + golden mustache
	var head_pos: Vector2 = pos + Vector2(0.0, -3.5 * s)
	SupercellDraw.draw_chunky_circle(ci, head_pos, 7.6 * s, ArtPalette.SKIN_LIGHT, ArtPalette.OUTLINE_PLUM, 1.8 * s, false)
	# Heroic brown mustache peeking below helmet
	var stache_c: Vector2 = head_pos + dir * (4.2 * s) + Vector2(0.0, 2.0 * s)
	SupercellDraw.draw_chunky_ellipse(ci, stache_c, 4.4 * s, 2.0 * s, ArtPalette.HAIR_BROWN, ArtPalette.OUTLINE_PLUM, 1.2 * s, false)
	# Curved gleaming steel helmet dome
	SupercellDraw.draw_chunky_circle(ci, head_pos + Vector2(0.0, -2.0 * s), 7.5 * s, ArtPalette.STEEL_MID, ArtPalette.OUTLINE_PLUM, 2.0 * s, true)
	# Bright helmet crest stripe in team color
	ci.draw_line(head_pos - dir * (4.5 * s) + Vector2(0.0, -4.0 * s), head_pos + dir * (4.5 * s) + Vector2(0.0, -4.0 * s), team_light, 3.2 * s, true)


static func _draw_archer(
	ci: CanvasItem,
	pos: Vector2,
	dir: Vector2,
	stride: float,
	atk: float,
	team_col: Color,
	team_light: Color,
	team_dark: Color,
	s: float
) -> void:
	var perp: Vector2 = Vector2(-dir.y, dir.x)

	# Cute hooded team cloak body
	SupercellDraw.draw_chunky_ellipse(ci, pos + Vector2(0.0, 1.5 * s), 7.8 * s, 6.8 * s, team_col, ArtPalette.OUTLINE_PLUM, 1.8 * s, true)
	# Leather quiver tucked on back
	var quiv: Vector2 = pos - dir * (6.2 * s) + perp * (3.5 * s)
	SupercellDraw.draw_outlined_circle(ci, quiv, 3.2 * s, ArtPalette.LEATHER_MID, ArtPalette.OUTLINE_PLUM, 1.3 * s)

	# Drawn wooden bow facing target
	var ang: float = dir.angle()
	var bow_c: Vector2 = pos + dir * (8.5 * s)
	ci.draw_arc(bow_c - dir * (3.6 * s), 7.0 * s, ang - 1.05, ang + 1.05, 10, ArtPalette.BRIDGE_DARK, 3.0 * s, true)
	ci.draw_arc(bow_c - dir * (3.6 * s), 7.0 * s, ang - 1.05, ang + 1.05, 10, ArtPalette.BRIDGE_LIGHT, 1.3 * s, true)
	var draw_back: float = (1.5 + sin(atk * PI) * 3.5) * s
	var nock: Vector2 = bow_c - dir * (4.0 * s + draw_back)
	ci.draw_line(bow_c + perp * (6.0 * s) - dir * (1.8 * s), nock, Color("#F4F0E0"), 1.0 * s, true)
	ci.draw_line(bow_c - perp * (6.0 * s) - dir * (1.8 * s), nock, Color("#F4F0E0"), 1.0 * s, true)
	ci.draw_line(nock, bow_c + dir * (4.5 * s), ArtPalette.STEEL_LIGHT, 1.8 * s, true)

	# Head + golden hair tuft + team hood
	var head_pos: Vector2 = pos + Vector2(0.0, -3.2 * s + stride * 0.4 * s)
	SupercellDraw.draw_chunky_circle(ci, head_pos, 6.2 * s, team_col, ArtPalette.OUTLINE_PLUM, 1.8 * s, true)
	# Warm face peeking forward
	SupercellDraw.draw_chunky_circle(ci, head_pos + dir * (2.4 * s), 4.4 * s, ArtPalette.SKIN_LIGHT, ArtPalette.OUTLINE_PLUM, 1.3 * s, false)
	# Adorable golden hair tufts / pigtails
	SupercellDraw.draw_chunky_circle(ci, head_pos + perp * (4.6 * s) - dir * (1.0 * s), 2.8 * s, ArtPalette.HAIR_GOLD, ArtPalette.OUTLINE_PLUM, 1.2 * s, false)
	SupercellDraw.draw_chunky_circle(ci, head_pos - perp * (4.6 * s) - dir * (1.0 * s), 2.8 * s, ArtPalette.HAIR_GOLD, ArtPalette.OUTLINE_PLUM, 1.2 * s, false)
	# Hood trim accent
	ci.draw_circle(head_pos - dir * (2.0 * s) + Vector2(0.0, -2.5 * s), 2.0 * s, team_light)
	ci.draw_circle(pos + Vector2(0.0, 4.0 * s), 1.8 * s, team_dark)


static func _draw_giant(
	ci: CanvasItem,
	pos: Vector2,
	dir: Vector2,
	stride: float,
	atk: float,
	team_col: Color,
	team_light: Color,
	team_dark: Color,
	s: float
) -> void:
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var stomp_l: float = stride * 3.2 * s
	var stomp_r: float = -stride * 3.2 * s

	# Heavy leather boots stomping beneath torso
	SupercellDraw.draw_chunky_ellipse(ci, pos - perp * (7.0 * s) + Vector2(0.0, 9.5 * s + stomp_l * 0.4), 5.6 * s, 4.2 * s, ArtPalette.LEATHER_DARK, ArtPalette.OUTLINE_PLUM, 1.8 * s, false)
	SupercellDraw.draw_chunky_ellipse(ci, pos + perp * (7.0 * s) + Vector2(0.0, 9.5 * s + stomp_r * 0.4), 5.6 * s, 4.2 * s, ArtPalette.LEATHER_DARK, ArtPalette.OUTLINE_PLUM, 1.8 * s, false)

	# Massive broad-shouldered leather vest colossus torso
	SupercellDraw.draw_chunky_ellipse(ci, pos + Vector2(0.0, 1.0 * s), 15.8 * s, 13.0 * s, ArtPalette.LEATHER_MID, ArtPalette.OUTLINE_PLUM, 2.5 * s, true)

	# Team-colored diagonal battle sash & bold shoulder wrap
	var sash: PackedVector2Array = PackedVector2Array([
		pos - perp * (11.5 * s) - Vector2(0.0, 6.0 * s),
		pos - perp * (4.5 * s) - Vector2(0.0, 9.5 * s),
		pos + perp * (11.5 * s) + Vector2(0.0, 5.0 * s),
		pos + perp * (5.0 * s) + Vector2(0.0, 9.0 * s),
	])
	SupercellDraw.draw_outlined_polygon(ci, sash, team_col, ArtPalette.OUTLINE_PLUM, 1.8 * s)

	# Chunky shoulder pauldrons in team colors
	SupercellDraw.draw_chunky_circle(ci, pos - perp * (13.2 * s) + Vector2(0.0, -2.5 * s), 6.2 * s, team_light, ArtPalette.OUTLINE_PLUM, 2.0 * s, true)
	SupercellDraw.draw_chunky_circle(ci, pos + perp * (13.2 * s) + Vector2(0.0, -2.5 * s), 6.2 * s, team_col, ArtPalette.OUTLINE_PLUM, 2.0 * s, true)

	# Oversized heavy fists smashing forward on attack_pulse!
	var smash: float = sin(atk * PI) * 9.0 * s
	var fist_l: Vector2 = pos - perp * (14.5 * s) + dir * (4.5 * s + stomp_r * 0.5 + smash)
	var fist_r: Vector2 = pos + perp * (14.5 * s) + dir * (4.5 * s + stomp_l * 0.5 + smash)
	SupercellDraw.draw_chunky_circle(ci, fist_l, 5.8 * s, ArtPalette.SKIN_LIGHT, ArtPalette.OUTLINE_PLUM, 2.0 * s, true)
	SupercellDraw.draw_chunky_circle(ci, fist_r, 5.8 * s, ArtPalette.SKIN_LIGHT, ArtPalette.OUTLINE_PLUM, 2.0 * s, true)
	# Leather wristbands
	ci.draw_circle(fist_l - dir * (3.0 * s), 3.0 * s, team_dark)
	ci.draw_circle(fist_r - dir * (3.0 * s), 3.0 * s, team_dark)

	# Broad blocky Giant head with thick ginger beard & bushy eyebrows
	var head_pos: Vector2 = pos + Vector2(0.0, -6.5 * s)
	SupercellDraw.draw_chunky_circle(ci, head_pos, 9.2 * s, ArtPalette.SKIN_LIGHT, ArtPalette.OUTLINE_PLUM, 2.2 * s, true)
	# Big fiery-ginger beard
	SupercellDraw.draw_chunky_ellipse(ci, head_pos + dir * (4.2 * s) + Vector2(0.0, 3.2 * s), 7.4 * s, 4.4 * s, ArtPalette.HAIR_GINGER, ArtPalette.OUTLINE_PLUM, 1.8 * s, false)
	# Bushy eyebrows + intense eyes
	var brow_c: Vector2 = head_pos + dir * (4.5 * s) + Vector2(0.0, -1.2 * s)
	ci.draw_line(brow_c - perp * (4.5 * s), brow_c - perp * (1.0 * s), ArtPalette.HAIR_GINGER, 2.6 * s, true)
	ci.draw_line(brow_c + perp * (1.0 * s), brow_c + perp * (4.5 * s), ArtPalette.HAIR_GINGER, 2.6 * s, true)


static func _draw_bomber(
	ci: CanvasItem,
	pos: Vector2,
	dir: Vector2,
	stride: float,
	atk: float,
	anim_phase: float,
	team_col: Color,
	team_light: Color,
	team_dark: Color,
	s: float
) -> void:
	var perp: Vector2 = Vector2(-dir.y, dir.x)

	# Team-colored hooded coat / scarf body
	SupercellDraw.draw_chunky_ellipse(ci, pos + Vector2(0.0, 2.0 * s), 8.2 * s, 7.0 * s, team_col, ArtPalette.OUTLINE_PLUM, 1.8 * s, true)
	# Dark scarf trim
	SupercellDraw.draw_chunky_ellipse(ci, pos + Vector2(0.0, -0.5 * s), 7.0 * s, 3.4 * s, team_dark, ArtPalette.OUTLINE_PLUM, 1.4 * s, false)

	# Cheeky cartoon skeleton head + leather aviator cap & goggles
	var head_pos: Vector2 = pos + Vector2(0.0, -3.5 * s + stride * 0.4 * s)
	SupercellDraw.draw_chunky_circle(ci, head_pos, 6.6 * s, ArtPalette.BONE_WHITE, ArtPalette.OUTLINE_PLUM, 1.9 * s, true)
	# Aviator helmet top
	SupercellDraw.draw_chunky_ellipse(ci, head_pos + Vector2(0.0, -3.2 * s), 6.4 * s, 3.8 * s, ArtPalette.LEATHER_MID, ArtPalette.OUTLINE_PLUM, 1.5 * s, false)
	# Oversized aviator goggles
	var gog_c: Vector2 = head_pos + dir * (3.6 * s) + Vector2(0.0, -0.8 * s)
	SupercellDraw.draw_outlined_circle(ci, gog_c - perp * (2.6 * s), 2.5 * s, ArtPalette.GOLD_BRIGHT, ArtPalette.OUTLINE_PLUM, 1.2 * s)
	SupercellDraw.draw_outlined_circle(ci, gog_c + perp * (2.6 * s), 2.5 * s, ArtPalette.GOLD_BRIGHT, ArtPalette.OUTLINE_PLUM, 1.2 * s)
	ci.draw_circle(gog_c - perp * (2.6 * s), 1.0 * s, team_light)
	ci.draw_circle(gog_c + perp * (2.6 * s), 1.0 * s, team_light)

	# Big glossy black round bomb held forward/overhead with sparkling lit fuse!
	var lift: float = sin(atk * PI) * 5.0 * s
	var bomb_pos: Vector2 = pos + dir * (8.2 * s) + Vector2(0.0, -5.5 * s - lift)
	SupercellDraw.draw_chunky_circle(ci, bomb_pos, 5.4 * s, ArtPalette.BOMB_DARK, ArtPalette.OUTLINE_PLUM, 1.8 * s, true)
	# Metallic fuse cap
	var fuse_base: Vector2 = bomb_pos + Vector2(0.0, -5.0 * s)
	var fuse_tip: Vector2 = fuse_base + Vector2(3.2 * s, -4.2 * s)
	ci.draw_line(fuse_base, fuse_tip, ArtPalette.BRIDGE_ROPE, 1.8 * s, true)
	# Animated sizzling orange-gold fuse spark!
	var spark_r: float = (3.4 + 1.4 * sin(anim_phase * 22.0)) * s
	SupercellDraw.draw_starburst(ci, fuse_tip, spark_r, spark_r * 0.45, 5, ArtPalette.FIRE_YELLOW, anim_phase * 8.0)
	ci.draw_circle(fuse_tip, 1.6 * s, Color.WHITE)


static func _draw_goblin(
	ci: CanvasItem,
	pos: Vector2,
	dir: Vector2,
	stride: float,
	atk: float,
	team_col: Color,
	team_light: Color,
	team_dark: Color,
	s: float
) -> void:
	var perp: Vector2 = Vector2(-dir.y, dir.x)

	# Zippy hunched body with team tunic/bandana
	SupercellDraw.draw_chunky_ellipse(ci, pos + Vector2(0.0, 1.5 * s), 6.6 * s, 5.8 * s, team_col, ArtPalette.OUTLINE_PLUM, 1.7 * s, true)

	# Shiny curved steel dagger lunging forward
	var thrust: float = sin(atk * PI) * 6.5 * s
	var dag_base: Vector2 = pos + perp * (6.2 * s) + dir * (2.5 * s + thrust)
	var dag_tip: Vector2 = dag_base + dir * (9.5 * s)
	var dag_pts: PackedVector2Array = PackedVector2Array([
		dag_base - perp * (2.0 * s),
		dag_tip,
		dag_base + perp * (2.0 * s),
	])
	SupercellDraw.draw_outlined_polygon(ci, dag_pts, ArtPalette.STEEL_LIGHT, ArtPalette.OUTLINE_PLUM, 1.3 * s)

	# Mischievous emerald-green Goblin head + BIG pointy ears!
	var head_pos: Vector2 = pos + Vector2(0.0, -2.5 * s + stride * 0.5 * s)
	var ear_l: PackedVector2Array = PackedVector2Array([
		head_pos - perp * (4.0 * s),
		head_pos - perp * (11.5 * s) + Vector2(0.0, -3.0 * s),
		head_pos - perp * (4.5 * s) + Vector2(0.0, 2.5 * s),
	])
	var ear_r: PackedVector2Array = PackedVector2Array([
		head_pos + perp * (4.0 * s),
		head_pos + perp * (11.5 * s) + Vector2(0.0, -3.0 * s),
		head_pos + perp * (4.5 * s) + Vector2(0.0, 2.5 * s),
	])
	SupercellDraw.draw_outlined_polygon(ci, ear_l, ArtPalette.GOBLIN_SKIN, ArtPalette.OUTLINE_PLUM, 1.4 * s)
	SupercellDraw.draw_outlined_polygon(ci, ear_r, ArtPalette.GOBLIN_SKIN, ArtPalette.OUTLINE_PLUM, 1.4 * s)

	SupercellDraw.draw_chunky_circle(ci, head_pos, 5.6 * s, ArtPalette.GOBLIN_SKIN, ArtPalette.OUTLINE_PLUM, 1.8 * s, true)

	# Bright mischievous eyes
	var eye_c: Vector2 = head_pos + dir * (2.8 * s)
	ci.draw_circle(eye_c - perp * (2.0 * s), 1.6 * s, ArtPalette.GOLD_BRIGHT)
	ci.draw_circle(eye_c + perp * (2.0 * s), 1.6 * s, ArtPalette.GOLD_BRIGHT)
	ci.draw_circle(eye_c - perp * (2.0 * s), 0.7 * s, ArtPalette.OUTLINE_INK)
	ci.draw_circle(eye_c + perp * (2.0 * s), 0.7 * s, ArtPalette.OUTLINE_INK)

	# Pointy team cap/mohawk accent
	var cap_pts: PackedVector2Array = PackedVector2Array([
		head_pos - perp * (3.5 * s) + Vector2(0.0, -3.5 * s),
		head_pos - dir * (3.0 * s) + Vector2(0.0, -8.5 * s),
		head_pos + perp * (3.5 * s) + Vector2(0.0, -3.5 * s),
	])
	SupercellDraw.draw_outlined_polygon(ci, cap_pts, team_light, ArtPalette.OUTLINE_PLUM, 1.3 * s)
	ci.draw_circle(pos + Vector2(0.0, 3.5 * s), 1.5 * s, team_dark)


## Convenience icon renderer for card hand slots, badges, or tooltips.
static func draw_card_icon(ci: CanvasItem, card_id: String, center: Vector2, scale_factor: float = 1.0) -> void:
	if card_id == "fireball":
		_draw_fireball_emblem(ci, center, scale_factor)
	elif card_id == "archers":
		draw_unit(ci, "archers", ArtPalette.TEAM_BLUE, center + Vector2(-7.5 * scale_factor, 2.0 * scale_factor), Vector2(0.25, 0.96), 0.3, 0.0, 0.0, 1.0, scale_factor * 0.92)
		draw_unit(ci, "archers", ArtPalette.TEAM_BLUE, center + Vector2(7.5 * scale_factor, -1.5 * scale_factor), Vector2(-0.25, 0.96), 1.4, 0.0, 0.0, 1.0, scale_factor * 0.92)
	elif card_id == "imp_swarm":
		draw_unit(ci, "imp_swarm", ArtPalette.TEAM_BLUE, center + Vector2(0.0, -6.0 * scale_factor), Vector2.DOWN, 0.4, 0.0, 0.0, 1.0, scale_factor * 0.95)
		draw_unit(ci, "imp_swarm", ArtPalette.TEAM_BLUE, center + Vector2(-9.0 * scale_factor, 5.5 * scale_factor), Vector2(0.2, 0.98), 1.2, 0.0, 0.0, 1.0, scale_factor * 0.95)
		draw_unit(ci, "imp_swarm", ArtPalette.TEAM_BLUE, center + Vector2(9.0 * scale_factor, 5.5 * scale_factor), Vector2(-0.2, 0.98), 2.1, 0.0, 0.0, 1.0, scale_factor * 0.95)
	elif card_id == "giant":
		draw_unit(ci, "giant", ArtPalette.TEAM_BLUE, center + Vector2(0.0, 3.0 * scale_factor), Vector2.DOWN, 0.2, 0.0, 0.0, 1.0, scale_factor * 0.88)
	else:
		draw_unit(ci, card_id, ArtPalette.TEAM_BLUE, center + Vector2(0.0, 2.5 * scale_factor), Vector2.DOWN, 0.3, 0.0, 0.0, 1.0, scale_factor * 1.18)


## PRD Section 6.3: Rich Supercell card portrait with stylized background rays & dim state.
static func draw_card_portrait(ci: CanvasItem, card_id: String, rect: Rect2, affordable: bool = true) -> void:
	if rect.size.x < 8.0 or rect.size.y < 8.0:
		return

	var bg_top: Color = Color("#2C64C7")
	var bg_bot: Color = Color("#1A356B")
	var ray_col: Color = Color(0.60, 0.85, 1.0, 0.22)
	match card_id:
		"knight":
			bg_top = Color("#2A7BE6")
			bg_bot = Color("#153A7A")
			ray_col = Color(0.68, 0.90, 1.0, 0.24)
		"archers":
			bg_top = Color("#1F9C8E")
			bg_bot = Color("#114E52")
			ray_col = Color(0.55, 1.0, 0.90, 0.22)
		"giant":
			bg_top = Color("#D98626")
			bg_bot = Color("#6B3610")
			ray_col = Color(1.0, 0.88, 0.45, 0.24)
		"bomber":
			bg_top = Color("#7E3CB8")
			bg_bot = Color("#341759")
			ray_col = Color(1.0, 0.65, 0.95, 0.22)
		"imp_swarm":
			bg_top = Color("#45A832")
			bg_bot = Color("#1B4D18")
			ray_col = Color(0.75, 1.0, 0.50, 0.24)
		"fireball":
			bg_top = Color("#D93B1A")
			bg_bot = Color("#5E120A")
			ray_col = Color(1.0, 0.85, 0.28, 0.28)

	# Card art rounded backdrop
	SupercellDraw.draw_rounded_box(ci, rect, 7.0, bg_bot, ArtPalette.OUTLINE_INK, 2.0, false)
	var upper_rect: Rect2 = Rect2(rect.position.x + 1.5, rect.position.y + 1.5, rect.size.x - 3.0, rect.size.y * 0.62)
	var up_pts: PackedVector2Array = SupercellDraw.build_rounded_rect_points(upper_rect, 5.5, 4)
	if up_pts.size() >= 3:
		ci.draw_colored_polygon(up_pts, bg_top)

	# Radiant sunburst halo behind character portrait
	var c: Vector2 = rect.get_center()
	var halo_r: float = minf(rect.size.x, rect.size.y) * 0.42
	SupercellDraw.draw_starburst(ci, c, halo_r, halo_r * 0.54, 8, ray_col, 0.25)

	# Scaled hero icon centered cleanly inside rect
	var base_scale: float = clampf(minf(rect.size.x, rect.size.y) / 48.0, 0.62, 1.45)
	draw_card_icon(ci, card_id, c + Vector2(0.0, 2.0 * base_scale), base_scale)

	# Glossy top-left card sheen strip
	var gloss: Rect2 = Rect2(rect.position.x + 4.0, rect.position.y + 3.0, rect.size.x - 8.0, maxf(3.0, rect.size.y * 0.16))
	var g_pts: PackedVector2Array = SupercellDraw.build_rounded_rect_points(gloss, 3.0, 3)
	if g_pts.size() >= 3:
		ci.draw_colored_polygon(g_pts, Color(1.0, 1.0, 1.0, 0.18))

	# Unaffordable dim overlay
	if not affordable:
		var dim_pts: PackedVector2Array = SupercellDraw.build_rounded_rect_points(rect, 7.0, 4)
		if dim_pts.size() >= 3:
			ci.draw_colored_polygon(dim_pts, Color(0.07, 0.08, 0.14, 0.52))


static func _draw_fireball_emblem(ci: CanvasItem, center: Vector2, s: float) -> void:
	# Sweeping orange-red flame tail curving up-right
	var tail_outer: PackedVector2Array = PackedVector2Array([
		center + Vector2(-12.0 * s, 9.0 * s),
		center + Vector2(-16.0 * s, -4.0 * s),
		center + Vector2(14.0 * s, -16.0 * s),
		center + Vector2(8.0 * s, -2.0 * s),
		center + Vector2(16.0 * s, -5.0 * s),
		center + Vector2(5.0 * s, 12.0 * s),
	])
	SupercellDraw.draw_outlined_polygon(ci, tail_outer, ArtPalette.FIRE_RED, ArtPalette.OUTLINE_PLUM, 1.8 * s)

	var tail_mid: PackedVector2Array = PackedVector2Array([
		center + Vector2(-9.0 * s, 7.0 * s),
		center + Vector2(-10.0 * s, -2.0 * s),
		center + Vector2(9.0 * s, -11.0 * s),
		center + Vector2(4.0 * s, 7.0 * s),
	])
	if tail_mid.size() >= 3:
		ci.draw_colored_polygon(tail_mid, ArtPalette.FIRE_ORANGE)

	# Blazing meteor head
	var core_pos: Vector2 = center + Vector2(-4.0 * s, 4.0 * s)
	SupercellDraw.draw_chunky_circle(ci, core_pos, 10.2 * s, ArtPalette.FIRE_ORANGE, ArtPalette.OUTLINE_PLUM, 2.0 * s, false)
	ci.draw_circle(core_pos + Vector2(-1.0 * s, 0.5 * s), 7.2 * s, ArtPalette.FIRE_YELLOW)
	ci.draw_circle(core_pos + Vector2(-2.2 * s, -1.2 * s), 4.0 * s, ArtPalette.FIRE_CORE)

	# Flying hot sparks
	SupercellDraw.draw_starburst(ci, center + Vector2(11.0 * s, -12.0 * s), 4.2 * s, 1.8 * s, 4, ArtPalette.GOLD_BRIGHT, 0.3)
	ci.draw_circle(center + Vector2(13.0 * s, 3.0 * s), 2.2 * s, ArtPalette.FIRE_YELLOW)


## PRD Section 6.3: Draws arrows, cannonballs, spinning bomber bombs, and blazing fireball meteors.
static func draw_projectile(
	ci: CanvasItem,
	proj_type: String,
	team: int,
	pos: Vector2,
	velocity: Vector2,
	arc_height: float,
	radius: float,
	time_alive: float
) -> void:
	var dir: Vector2 = velocity.normalized() if velocity.length_squared() > 0.001 else (Vector2.UP if team == ArtPalette.TEAM_BLUE else Vector2.DOWN)
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var lifted_pos: Vector2 = pos + Vector2(0.0, -maxf(0.0, arc_height))
	var team_col: Color = ArtPalette.get_team_primary(team)
	var team_light: Color = ArtPalette.get_team_light(team)

	match proj_type:
		"arrow", "tower_arrow":
			# Subtle ground shadow
			SupercellDraw.draw_shadow_ellipse(ci, pos + Vector2(0.0, 2.0), 5.0, 2.5, 0.22)
			# Crisp motion streak
			ci.draw_line(lifted_pos - dir * 13.0, lifted_pos, Color(team_light.r, team_light.g, team_light.b, 0.40), 2.6, true)
			# Wooden arrow shaft
			var tail: Vector2 = lifted_pos - dir * 9.5
			var tip: Vector2 = lifted_pos + dir * 7.5
			ci.draw_line(tail, tip, ArtPalette.OUTLINE_INK, 3.4, true)
			ci.draw_line(tail, tip, ArtPalette.BRIDGE_LIGHT, 1.8, true)
			# Steel arrowhead
			var head: PackedVector2Array = PackedVector2Array([
				tip + dir * 2.5,
				tip - dir * 3.8 + perp * 3.2,
				tip - dir * 3.8 - perp * 3.2,
			])
			SupercellDraw.draw_outlined_polygon(ci, head, ArtPalette.STEEL_LIGHT, ArtPalette.OUTLINE_INK, 1.2)
			# Team fletching feathers
			ci.draw_line(tail + dir * 2.0, tail - dir * 1.5 + perp * 3.2, team_light, 2.0, true)
			ci.draw_line(tail + dir * 2.0, tail - dir * 1.5 - perp * 3.2, team_light, 2.0, true)

		"king_cannon":
			var r: float = maxf(6.2, radius)
			SupercellDraw.draw_shadow_ellipse(ci, pos + Vector2(0.0, 3.0), r * 0.95, r * 0.55, 0.28)
			# Trailing cartoon smoke puffs
			for i in range(1, 4):
				var t_off: Vector2 = lifted_pos - dir * (float(i) * 6.5)
				ci.draw_circle(t_off, r * (0.72 - float(i) * 0.14), Color(0.86, 0.84, 0.80, 0.45 - float(i) * 0.10))
			# Heavy glossy iron cannonball with team rim glint
			SupercellDraw.draw_chunky_circle(ci, lifted_pos, r, ArtPalette.BOMB_MID, ArtPalette.OUTLINE_INK, 2.2, true)
			ci.draw_arc(lifted_pos, r * 0.72, 0.0, TAU, 16, Color(team_light.r, team_light.g, team_light.b, 0.65), 1.4, true)

		"bomb":
			var r: float = maxf(6.0, radius)
			var shadow_scale: float = clampf(1.0 - arc_height * 0.006, 0.45, 1.0)
			SupercellDraw.draw_shadow_ellipse(ci, pos + Vector2(0.0, 2.0), r * 1.1 * shadow_scale, r * 0.65 * shadow_scale, 0.30)
			# Spinning glossy black bomb
			SupercellDraw.draw_chunky_circle(ci, lifted_pos, r, ArtPalette.BOMB_DARK, ArtPalette.OUTLINE_PLUM, 2.0, true)
			var spin: float = time_alive * 11.0
			var fuse_dir: Vector2 = Vector2(cos(spin), sin(spin))
			var fuse_tip: Vector2 = lifted_pos + fuse_dir * (r + 4.5)
			ci.draw_line(lifted_pos + fuse_dir * (r * 0.8), fuse_tip, ArtPalette.BRIDGE_ROPE, 1.8, true)
			SupercellDraw.draw_starburst(ci, fuse_tip, 4.5, 2.0, 5, ArtPalette.FIRE_YELLOW, spin)
			ci.draw_circle(fuse_tip, 1.6, Color.WHITE)

		"fireball":
			var r: float = maxf(13.0, radius)
			# Expanding ground shadow + subtle fiery target warning ring
			var ground_scale: float = clampf(1.15 - arc_height * 0.005, 0.50, 1.25)
			SupercellDraw.draw_shadow_ellipse(ci, pos, 18.0 * ground_scale, 11.0 * ground_scale, 0.34)
			ci.draw_arc(pos, 22.0 * ground_scale, 0.0, TAU, 22, Color(1.0, 0.42, 0.12, 0.45), 2.0, true)

			# Blazing multi-layer comet tail
			var tail_len: float = 34.0
			var flame_outer: PackedVector2Array = PackedVector2Array([
				lifted_pos + perp * (r * 0.92),
				lifted_pos - dir * tail_len + perp * (r * 0.20),
				lifted_pos - dir * (tail_len * 1.18),
				lifted_pos - dir * tail_len - perp * (r * 0.20),
				lifted_pos - perp * (r * 0.92),
			])
			SupercellDraw.draw_outlined_polygon(ci, flame_outer, ArtPalette.FIRE_RED, ArtPalette.OUTLINE_PLUM, 2.0)

			var flame_mid: PackedVector2Array = PackedVector2Array([
				lifted_pos + perp * (r * 0.62),
				lifted_pos - dir * (tail_len * 0.72),
				lifted_pos - perp * (r * 0.62),
			])
			if flame_mid.size() >= 3:
				ci.draw_colored_polygon(flame_mid, ArtPalette.FIRE_ORANGE)

			# Glowing core meteor orb
			SupercellDraw.draw_chunky_circle(ci, lifted_pos, r, ArtPalette.FIRE_ORANGE, ArtPalette.OUTLINE_PLUM, 2.4, false)
			ci.draw_circle(lifted_pos + dir * 1.5, r * 0.72, ArtPalette.FIRE_YELLOW)
			ci.draw_circle(lifted_pos + dir * 2.5, r * 0.42, ArtPalette.FIRE_CORE)

			# Orbiting hot ember sparks
			for i in range(3):
				var ang: float = time_alive * 10.0 + float(i) * (TAU / 3.0)
				var ember: Vector2 = lifted_pos - dir * (6.0 + float(i) * 7.0) + Vector2(cos(ang), sin(ang)) * (6.0 + float(i) * 2.0)
				ci.draw_circle(ember, 2.5, ArtPalette.FIRE_YELLOW)
		_:
			SupercellDraw.draw_chunky_circle(ci, lifted_pos, maxf(5.0, radius), team_col, ArtPalette.OUTLINE_INK, 1.8, true)
