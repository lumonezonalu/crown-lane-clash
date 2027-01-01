class_name TowerRenderer
extends RefCounted

## Renders Clash Royale-style 2.5D Crown Towers (King Tower & Princess Towers)
## with battlements, team banners, rotating defenders/cannons, sleeping Zzz hatch,
## damage cracks, rubble craters, recoil, hit flash, and numeric HP bars.


static func draw_tower(
	ci: CanvasItem,
	tower_slot: String,
	team: int,
	pos: Vector2,
	radius: float,
	hp: float,
	max_hp: float,
	is_awake: bool,
	is_destroyed: bool,
	aim_dir: Vector2,
	recoil: float,
	hit_flash: float,
	anim_time: float,
	font: Font
) -> void:
	var is_king: bool = (tower_slot == "king")
	if is_destroyed:
		_draw_rubble_ruin(ci, pos, radius, team, is_king, anim_time)
		return

	var hp_ratio: float = clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
	var team_col: Color = ArtPalette.get_team_primary(team)
	var team_light: Color = ArtPalette.get_team_light(team)
	var team_dark: Color = ArtPalette.get_team_dark(team)
	var safe_dir: Vector2 = aim_dir.normalized() if aim_dir.length_squared() > 0.001 else (Vector2.UP if team == ArtPalette.TEAM_BLUE else Vector2.DOWN)

	# Ground blob shadow
	SupercellDraw.draw_shadow_ellipse(ci, pos + Vector2(0.0, radius * 0.34), radius * 1.12, radius * 0.78, 0.34)

	if is_king:
		_draw_king_tower(ci, pos, radius, team, team_col, team_light, team_dark, hp_ratio, is_awake, safe_dir, recoil, anim_time, font)
	else:
		_draw_princess_tower(ci, pos, radius, team, team_col, team_light, team_dark, hp_ratio, safe_dir, recoil, anim_time)

	# White impact hit-flash overlay
	if hit_flash > 0.01:
		var flash_alpha: float = clampf(hit_flash * 0.65, 0.0, 0.70)
		var flash_rect: Rect2 = Rect2(pos.x - radius * 0.92, pos.y - radius * 0.92, radius * 1.84, radius * 1.84)
		var f_pts: PackedVector2Array = SupercellDraw.build_rounded_rect_points(flash_rect, 8.0, 4)
		if f_pts.size() >= 3:
			ci.draw_colored_polygon(f_pts, Color(1.0, 0.98, 0.90, flash_alpha))

	# Crisp team-colored HP bar with numeric HP
	var bar_w: float = radius * 2.15 if is_king else radius * 2.10
	var bar_h: float = 11.0 if is_king else 9.5
	# Keep Red King HP bar cleanly inside arena (y >= 94, never clipping into top HUD)
	var bar_y: float = pos.y - radius - 10.0 if (is_king and team == ArtPalette.TEAM_RED) else (pos.y - radius - 15.0)
	var hp_str: String = str(maxi(0, int(ceil(hp))))
	SupercellDraw.draw_hp_bar(ci, Vector2(pos.x, bar_y), bar_w, bar_h, hp_ratio, team, true, font, hp_str)


static func _draw_princess_tower(
	ci: CanvasItem,
	pos: Vector2,
	radius: float,
	team: int,
	team_col: Color,
	team_light: Color,
	team_dark: Color,
	hp_ratio: float,
	aim_dir: Vector2,
	recoil: float,
	anim_time: float
) -> void:
	var half_w: float = radius * 0.88
	var half_h: float = radius * 0.88

	# 1. Chunky dark stone foundation plinth
	var base_rect: Rect2 = Rect2(pos.x - half_w - 2.0, pos.y - half_h + 3.0, (half_w + 2.0) * 2.0, (half_h) * 2.0)
	SupercellDraw.draw_beveled_rect(ci, base_rect, 7.0, ArtPalette.STONE_DARK, ArtPalette.OUTLINE_PLUM, 2.4, 4.0)

	# 2. Main stone tower keep body
	var body_rect: Rect2 = Rect2(pos.x - half_w, pos.y - half_h - 3.0, half_w * 2.0, half_h * 1.92)
	SupercellDraw.draw_beveled_rect(ci, body_rect, 6.0, ArtPalette.STONE_MID, ArtPalette.OUTLINE_PLUM, 2.4, 5.0)

	# Subtle stone masonry lines
	var wall_y: float = pos.y + half_h * 0.32
	ci.draw_line(Vector2(body_rect.position.x + 3.0, wall_y), Vector2(body_rect.end.x - 3.0, wall_y), ArtPalette.STONE_DARK, 1.4)

	# Team-colored roof trim & front royal tapestry banner
	var trim_rect: Rect2 = Rect2(body_rect.position.x + 1.5, body_rect.position.y + 1.5, body_rect.size.x - 3.0, 7.5)
	SupercellDraw.draw_rounded_box(ci, trim_rect, 3.0, team_col, ArtPalette.OUTLINE_PLUM, 1.6, true)

	# Front draped cloth banner facing the battlefield center
	var banner_dir_y: float = 1.0 if team == ArtPalette.TEAM_RED else -1.0
	var b_top: float = pos.y + banner_dir_y * (half_h * 0.16)
	var b_w: float = 12.0
	var b_h: float = 14.0
	var banner_pts: PackedVector2Array = PackedVector2Array([
		Vector2(pos.x - b_w * 0.5, b_top),
		Vector2(pos.x + b_w * 0.5, b_top),
		Vector2(pos.x + b_w * 0.5, b_top + banner_dir_y * b_h * 0.72),
		Vector2(pos.x, b_top + banner_dir_y * b_h),
		Vector2(pos.x - b_w * 0.5, b_top + banner_dir_y * b_h * 0.72),
	])
	SupercellDraw.draw_outlined_polygon(ci, banner_pts, team_col, ArtPalette.OUTLINE_PLUM, 1.5)
	# Gold stripe down banner
	ci.draw_line(Vector2(pos.x, b_top + banner_dir_y * 2.0), Vector2(pos.x, b_top + banner_dir_y * (b_h * 0.65)), ArtPalette.GOLD_BRIGHT, 2.0)

	# 3. Recessed upper wooden platform
	var plat_rect: Rect2 = Rect2(pos.x - half_w * 0.72, pos.y - half_h * 0.68 - 3.0, half_w * 1.44, half_h * 1.24)
	SupercellDraw.draw_rounded_box(ci, plat_rect, 4.0, ArtPalette.BRIDGE_WOOD, ArtPalette.OUTLINE_PLUM, 1.6, false)

	# 4. 4 chunky corner battlements (merlons)
	var merlon_s: float = 8.2
	var corners: Array[Vector2] = [
		Vector2(body_rect.position.x + 1.0, body_rect.position.y - 2.0),
		Vector2(body_rect.end.x - merlon_s - 1.0, body_rect.position.y - 2.0),
		Vector2(body_rect.position.x + 1.0, body_rect.end.y - merlon_s - 2.0),
		Vector2(body_rect.end.x - merlon_s - 1.0, body_rect.end.y - merlon_s - 2.0),
	]
	for c in corners:
		SupercellDraw.draw_beveled_rect(ci, Rect2(c, Vector2(merlon_s, merlon_s)), 2.2, ArtPalette.STONE_LIGHT, ArtPalette.OUTLINE_PLUM, 1.6, 2.0)

	# 5. Damage cracks when below 60% HP
	if hp_ratio < 0.60:
		_draw_damage_cracks(ci, pos, half_w, hp_ratio, anim_time)

	# 6. Cute Princess Archer defender peeking on top, rotating toward aim_dir!
	var recoil_off: Vector2 = -aim_dir * clampf(recoil, 0.0, 1.0) * 4.5
	var bob_y: float = sin(anim_time * 3.8 + pos.x * 0.05) * 1.0
	var archer_pos: Vector2 = pos + Vector2(0.0, -4.5 + bob_y) + recoil_off

	# Archer shoulders/cloak
	SupercellDraw.draw_chunky_ellipse(ci, archer_pos + Vector2(0.0, 3.5), 8.2, 5.6, team_col, ArtPalette.OUTLINE_PLUM, 1.8, true)
	# Drawn wooden bow rotated along aim_dir
	var ang: float = aim_dir.angle()
	var bow_c: Vector2 = archer_pos + aim_dir * 7.5
	var perp: Vector2 = Vector2(-aim_dir.y, aim_dir.x)
	var bow_top: Vector2 = bow_c + perp * 6.5 - aim_dir * 2.0
	var bow_bot: Vector2 = bow_c - perp * 6.5 - aim_dir * 2.0
	ci.draw_arc(bow_c - aim_dir * 3.5, 7.2, ang - 1.05, ang + 1.05, 10, ArtPalette.BRIDGE_DARK, 3.0, true)
	ci.draw_arc(bow_c - aim_dir * 3.5, 7.2, ang - 1.05, ang + 1.05, 10, ArtPalette.BRIDGE_LIGHT, 1.4, true)
	# Bowstring + arrow tip
	var pull_pt: Vector2 = archer_pos + aim_dir * (3.5 - clampf(recoil, 0.0, 1.0) * 2.5)
	ci.draw_line(bow_top, pull_pt, Color("#EFEAD8"), 1.1, true)
	ci.draw_line(bow_bot, pull_pt, Color("#EFEAD8"), 1.1, true)
	ci.draw_line(pull_pt, archer_pos + aim_dir * 12.5, ArtPalette.STEEL_LIGHT, 1.8, true)

	# Cute Princess head + golden hair + tiny crown
	SupercellDraw.draw_chunky_circle(ci, archer_pos, 6.2, ArtPalette.SKIN_LIGHT, ArtPalette.OUTLINE_PLUM, 1.8, true)
	# Hair bun / fringe
	SupercellDraw.draw_chunky_circle(ci, archer_pos - aim_dir * 3.2 + Vector2(0.0, -1.5), 4.0, ArtPalette.HAIR_GOLD, ArtPalette.OUTLINE_PLUM, 1.4, false)
	# Tiny golden princess tiara/crown
	SupercellDraw.draw_crown(ci, archer_pos + Vector2(0.0, -6.4), 9.0, ArtPalette.GOLD_BRIGHT, true)
	# Tiny team accent gem
	ci.draw_circle(archer_pos + Vector2(0.0, 4.5), 2.0, team_light)
	# Subtle dark trim cue
	ci.draw_line(Vector2(body_rect.position.x + 4.0, body_rect.end.y - 2.0), Vector2(body_rect.end.x - 4.0, body_rect.end.y - 2.0), team_dark, 2.0)


static func _draw_king_tower(
	ci: CanvasItem,
	pos: Vector2,
	radius: float,
	team: int,
	team_col: Color,
	team_light: Color,
	team_dark: Color,
	hp_ratio: float,
	is_awake: bool,
	aim_dir: Vector2,
	recoil: float,
	anim_time: float,
	font: Font
) -> void:
	var half_w: float = radius * 0.96
	var half_h: float = radius * 0.90

	# 1. Grand fortress stone base
	var base_rect: Rect2 = Rect2(pos.x - half_w - 2.5, pos.y - half_h + 4.0, (half_w + 2.5) * 2.0, half_h * 2.0)
	SupercellDraw.draw_beveled_rect(ci, base_rect, 8.0, ArtPalette.STONE_DARK, ArtPalette.OUTLINE_PLUM, 2.6, 5.0)

	# 2. Wide royal stone citadel body
	var body_rect: Rect2 = Rect2(pos.x - half_w, pos.y - half_h - 4.0, half_w * 2.0, half_h * 1.94)
	SupercellDraw.draw_beveled_rect(ci, body_rect, 7.0, ArtPalette.STONE_MID, ArtPalette.OUTLINE_PLUM, 2.6, 6.0)

	# Royal gold-trimmed team parapet collar
	var collar_rect: Rect2 = Rect2(body_rect.position.x + 2.0, body_rect.position.y + 2.0, body_rect.size.x - 4.0, 9.0)
	SupercellDraw.draw_rounded_box(ci, collar_rect, 3.5, team_col, ArtPalette.OUTLINE_PLUM, 1.8, true)

	# 4 heavy royal corner turrets
	var tur_s: float = 10.5
	var corners: Array[Vector2] = [
		Vector2(body_rect.position.x - 1.0, body_rect.position.y - 3.0),
		Vector2(body_rect.end.x - tur_s + 1.0, body_rect.position.y - 3.0),
		Vector2(body_rect.position.x - 1.0, body_rect.end.y - tur_s - 2.0),
		Vector2(body_rect.end.x - tur_s + 1.0, body_rect.end.y - tur_s - 2.0),
	]
	for c in corners:
		SupercellDraw.draw_beveled_rect(ci, Rect2(c, Vector2(tur_s, tur_s)), 3.0, ArtPalette.STONE_LIGHT, ArtPalette.OUTLINE_PLUM, 1.8, 2.5)
		ci.draw_circle(c + Vector2(tur_s * 0.5, tur_s * 0.42), 2.4, team_light)

	# Royal arched crest & big golden Crown on the front wall
	var front_dir: float = 1.0 if team == ArtPalette.TEAM_RED else -1.0
	var crest_pos: Vector2 = pos + Vector2(0.0, front_dir * (half_h * 0.56))
	var crest_rect: Rect2 = Rect2(crest_pos.x - 13.0, crest_pos.y - 7.5, 26.0, 15.0)
	SupercellDraw.draw_rounded_box(ci, crest_rect, 4.0, team_dark, ArtPalette.GOLD_MID, 1.8, false)
	SupercellDraw.draw_crown(ci, crest_pos, 14.0, ArtPalette.GOLD_BRIGHT, true)

	# Damage cracks when damaged
	if hp_ratio < 0.65:
		_draw_damage_cracks(ci, pos, half_w, hp_ratio, anim_time)

	# 3. Top central hatch & Royal Cannon OR Sleeping King Hatch
	var hatch_center: Vector2 = pos + Vector2(0.0, -5.0)
	var hatch_rect: Rect2 = Rect2(hatch_center.x - 15.5, hatch_center.y - 12.0, 31.0, 24.0)

	if not is_awake:
		# Closed armored wooden & iron hatch with gold lock ring
		SupercellDraw.draw_beveled_rect(ci, hatch_rect, 5.0, ArtPalette.BRIDGE_WOOD, ArtPalette.OUTLINE_PLUM, 2.0, 3.0)
		ci.draw_line(Vector2(hatch_center.x, hatch_rect.position.y + 2.0), Vector2(hatch_center.x, hatch_rect.end.y - 3.0), ArtPalette.OUTLINE_PLUM, 1.8)
		ci.draw_line(Vector2(hatch_rect.position.x + 2.0, hatch_center.y), Vector2(hatch_rect.end.x - 2.0, hatch_center.y), ArtPalette.BRIDGE_DARK, 1.8)
		SupercellDraw.draw_crown(ci, hatch_center + Vector2(0.0, -1.0), 15.0, ArtPalette.GOLD_MID, true)

		# Cute floating animated "Zzz" bubbles so dormant state is instantly clear
		var z_cycle: float = fmod(anim_time * 0.75, 1.0)
		var z_pos: Vector2 = hatch_center + Vector2(10.0 + sin(anim_time * 2.5) * 3.0, -8.0 - z_cycle * 14.0)
		var z_alpha: float = sin(z_cycle * PI)
		var use_font: Font = font if font != null else UITheme.get_font()
		SupercellDraw.draw_outlined_text(ci, use_font, z_pos, "Zzz", 10, Color(0.95, 0.98, 1.0, z_alpha), HORIZONTAL_ALIGNMENT_CENTER, -1.0, Color(0.10, 0.08, 0.14, z_alpha), 2)
	else:
		# Open dark weapon bay with flipped hatch flaps
		SupercellDraw.draw_rounded_box(ci, hatch_rect, 5.0, Color("#241F2B"), ArtPalette.OUTLINE_PLUM, 2.0, false)
		# Open side hatch doors
		SupercellDraw.draw_rounded_box(ci, Rect2(hatch_rect.position.x - 6.0, hatch_rect.position.y + 2.0, 6.0, 20.0), 2.0, ArtPalette.BRIDGE_WOOD, ArtPalette.OUTLINE_PLUM, 1.5, false)
		SupercellDraw.draw_rounded_box(ci, Rect2(hatch_rect.end.x, hatch_rect.position.y + 2.0, 6.0, 20.0), 2.0, ArtPalette.BRIDGE_WOOD, ArtPalette.OUTLINE_PLUM, 1.5, false)

		# Rotating chunky Royal Cannon!
		var recoil_off: Vector2 = -aim_dir * clampf(recoil, 0.0, 1.0) * 6.0
		var cannon_base: Vector2 = hatch_center + recoil_off
		var perp: Vector2 = Vector2(-aim_dir.y, aim_dir.x)

		# Heavy steel barrel trapezoid
		var barrel_pts: PackedVector2Array = PackedVector2Array([
			cannon_base - aim_dir * 4.0 - perp * 7.2,
			cannon_base + aim_dir * 16.5 - perp * 5.6,
			cannon_base + aim_dir * 16.5 + perp * 5.6,
			cannon_base - aim_dir * 4.0 + perp * 7.2,
		])
		SupercellDraw.draw_outlined_polygon(ci, barrel_pts, ArtPalette.BOMB_MID, ArtPalette.OUTLINE_PLUM, 2.2)

		# Metallic highlight strip along cannon barrel
		ci.draw_line(
			cannon_base + aim_dir * 1.0 - perp * 2.5,
			cannon_base + aim_dir * 14.0 - perp * 2.0,
			Color(0.85, 0.90, 0.96, 0.55),
			2.4,
			true
		)

		# Golden muzzle ring
		var muzzle_a: Vector2 = cannon_base + aim_dir * 15.0 - perp * 6.4
		var muzzle_b: Vector2 = cannon_base + aim_dir * 15.0 + perp * 6.4
		ci.draw_line(muzzle_a, muzzle_b, ArtPalette.GOLD_BRIGHT, 3.8, true)

		# Cannon turret dome + King's golden crown peeking on top
		SupercellDraw.draw_chunky_circle(ci, cannon_base - aim_dir * 2.0, 8.8, team_col, ArtPalette.OUTLINE_PLUM, 2.0, true)
		SupercellDraw.draw_crown(ci, cannon_base - aim_dir * 3.0 + Vector2(0.0, -5.0), 13.0, ArtPalette.GOLD_BRIGHT, true)


static func _draw_damage_cracks(ci: CanvasItem, pos: Vector2, half_w: float, hp_ratio: float, anim_time: float) -> void:
	var c1: Vector2 = pos + Vector2(-half_w * 0.45, -2.0)
	ci.draw_line(c1, c1 + Vector2(5.0, 6.0), ArtPalette.OUTLINE_INK, 1.8, true)
	ci.draw_line(c1 + Vector2(5.0, 6.0), c1 + Vector2(2.0, 12.0), ArtPalette.OUTLINE_INK, 1.5, true)
	if hp_ratio < 0.32:
		var c2: Vector2 = pos + Vector2(half_w * 0.42, 4.0)
		ci.draw_line(c2, c2 + Vector2(-6.0, 5.0), ArtPalette.OUTLINE_INK, 2.0, true)
		ci.draw_line(c2 + Vector2(-6.0, 5.0), c2 + Vector2(-2.0, 11.0), ArtPalette.OUTLINE_INK, 1.6, true)
		# Small rising smoke puff signaling critical HP
		var t: float = fmod(anim_time * 1.4 + pos.x * 0.02, 1.0)
		var puff_pos: Vector2 = pos + Vector2(sin(anim_time * 3.0) * 4.0, -half_w * 0.5 - t * 14.0)
		ci.draw_circle(puff_pos, 4.5 + t * 3.5, Color(0.85, 0.82, 0.78, (1.0 - t) * 0.45))


static func _draw_rubble_ruin(ci: CanvasItem, pos: Vector2, radius: float, team: int, is_king: bool, anim_time: float) -> void:
	var r: float = radius * (1.05 if is_king else 0.98)
	# Dark blast crater ellipse
	var crater: PackedVector2Array = SupercellDraw.build_ellipse_points(pos + Vector2(0.0, 2.0), r, r * 0.78, 18)
	if crater.size() >= 3:
		ci.draw_colored_polygon(crater, Color(0.16, 0.13, 0.12, 0.62))
	var inner_c: PackedVector2Array = SupercellDraw.build_ellipse_points(pos + Vector2(0.0, 2.0), r * 0.68, r * 0.50, 14)
	if inner_c.size() >= 3:
		ci.draw_colored_polygon(inner_c, Color(0.09, 0.07, 0.07, 0.52))

	# Scattered chunky beveled stone rubble chunks
	var chunks: Array[Dictionary] = [
		{"off": Vector2(-r * 0.48, -r * 0.18), "sz": Vector2(11.0, 8.0), "col": ArtPalette.STONE_MID},
		{"off": Vector2(r * 0.22, -r * 0.30), "sz": Vector2(12.0, 9.0), "col": ArtPalette.STONE_LIGHT},
		{"off": Vector2(-r * 0.22, r * 0.24), "sz": Vector2(14.0, 8.5), "col": ArtPalette.STONE_DARK},
		{"off": Vector2(r * 0.32, r * 0.18), "sz": Vector2(10.0, 7.5), "col": ArtPalette.STONE_MID},
		{"off": Vector2(-r * 0.04, -r * 0.06), "sz": Vector2(9.0, 7.0), "col": ArtPalette.STONE_LIGHT},
	]
	for ch in chunks:
		var o: Vector2 = ch["off"]
		var sz: Vector2 = ch["sz"]
		SupercellDraw.draw_beveled_rect(ci, Rect2(pos + o - sz * 0.5, sz), 2.5, ch["col"], ArtPalette.OUTLINE_PLUM, 1.6, 2.0)

	# Fallen broken team flag / wood beam
	var team_col: Color = ArtPalette.get_team_primary(team)
	var pole_a: Vector2 = pos + Vector2(-8.0, 6.0)
	var pole_b: Vector2 = pos + Vector2(12.0, -7.0)
	ci.draw_line(pole_a, pole_b, ArtPalette.BRIDGE_DARK, 3.0, true)
	var flag_pts: PackedVector2Array = PackedVector2Array([
		pole_b,
		pole_b + Vector2(6.0, 5.0),
		pole_b + Vector2(-3.0, 9.0),
	])
	SupercellDraw.draw_outlined_polygon(ci, flag_pts, team_col.darkened(0.18), ArtPalette.OUTLINE_PLUM, 1.4)

	# Subtle lingering wisp of cartoon dust
	var t: float = fmod(anim_time * 0.65 + pos.x * 0.01, 1.0)
	var wisp: Vector2 = pos + Vector2(sin(anim_time * 2.0) * 5.0, -4.0 - t * 14.0)
	ci.draw_circle(wisp, 4.0 + t * 5.0, Color(0.82, 0.78, 0.74, (1.0 - t) * 0.28))
