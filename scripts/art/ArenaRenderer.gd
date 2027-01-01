class_name ArenaRenderer
extends Node2D

## Renders the iconic Supercell Clash Royale 2-lane sunlit arena (390x844 portrait).
## Strictly aligned pixel-for-pixel with PRD Section 2.2 geometry and Section 6.3 API.

const VIEWPORT_W: float = 390.0
const VIEWPORT_H: float = 844.0
const ARENA_RECT: Rect2 = Rect2(16.0, 96.0, 358.0, 548.0)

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

const RED_KING_POS: Vector2 = Vector2(195.0, 134.0)
const RED_LEFT_POS: Vector2 = Vector2(104.0, 212.0)
const RED_RIGHT_POS: Vector2 = Vector2(286.0, 212.0)
const BLUE_KING_POS: Vector2 = Vector2(195.0, 606.0)
const BLUE_LEFT_POS: Vector2 = Vector2(104.0, 528.0)
const BLUE_RIGHT_POS: Vector2 = Vector2(286.0, 528.0)

const FIREBALL_RADIUS: float = 66.0
const BOMBER_SPLASH_RADIUS: float = 44.0

var _time: float = 0.0
var _preview_active: bool = false
var _preview_card_id: String = ""
var _preview_valid_rects: Array[Rect2] = []
var _preview_cursor_pos: Vector2 = Vector2.ZERO
var _preview_is_valid: bool = false

var _double_elixir_mode: bool = false
var _overtime_mode: bool = false
var _ruin_states: Dictionary = {}


func _ready() -> void:
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func set_deploy_preview(active: bool, card_id: String, valid_rects: Array[Rect2], cursor_pos: Vector2, is_valid_pos: bool) -> void:
	_preview_active = active
	_preview_card_id = card_id
	_preview_valid_rects = valid_rects.duplicate()
	_preview_cursor_pos = cursor_pos
	_preview_is_valid = is_valid_pos
	queue_redraw()


func set_double_elixir_mode(enabled: bool) -> void:
	if _double_elixir_mode != enabled:
		_double_elixir_mode = enabled
		queue_redraw()


func set_overtime_mode(enabled: bool) -> void:
	if _overtime_mode != enabled:
		_overtime_mode = enabled
		queue_redraw()


func set_tower_ruin_state(team: int, slot: String, destroyed: bool) -> void:
	var key: String = "%d:%s" % [team, slot]
	_ruin_states[key] = destroyed
	queue_redraw()


func reset_visuals() -> void:
	_preview_active = false
	_preview_card_id = ""
	_preview_valid_rects.clear()
	_preview_cursor_pos = Vector2.ZERO
	_preview_is_valid = false
	_double_elixir_mode = false
	_overtime_mode = false
	_ruin_states.clear()
	queue_redraw()


func _draw() -> void:
	_draw_outer_backdrop()
	_draw_grass_checkerboard()
	_draw_lane_paths()
	_draw_tower_pads()
	_draw_river()
	_draw_bridges()
	_draw_stone_walls_and_props()
	if _preview_active:
		_draw_deploy_preview()
	if _double_elixir_mode or _overtime_mode:
		_draw_hype_border_glow()


func _draw_outer_backdrop() -> void:
	# Full-bleed dark forest/slate stadium backing (extends past 390x844 for tall/wide iPhones)
	draw_rect(Rect2(-120.0, -120.0, VIEWPORT_W + 240.0, VIEWPORT_H + 240.0), Color("#253624"), true)
	# Top HUD stadium arch backing
	draw_rect(Rect2(-120.0, -120.0, VIEWPORT_W + 240.0, 216.0), Color("#1A2333"), true)
	# Bottom card dock rich slate backing
	draw_rect(Rect2(-120.0, 646.0, VIEWPORT_W + 240.0, 320.0), ArtPalette.DOCK_BG, true)
	# Subtle bevel divider line at top of dock
	draw_line(Vector2(0.0, 647.0), Vector2(VIEWPORT_W, 647.0), Color("#465B7D"), 2.0)


func _draw_grass_checkerboard() -> void:
	var cols: int = 12
	var rows: int = 18
	var tile_w: float = ARENA_RECT.size.x / float(cols)
	var tile_h: float = ARENA_RECT.size.y / float(rows)

	# Base sunlit lawn fill
	draw_rect(ARENA_RECT, ArtPalette.GRASS_LIGHT, true)

	for r in range(rows):
		var y0: float = ARENA_RECT.position.y + float(r) * tile_h
		for c in range(cols):
			var x0: float = ARENA_RECT.position.x + float(c) * tile_w
			var is_dark: bool = ((r + c) % 2) == 1
			if is_dark:
				draw_rect(Rect2(x0, y0, tile_w + 0.5, tile_h + 0.5), ArtPalette.GRASS_DARK, true)

	# Subtle warm sunlit highlight near center battlefield
	var sun_pts: PackedVector2Array = SupercellDraw.build_ellipse_points(Vector2(CENTER_X, RIVER_CENTER_Y), 155.0, 210.0, 20)
	if sun_pts.size() >= 3:
		draw_colored_polygon(sun_pts, Color(1.0, 0.98, 0.72, 0.06))

	# Calm, sparse grass tufts along outer edges (low noise!)
	var tuft_positions: Array[Vector2] = [
		Vector2(40.0, 148.0), Vector2(348.0, 152.0),
		Vector2(44.0, 286.0), Vector2(344.0, 294.0),
		Vector2(46.0, 446.0), Vector2(346.0, 452.0),
		Vector2(42.0, 586.0), Vector2(348.0, 580.0),
		Vector2(195.0, 274.0), Vector2(195.0, 468.0),
	]
	for tp in tuft_positions:
		draw_line(tp, tp + Vector2(-3.0, -5.0), ArtPalette.GRASS_TUFTS, 1.8, true)
		draw_line(tp, tp + Vector2(0.0, -6.5), ArtPalette.GRASS_TUFTS, 1.8, true)
		draw_line(tp, tp + Vector2(3.5, -4.5), ArtPalette.GRASS_TUFTS, 1.8, true)


func _draw_lane_paths() -> void:
	var lane_w: float = 34.0
	var half_w: float = lane_w * 0.5

	# Left & Right main lane stone paths (Red Princess -> Bridge -> Blue Princess)
	var left_path: Rect2 = Rect2(LEFT_LANE_X - half_w, RED_LEFT_POS.y - 12.0, lane_w, BLUE_LEFT_POS.y - RED_LEFT_POS.y + 24.0)
	var right_path: Rect2 = Rect2(RIGHT_LANE_X - half_w, RED_RIGHT_POS.y - 12.0, lane_w, BLUE_RIGHT_POS.y - RED_RIGHT_POS.y + 24.0)
	# Top & bottom cross-paths connecting Princesses behind King
	var top_cross: Rect2 = Rect2(LEFT_LANE_X - 10.0, RED_LEFT_POS.y - 13.0, RIGHT_LANE_X - LEFT_LANE_X + 20.0, 26.0)
	var bot_cross: Rect2 = Rect2(LEFT_LANE_X - 10.0, BLUE_LEFT_POS.y - 13.0, RIGHT_LANE_X - LEFT_LANE_X + 20.0, 26.0)
	# Short royal stems to King Towers
	var top_stem: Rect2 = Rect2(CENTER_X - 15.0, RED_KING_POS.y, 30.0, RED_LEFT_POS.y - RED_KING_POS.y)
	var bot_stem: Rect2 = Rect2(CENTER_X - 15.0, BLUE_LEFT_POS.y, 30.0, BLUE_KING_POS.y - BLUE_LEFT_POS.y)

	var all_paths: Array[Rect2] = [left_path, right_path, top_cross, bot_cross, top_stem, bot_stem]
	for p in all_paths:
		var edge_rect: Rect2 = p.grow(2.5)
		var edge_pts: PackedVector2Array = SupercellDraw.build_rounded_rect_points(edge_rect, 10.0, 5)
		if edge_pts.size() >= 3:
			draw_colored_polygon(edge_pts, ArtPalette.LANE_PATH_EDGE)
	for p in all_paths:
		var pts: PackedVector2Array = SupercellDraw.build_rounded_rect_points(p, 8.0, 5)
		if pts.size() >= 3:
			draw_colored_polygon(pts, ArtPalette.LANE_PATH)

	# Warm flagstone seam tiles along both vertical lanes
	var stone_ys: Array[float] = [248.0, 276.0, 304.0, 330.0, 412.0, 438.0, 466.0, 494.0]
	for sy in stone_ys:
		for lx in [LEFT_LANE_X, RIGHT_LANE_X]:
			var slab: Rect2 = Rect2(lx - 12.0, sy - 8.0, 24.0, 16.0)
			var slab_pts: PackedVector2Array = SupercellDraw.build_rounded_rect_points(slab, 4.0, 3)
			if slab_pts.size() >= 3:
				draw_colored_polygon(slab_pts, ArtPalette.LANE_PATH_LIGHT)
				var closed: PackedVector2Array = PackedVector2Array(slab_pts)
				closed.append(slab_pts[0])
				draw_polyline(closed, Color(ArtPalette.LANE_GROOVE.r, ArtPalette.LANE_GROOVE.g, ArtPalette.LANE_GROOVE.b, 0.45), 1.2, true)

	# Subtle dotted center lane guides
	var dot_ys: Array[float] = [258.0, 288.0, 318.0, 422.0, 452.0, 482.0]
	for dy in dot_ys:
		draw_circle(Vector2(LEFT_LANE_X, dy), 2.1, Color(1.0, 0.97, 0.86, 0.48))
		draw_circle(Vector2(RIGHT_LANE_X, dy), 2.1, Color(1.0, 0.97, 0.86, 0.48))


func _draw_tower_pads() -> void:
	var pads: Array[Dictionary] = [
		{"pos": RED_KING_POS, "r": 33.0, "team": 1, "slot": "king"},
		{"pos": RED_LEFT_POS, "r": 27.0, "team": 1, "slot": "princess_left"},
		{"pos": RED_RIGHT_POS, "r": 27.0, "team": 1, "slot": "princess_right"},
		{"pos": BLUE_KING_POS, "r": 33.0, "team": 0, "slot": "king"},
		{"pos": BLUE_LEFT_POS, "r": 27.0, "team": 0, "slot": "princess_left"},
		{"pos": BLUE_RIGHT_POS, "r": 27.0, "team": 0, "slot": "princess_right"},
	]
	for pad in pads:
		var pos: Vector2 = pad["pos"]
		var r: float = pad["r"]
		var team: int = pad["team"]
		var slot: String = pad["slot"]
		var rect: Rect2 = Rect2(pos.x - r, pos.y - r * 0.88, r * 2.0, r * 1.76)
		SupercellDraw.draw_rounded_box(self, rect, 9.0, Color("#C6BC9E"), ArtPalette.LANE_GROOVE, 2.0, false)
		var inner_rect: Rect2 = rect.grow(-4.0)
		var inner_pts: PackedVector2Array = SupercellDraw.build_rounded_rect_points(inner_rect, 6.0, 4)
		if inner_pts.size() >= 3:
			var team_tint: Color = ArtPalette.get_team_primary(team)
			draw_colored_polygon(inner_pts, ArtPalette.blend(Color("#B6AB8C"), team_tint, 0.14))

		var key: String = "%d:%s" % [team, slot]
		if _ruin_states.get(key, false):
			var scorch: PackedVector2Array = SupercellDraw.build_ellipse_points(pos, r * 0.92, r * 0.72, 16)
			if scorch.size() >= 3:
				draw_colored_polygon(scorch, Color(0.14, 0.11, 0.10, 0.42))


func _draw_river() -> void:
	var river_x: float = ARENA_RECT.position.x
	var river_w: float = ARENA_RECT.size.x
	var river_h: float = RIVER_BOTTOM_Y - RIVER_TOP_Y

	# Top & bottom grass-to-river undercut banks
	draw_rect(Rect2(river_x, RIVER_TOP_Y - 4.0, river_w, 5.0), Color("#46752B"), true)
	draw_rect(Rect2(river_x, RIVER_BOTTOM_Y - 1.0, river_w, 5.0), Color("#46752B"), true)

	# Deep river bed
	draw_rect(Rect2(river_x, RIVER_TOP_Y, river_w, river_h), ArtPalette.RIVER_DEEP, true)

	# Bright mid turquoise current band
	draw_rect(Rect2(river_x, RIVER_TOP_Y + 4.0, river_w, river_h - 8.0), ArtPalette.RIVER_MID, true)

	# Subtle lighter central flow band
	var sway: float = sin(_time * 2.2) * 1.4
	draw_rect(Rect2(river_x, RIVER_CENTER_Y - 5.0 + sway * 0.4, river_w, 10.0), Color(ArtPalette.RIVER_LIGHT.r, ArtPalette.RIVER_LIGHT.g, ArtPalette.RIVER_LIGHT.b, 0.42), true)

	# Flowing animated white/aqua foam streaks clipped cleanly inside ARENA_RECT
	var streak_count: int = 9
	var spacing: float = river_w / float(streak_count)
	for i in range(streak_count):
		var speed: float = 22.0 if (i % 2 == 0) else 16.0
		var raw_x: float = fmod(float(i) * spacing + _time * speed, river_w)
		var sx: float = river_x + raw_x
		var sy: float = RIVER_TOP_Y + 8.0 + float(i % 3) * 7.5 + sin(_time * 3.0 + float(i)) * 1.2
		var len_x: float = 16.0 + float(i % 3) * 6.0
		var x1: float = clampf(sx, river_x + 3.0, ARENA_RECT.end.x - 3.0)
		var x2: float = clampf(sx + len_x, river_x + 3.0, ARENA_RECT.end.x - 3.0)
		if x2 - x1 > 3.0:
			draw_line(Vector2(x1, sy), Vector2(x2, sy), Color(ArtPalette.RIVER_FOAM.r, ArtPalette.RIVER_FOAM.g, ArtPalette.RIVER_FOAM.b, 0.72), 2.2, true)

	# Gentle shore foam dots along top & bottom river edges
	for i in range(14):
		var fx: float = river_x + 12.0 + float(i) * 25.5
		var pulse: float = 0.45 + 0.35 * sin(_time * 2.8 + float(i) * 0.9)
		draw_circle(Vector2(fx, RIVER_TOP_Y + 2.5), 1.8, Color(ArtPalette.RIVER_FOAM.r, ArtPalette.RIVER_FOAM.g, ArtPalette.RIVER_FOAM.b, pulse))
		draw_circle(Vector2(fx + 8.0, RIVER_BOTTOM_Y - 2.5), 1.8, Color(ArtPalette.RIVER_FOAM.r, ArtPalette.RIVER_FOAM.g, ArtPalette.RIVER_FOAM.b, pulse))

	# Crisp river bank border lines
	draw_line(Vector2(river_x, RIVER_TOP_Y), Vector2(ARENA_RECT.end.x, RIVER_TOP_Y), ArtPalette.OUTLINE_INK, 2.0)
	draw_line(Vector2(river_x, RIVER_BOTTOM_Y), Vector2(ARENA_RECT.end.x, RIVER_BOTTOM_Y), ArtPalette.OUTLINE_INK, 2.0)


func _draw_bridges() -> void:
	for bx in [LEFT_LANE_X, RIGHT_LANE_X]:
		_draw_single_bridge(bx)


func _draw_single_bridge(center_x: float) -> void:
	var bridge_rect: Rect2 = Rect2(center_x - BRIDGE_HALF_W, BRIDGE_TOP_Y, BRIDGE_WIDTH, BRIDGE_BOTTOM_Y - BRIDGE_TOP_Y)

	# Cast shadow onto the turquoise river below
	var shadow_rect: Rect2 = Rect2(bridge_rect.position.x + 2.0, bridge_rect.position.y + 5.0, bridge_rect.size.x, bridge_rect.size.y + 2.0)
	var sh_pts: PackedVector2Array = SupercellDraw.build_rounded_rect_points(shadow_rect, 5.0, 4)
	if sh_pts.size() >= 3:
		draw_colored_polygon(sh_pts, Color(0.05, 0.16, 0.22, 0.42))

	# Dark oak support beams underneath
	SupercellDraw.draw_rounded_box(self, bridge_rect, 4.0, ArtPalette.BRIDGE_DARK, ArtPalette.OUTLINE_INK, 2.2, false)

	# 6 horizontal chunky oak planks
	var plank_count: int = 6
	var plank_h: float = (bridge_rect.size.y - 4.0) / float(plank_count)
	for i in range(plank_count):
		var py: float = bridge_rect.position.y + 2.0 + float(i) * plank_h
		var p_rect: Rect2 = Rect2(bridge_rect.position.x + 3.0, py, bridge_rect.size.x - 6.0, plank_h - 1.2)
		var tone: Color = ArtPalette.BRIDGE_WOOD if (i % 2 == 0) else ArtPalette.BRIDGE_LIGHT
		var p_pts: PackedVector2Array = SupercellDraw.build_rounded_rect_points(p_rect, 2.0, 3)
		if p_pts.size() >= 3:
			draw_colored_polygon(p_pts, tone)
			# Plank top edge highlight
			draw_line(Vector2(p_rect.position.x + 2.0, p_rect.position.y + 1.0), Vector2(p_rect.end.x - 2.0, p_rect.position.y + 1.0), Color(1.0, 0.94, 0.80, 0.30), 1.0)
		# Tiny iron nail studs on plank ends
		draw_circle(Vector2(p_rect.position.x + 4.5, p_rect.get_center().y), 1.3, ArtPalette.OUTLINE_INK)
		draw_circle(Vector2(p_rect.end.x - 4.5, p_rect.get_center().y), 1.3, ArtPalette.OUTLINE_INK)

	# Left & Right rope/wood side guardrails
	var left_rail: Rect2 = Rect2(bridge_rect.position.x - 1.5, bridge_rect.position.y + 1.0, 5.0, bridge_rect.size.y - 2.0)
	var right_rail: Rect2 = Rect2(bridge_rect.end.x - 3.5, bridge_rect.position.y + 1.0, 5.0, bridge_rect.size.y - 2.0)
	SupercellDraw.draw_rounded_box(self, left_rail, 2.0, ArtPalette.BRIDGE_ROPE, ArtPalette.OUTLINE_INK, 1.6, false)
	SupercellDraw.draw_rounded_box(self, right_rail, 2.0, ArtPalette.BRIDGE_ROPE, ArtPalette.OUTLINE_INK, 1.6, false)

	# 4 chunky stone/wood corner bridge posts
	var posts: Array[Vector2] = [
		Vector2(bridge_rect.position.x + 1.0, bridge_rect.position.y + 2.0),
		Vector2(bridge_rect.end.x - 1.0, bridge_rect.position.y + 2.0),
		Vector2(bridge_rect.position.x + 1.0, bridge_rect.end.y - 2.0),
		Vector2(bridge_rect.end.x - 1.0, bridge_rect.end.y - 2.0),
	]
	for p in posts:
		SupercellDraw.draw_chunky_circle(self, p, 4.4, ArtPalette.STONE_LIGHT, ArtPalette.OUTLINE_INK, 1.8, true)


func _draw_stone_walls_and_props() -> void:
	# Inner subtle shadow cast by the stone walls onto grass
	draw_rect(Rect2(ARENA_RECT.position.x, ARENA_RECT.position.y, ARENA_RECT.size.x, 5.0), Color(0.08, 0.14, 0.08, 0.24), true)
	draw_rect(Rect2(ARENA_RECT.position.x, ARENA_RECT.position.y, 5.0, ARENA_RECT.size.y), Color(0.08, 0.14, 0.08, 0.20), true)
	draw_rect(Rect2(ARENA_RECT.end.x - 5.0, ARENA_RECT.position.y, 5.0, ARENA_RECT.size.y), Color(0.08, 0.14, 0.08, 0.20), true)

	# Left & Right 2.5D stone trim walls (x: 0..16, x: 374..390)
	var left_wall: Rect2 = Rect2(0.0, ARENA_RECT.position.y - 6.0, 16.0, ARENA_RECT.size.y + 12.0)
	var right_wall: Rect2 = Rect2(ARENA_RECT.end.x, ARENA_RECT.position.y - 6.0, 16.0, ARENA_RECT.size.y + 12.0)
	var top_wall: Rect2 = Rect2(0.0, ARENA_RECT.position.y - 8.0, VIEWPORT_W, 8.0)
	var bot_wall: Rect2 = Rect2(0.0, ARENA_RECT.end.y, VIEWPORT_W, 6.0)

	draw_rect(left_wall, ArtPalette.STONE_WALL, true)
	draw_rect(right_wall, ArtPalette.STONE_WALL, true)
	draw_rect(top_wall, ArtPalette.STONE_WALL_HIGHLIGHT, true)
	draw_rect(bot_wall, ArtPalette.STONE_WALL_DARK, true)

	# Top bevel strips on side walls
	draw_rect(Rect2(2.0, ARENA_RECT.position.y, 4.0, ARENA_RECT.size.y), ArtPalette.STONE_WALL_HIGHLIGHT, true)
	draw_rect(Rect2(ARENA_RECT.end.x + 2.0, ARENA_RECT.position.y, 4.0, ARENA_RECT.size.y), ArtPalette.STONE_WALL_HIGHLIGHT, true)

	# Stone masonry brick seams along left & right walls
	var brick_step: float = 34.0
	var y_cursor: float = ARENA_RECT.position.y + 16.0
	while y_cursor < ARENA_RECT.end.y - 8.0:
		draw_line(Vector2(0.0, y_cursor), Vector2(16.0, y_cursor), ArtPalette.STONE_WALL_DARK, 1.8)
		draw_line(Vector2(ARENA_RECT.end.x, y_cursor), Vector2(VIEWPORT_W, y_cursor), ArtPalette.STONE_WALL_DARK, 1.8)
		y_cursor += brick_step

	# Crisp dark inner arena perimeter border
	draw_rect(ARENA_RECT, ArtPalette.OUTLINE_INK, false, 2.6)

	# Decorative bushes tucked neatly along the outer stone walls (never intruding on lanes!)
	var bush_spots: Array[Vector2] = [
		Vector2(8.0, 224.0), Vector2(382.0, 224.0),
		Vector2(8.0, 316.0), Vector2(382.0, 316.0),
		Vector2(8.0, 424.0), Vector2(382.0, 424.0),
		Vector2(8.0, 516.0), Vector2(382.0, 516.0),
	]
	for bp in bush_spots:
		SupercellDraw.draw_chunky_circle(self, bp, 7.2, ArtPalette.FOLIAGE_MID, ArtPalette.OUTLINE_INK, 1.8, true)
		SupercellDraw.draw_chunky_circle(self, bp + Vector2(0.0, -4.0), 5.0, ArtPalette.FOLIAGE_LIGHT, ArtPalette.OUTLINE_INK, 1.4, true)

	# Corner royal banners + flickering corner torches
	_draw_corner_pillar(Vector2(10.0, ARENA_RECT.position.y + 2.0), ArtPalette.TEAM_RED)
	_draw_corner_pillar(Vector2(380.0, ARENA_RECT.position.y + 2.0), ArtPalette.TEAM_RED)
	_draw_corner_pillar(Vector2(10.0, ARENA_RECT.end.y - 2.0), ArtPalette.TEAM_BLUE)
	_draw_corner_pillar(Vector2(380.0, ARENA_RECT.end.y - 2.0), ArtPalette.TEAM_BLUE)

	# River-side mini stone sluice arches on outer wall
	for ry in [RIVER_TOP_Y - 1.0, RIVER_BOTTOM_Y + 1.0]:
		SupercellDraw.draw_chunky_circle(self, Vector2(10.0, ry), 5.2, ArtPalette.STONE_LIGHT, ArtPalette.OUTLINE_INK, 1.8, true)
		SupercellDraw.draw_chunky_circle(self, Vector2(380.0, ry), 5.2, ArtPalette.STONE_LIGHT, ArtPalette.OUTLINE_INK, 1.8, true)


func _draw_corner_pillar(pos: Vector2, team: int) -> void:
	var pillar_rect: Rect2 = Rect2(pos.x - 8.0, pos.y - 8.0, 16.0, 16.0)
	SupercellDraw.draw_beveled_rect(self, pillar_rect, 4.0, ArtPalette.STONE_LIGHT, ArtPalette.OUTLINE_INK, 2.0, 3.0)
	var team_col: Color = ArtPalette.get_team_primary(team)
	SupercellDraw.draw_outlined_circle(self, pos, 4.5, team_col, ArtPalette.OUTLINE_INK, 1.5)
	# Animated warm torch flame glint
	var flick: float = 0.8 + 0.25 * sin(_time * 9.5 + pos.x * 0.1)
	draw_circle(pos + Vector2(0.0, -1.0), 2.4 * flick, ArtPalette.GOLD_BRIGHT)


func _draw_deploy_preview() -> void:
	var pulse: float = 0.5 + 0.5 * sin(_time * 6.0)

	if _preview_card_id == "fireball":
		# Whole arena subtly tinted amber-orange for spell aiming
		draw_rect(ARENA_RECT, Color(1.0, 0.52, 0.14, 0.08 + pulse * 0.04), true)
		_draw_fireball_reticle(_preview_cursor_pos, pulse)
		return

	# Subtle red tint on enemy side (y: 96..354) to emphasize locked territory
	var enemy_half: Rect2 = Rect2(ARENA_RECT.position.x, ARENA_RECT.position.y, ARENA_RECT.size.x, RIVER_TOP_Y - ARENA_RECT.position.y)
	draw_rect(enemy_half, Color(0.95, 0.22, 0.20, 0.13), true)

	# Glowing translucent cyan-emerald valid deploy rects (including unlocked pockets!)
	var fill_col: Color = Color(
		ArtPalette.DEPLOY_VALID_FILL.r,
		ArtPalette.DEPLOY_VALID_FILL.g,
		ArtPalette.DEPLOY_VALID_FILL.b,
		0.17 + pulse * 0.10
	)
	var border_col: Color = Color(
		ArtPalette.DEPLOY_VALID_BORDER.r,
		ArtPalette.DEPLOY_VALID_BORDER.g,
		ArtPalette.DEPLOY_VALID_BORDER.b,
		0.65 + pulse * 0.30
	)
	for r in _preview_valid_rects:
		var pts: PackedVector2Array = SupercellDraw.build_rounded_rect_points(r, 8.0, 4)
		if pts.size() >= 3:
			draw_colored_polygon(pts, fill_col)
			var closed: PackedVector2Array = PackedVector2Array(pts)
			closed.append(pts[0])
			draw_polyline(closed, border_col, 2.5, true)
		# Bright corner ticks for crisp mobile readability
		var tick: float = 10.0
		draw_line(r.position, r.position + Vector2(tick, 0.0), Color.WHITE, 2.2)
		draw_line(r.position, r.position + Vector2(0.0, tick), Color.WHITE, 2.2)
		draw_line(Vector2(r.end.x, r.position.y), Vector2(r.end.x - tick, r.position.y), Color.WHITE, 2.2)
		draw_line(Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.position.y + tick), Color.WHITE, 2.2)
		draw_line(Vector2(r.position.x, r.end.y), Vector2(r.position.x + tick, r.end.y), Color.WHITE, 2.2)
		draw_line(Vector2(r.position.x, r.end.y), Vector2(r.position.x, r.end.y - tick), Color.WHITE, 2.2)
		draw_line(r.end, r.end - Vector2(tick, 0.0), Color.WHITE, 2.2)
		draw_line(r.end, r.end - Vector2(0.0, tick), Color.WHITE, 2.2)

	# Cursor drop preview (only when cursor is inside or near arena)
	if ARENA_RECT.grow(16.0).has_point(_preview_cursor_pos):
		if _preview_is_valid:
			_draw_troop_formation_preview(_preview_card_id, _preview_cursor_pos, pulse)
		else:
			_draw_invalid_marker(_preview_cursor_pos, pulse)


func _draw_troop_formation_preview(card_id: String, pos: Vector2, pulse: float) -> void:
	var offsets: Array[Vector2] = [Vector2.ZERO]
	var ring_r: float = 13.0
	match card_id:
		"archers":
			offsets = [Vector2(-14.0, 0.0), Vector2(14.0, 0.0)]
			ring_r = 10.0
		"imp_swarm":
			offsets = [Vector2(0.0, -12.0), Vector2(-14.0, 10.0), Vector2(14.0, 10.0)]
			ring_r = 9.0
		"giant":
			offsets = [Vector2.ZERO]
			ring_r = 19.0
		"bomber":
			offsets = [Vector2.ZERO]
			ring_r = 12.0
		_:
			offsets = [Vector2.ZERO]
			ring_r = 13.0

	if card_id == "bomber":
		draw_arc(pos, BOMBER_SPLASH_RADIUS, 0.0, TAU, 28, Color(1.0, 0.78, 0.25, 0.45), 1.8, true)

	for off in offsets:
		var p: Vector2 = pos + off
		SupercellDraw.draw_shadow_ellipse(self, p + Vector2(0.0, 3.0), ring_r * 0.9, ring_r * 0.55, 0.25)
		draw_circle(p, ring_r, Color(0.22, 0.72, 1.0, 0.28 + pulse * 0.14))
		draw_arc(p, ring_r + pulse * 2.5, 0.0, TAU, 20, Color(0.80, 0.97, 1.0, 0.92), 2.2, true)
		draw_circle(p, 3.2, Color.WHITE)


func _draw_fireball_reticle(pos: Vector2, pulse: float) -> void:
	if not ARENA_RECT.grow(24.0).has_point(pos):
		return
	var r: float = FIREBALL_RADIUS
	# Translucent fiery blast fill
	draw_circle(pos, r, Color(ArtPalette.FIREBALL_RETICLE_FILL.r, ArtPalette.FIREBALL_RETICLE_FILL.g, ArtPalette.FIREBALL_RETICLE_FILL.b, 0.18 + pulse * 0.10))
	# Outer solid warning ring
	draw_arc(pos, r, 0.0, TAU, 36, ArtPalette.FIREBALL_RETICLE, 3.0, true)
	# Rotating segmented inner ring
	var segs: int = 12
	var rot: float = _time * 1.8
	for i in range(segs):
		var a0: float = rot + (TAU * float(i)) / float(segs)
		var a1: float = a0 + (TAU / float(segs)) * 0.55
		draw_arc(pos, r - 6.0, a0, a1, 4, ArtPalette.GOLD_BRIGHT, 2.0, true)
	# Crisp center crosshairs
	var cross: float = 12.0 + pulse * 3.0
	draw_line(pos + Vector2(-cross, 0.0), pos + Vector2(cross, 0.0), ArtPalette.GOLD_BRIGHT, 2.2, true)
	draw_line(pos + Vector2(0.0, -cross), pos + Vector2(0.0, cross), ArtPalette.GOLD_BRIGHT, 2.2, true)
	SupercellDraw.draw_outlined_circle(self, pos, 5.0, ArtPalette.FIRE_ORANGE, ArtPalette.OUTLINE_INK, 1.6)


func _draw_invalid_marker(pos: Vector2, pulse: float) -> void:
	var r: float = 17.0 + pulse * 2.0
	draw_circle(pos, r, ArtPalette.DEPLOY_INVALID_FILL)
	draw_arc(pos, r, 0.0, TAU, 24, ArtPalette.RED_LIGHT, 2.6, true)
	var d: float = 8.0
	draw_line(pos + Vector2(-d, -d), pos + Vector2(d, d), Color.WHITE, 3.2, true)
	draw_line(pos + Vector2(d, -d), pos + Vector2(-d, d), Color.WHITE, 3.2, true)


func _draw_hype_border_glow() -> void:
	var pulse: float = 0.5 + 0.5 * sin(_time * (8.0 if _overtime_mode else 4.8))
	var glow_col: Color = ArtPalette.RED_LIGHT if _overtime_mode else ArtPalette.GOLD_BRIGHT
	var secondary_col: Color = ArtPalette.GOLD_BRIGHT if _overtime_mode else ArtPalette.ELIXIR_BRIGHT

	# Layered soft glowing inner border frame
	draw_rect(ARENA_RECT.grow(-2.0), Color(glow_col.r, glow_col.g, glow_col.b, 0.25 + pulse * 0.25), false, 6.0)
	draw_rect(ARENA_RECT.grow(-1.0), Color(secondary_col.r, secondary_col.g, secondary_col.b, 0.45 + pulse * 0.35), false, 2.4)

	# Sparkling shimmer motes orbiting perimeter edges
	for i in range(6):
		var phase: float = fmod(_time * 0.45 + float(i) / 6.0, 1.0)
		var perim_pos: Vector2 = _sample_arena_perimeter(phase)
		SupercellDraw.draw_starburst(self, perim_pos, 5.5 + pulse * 2.0, 2.2, 4, ArtPalette.GOLD_SHINE, _time * 2.5 + float(i))


func _sample_arena_perimeter(t: float) -> Vector2:
	var w: float = ARENA_RECT.size.x
	var h: float = ARENA_RECT.size.y
	var total: float = (w + h) * 2.0
	var d: float = fmod(maxf(0.0, t), 1.0) * total
	if d < w:
		return Vector2(ARENA_RECT.position.x + d, ARENA_RECT.position.y)
	d -= w
	if d < h:
		return Vector2(ARENA_RECT.end.x, ARENA_RECT.position.y + d)
	d -= h
	if d < w:
		return Vector2(ARENA_RECT.end.x - d, ARENA_RECT.end.y)
	d -= w
	return Vector2(ARENA_RECT.position.x, ARENA_RECT.end.y - d)
