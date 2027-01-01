class_name HUDController
extends CanvasLayer

## Supercell Clash Royale-style portrait HUD (390x844) with Dynamic Island safe-area
## adaptation, custom-drawn 10-segment Elixir bar, interactive tap/drag 4-card hand +
## NEXT preview, event banners, Title overlay, Pause modal, and Crown Result modal.
## Uses bundled DejaVuSans-Bold exclusively via UITheme.get_font().

signal battle_pressed()
signal pause_pressed()
signal resume_pressed()
signal restart_pressed()
signal menu_pressed()
signal mute_pressed()
signal card_slot_selected(slot_idx: int)
signal card_drag_updated(slot_idx: int, screen_pos: Vector2, active: bool)
signal card_drag_released(slot_idx: int, screen_pos: Vector2)


class _TopScoreCanvas extends Control:
	var blue_crowns: int = 0
	var red_crowns: int = 0

	func _draw() -> void:
		var font: Font = UITheme.get_font()
		var h: float = size.y
		var cy: float = h * 0.5
		# Blue crown pill (left side)
		var blue_rect: Rect2 = Rect2(4.0, 2.0, 74.0, h - 4.0)
		SupercellDraw.draw_rounded_box(self, blue_rect, 11.0, Color("#15325C"), ArtPalette.BLUE_LIGHT, 2.4, true)
		SupercellDraw.draw_crown(self, Vector2(26.0, cy), 22.0, ArtPalette.GOLD_BRIGHT, true)
		SupercellDraw.draw_outlined_text(self, font, Vector2(56.0, cy + 7.0), str(blue_crowns), 19, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, -1.0, ArtPalette.OUTLINE_INK, 2)

		# Red crown pill (right of timer)
		var red_rect: Rect2 = Rect2(204.0, 2.0, 74.0, h - 4.0)
		SupercellDraw.draw_rounded_box(self, red_rect, 11.0, Color("#5C1818"), ArtPalette.RED_LIGHT, 2.4, true)
		SupercellDraw.draw_crown(self, Vector2(226.0, cy), 22.0, ArtPalette.GOLD_BRIGHT, true)
		SupercellDraw.draw_outlined_text(self, font, Vector2(256.0, cy + 7.0), str(red_crowns), 19, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, -1.0, ArtPalette.OUTLINE_INK, 2)


class _CardDockCanvas extends Control:
	signal slot_tapped(slot_idx: int)
	signal slot_drag_changed(slot_idx: int, screen_pos: Vector2, active: bool)
	signal slot_drag_dropped(slot_idx: int, screen_pos: Vector2)

	var elixir: float = GameConfig.START_ELIXIR
	var is_double_elixir: bool = false
	var hand: Array[String] = []
	var next_card: String = ""
	var selected_slot: int = -1
	var anim_time: float = 0.0
	var elixir_flash: float = 0.0

	var _card_lifts: Array[float] = [0.0, 0.0, 0.0, 0.0]
	var _pressed_slot: int = -1
	var _press_origin_global: Vector2 = Vector2.ZERO
	var _is_dragging: bool = false
	var _prev_whole_elixir: int = 5

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func update_visuals(dt: float) -> void:
		anim_time += dt
		elixir_flash = maxf(0.0, elixir_flash - dt * 3.5)
		var whole: int = int(floor(elixir))
		if whole > _prev_whole_elixir:
			elixir_flash = 1.0
		_prev_whole_elixir = whole

		for i: int in range(4):
			var target_lift: float = 12.0 if (i == selected_slot or (i == _pressed_slot and _is_dragging)) else 0.0
			_card_lifts[i] = lerpf(_card_lifts[i], target_lift, clampf(dt * 18.0, 0.0, 1.0))
		queue_redraw()

	func _get_slot_rect(slot_idx: int) -> Rect2:
		# Dock local coords correspond to y = 648..844 -> y=698 is local y=50.
		return Rect2(70.0 + float(slot_idx) * 78.0, 50.0, 72.0, 102.0)

	func _hit_test_slot(local_pos: Vector2) -> int:
		for i: int in range(mini(4, hand.size())):
			var r: Rect2 = _get_slot_rect(i)
			r.position.y -= _card_lifts[i]
			if r.grow(2.0).has_point(local_pos):
				return i
		return -1

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			if mb.button_index != MOUSE_BUTTON_LEFT:
				return
			if mb.pressed:
				var hit: int = _hit_test_slot(mb.position)
				if hit >= 0:
					_pressed_slot = hit
					_press_origin_global = mb.global_position
					_is_dragging = false
					accept_event()
			else:
				if _pressed_slot >= 0:
					var slot_idx: int = _pressed_slot
					var was_drag: bool = _is_dragging
					_pressed_slot = -1
					_is_dragging = false
					if was_drag:
						slot_drag_changed.emit(slot_idx, mb.global_position, false)
						slot_drag_dropped.emit(slot_idx, mb.global_position)
					else:
						slot_tapped.emit(slot_idx)
					accept_event()
		elif event is InputEventMouseMotion:
			if _pressed_slot >= 0:
				var mm: InputEventMouseMotion = event as InputEventMouseMotion
				if not _is_dragging:
					if mm.global_position.distance_to(_press_origin_global) > 10.0 or mm.position.y < 6.0:
						_is_dragging = true
				if _is_dragging:
					slot_drag_changed.emit(_pressed_slot, mm.global_position, true)
					accept_event()

	func _draw() -> void:
		var font: Font = UITheme.get_font()
		# Dock top highlight bezel & rich slate tray
		draw_rect(Rect2(0.0, 0.0, size.x, size.y), ArtPalette.DOCK_BG, true)
		draw_rect(Rect2(0.0, 0.0, size.x, 3.0), Color("#4C648C"), true)

		_draw_elixir_row(font)
		_draw_next_card(font)
		for i: int in range(mini(4, hand.size())):
			_draw_hand_card(i, hand[i], font)

	func _draw_elixir_row(font: Font) -> void:
		# Elixir drop icon badge at local Rect2(12, 4, 36, 36) -> world (12, 652)
		var drop_c: Vector2 = Vector2(30.0, 22.0)
		var pulse_r: float = 14.5 + elixir_flash * 2.4
		SupercellDraw.draw_elixir_drop(self, drop_c, pulse_r, ArtPalette.ELIXIR_BRIGHT if is_double_elixir else ArtPalette.ELIXIR_MID)
		SupercellDraw.draw_outlined_text(self, font, drop_c + Vector2(0.0, 8.0), str(int(floor(elixir))), 16, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, -1.0, ArtPalette.OUTLINE_INK, 2)

		# 10-segment Elixir bar at local Rect2(52, 10, 326, 24) -> world (52, 658)
		var bar_rect: Rect2 = Rect2(52.0, 10.0, 326.0, 24.0)
		SupercellDraw.draw_rounded_box(self, bar_rect, 8.0, Color("#190E26"), ArtPalette.OUTLINE_INK, 2.5, false)

		var pad: float = 2.5
		var inner_w: float = bar_rect.size.x - pad * 2.0
		var inner_h: float = bar_rect.size.y - pad * 2.0
		var ratio: float = clampf(elixir / GameConfig.MAX_ELIXIR, 0.0, 1.0)
		var fill_w: float = inner_w * ratio

		if fill_w > 2.0:
			var fill_col: Color = ArtPalette.ELIXIR_BRIGHT if is_double_elixir else ArtPalette.ELIXIR_MID
			if elixir_flash > 0.05:
				fill_col = fill_col.lerp(ArtPalette.ELIXIR_SHINE, elixir_flash * 0.45)
			var fill_rect: Rect2 = Rect2(bar_rect.position.x + pad, bar_rect.position.y + pad, fill_w, inner_h)
			SupercellDraw.draw_rounded_box(self, fill_rect, 6.0, fill_col, Color(0, 0, 0, 0), 0.0, true)

		# 10 segment tick lines
		var seg_w: float = inner_w / 10.0
		for seg: int in range(1, 10):
			var sx: float = bar_rect.position.x + pad + float(seg) * seg_w
			draw_line(Vector2(sx, bar_rect.position.y + 2.5), Vector2(sx, bar_rect.end.y - 2.5), Color(0.08, 0.04, 0.14, 0.72), 1.8)

		# Crisp outer border redraw
		var pts: PackedVector2Array = SupercellDraw.build_rounded_rect_points(bar_rect, 8.0, 5)
		if pts.size() >= 3:
			var closed: PackedVector2Array = PackedVector2Array(pts)
			closed.append(pts[0])
			draw_polyline(closed, ArtPalette.GOLD_BRIGHT if is_double_elixir else ArtPalette.OUTLINE_INK, 2.5, true)

		# Pulsing 2X badge during Double Elixir
		if is_double_elixir:
			var p: float = 0.5 + 0.5 * sin(anim_time * 7.5)
			var badge_rect: Rect2 = Rect2(bar_rect.end.x - 42.0, bar_rect.position.y + 2.0, 38.0, 20.0)
			SupercellDraw.draw_rounded_box(self, badge_rect, 6.0, ArtPalette.GOLD_MID.lerp(ArtPalette.GOLD_BRIGHT, p * 0.5), ArtPalette.OUTLINE_INK, 1.8, true)
			SupercellDraw.draw_outlined_text(self, font, Vector2(badge_rect.get_center().x, badge_rect.position.y + 15.0), "2X", 12, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, -1.0, ArtPalette.OUTLINE_INK, 2)

	func _draw_next_card(font: Font) -> void:
		# NEXT label at local y=74 -> world y=722
		SupercellDraw.draw_outlined_text(self, font, Vector2(36.0, 74.0), "NEXT", 10, Color("#BFD2F2"), HORIZONTAL_ALIGNMENT_CENTER, -1.0, ArtPalette.OUTLINE_INK, 2)
		# NEXT card at local Rect2(10, 80, 52, 72) -> world (10, 728)
		var next_rect: Rect2 = Rect2(10.0, 80.0, 52.0, 72.0)
		SupercellDraw.draw_beveled_rect(self, next_rect, 8.0, Color("#24314A"), ArtPalette.OUTLINE_INK, 2.2, 4.0)
		if not next_card.is_empty():
			var art_rect: Rect2 = Rect2(next_rect.position.x + 4.0, next_rect.position.y + 5.0, next_rect.size.x - 8.0, 48.0)
			UnitRenderer.draw_card_portrait(self, next_card, art_rect, true)
			var cfg: Dictionary = GameConfig.get_card(next_card)
			var cost: int = int(cfg.get("cost", 0))
			SupercellDraw.draw_elixir_drop(self, next_rect.position + Vector2(11.0, 11.0), 8.5, ArtPalette.ELIXIR_MID)
			SupercellDraw.draw_outlined_text(self, font, next_rect.position + Vector2(11.0, 16.0), str(cost), 10, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, -1.0, ArtPalette.OUTLINE_INK, 2)
			var short_name: String = String(cfg.get("name", "")).substr(0, 6)
			SupercellDraw.draw_outlined_text(self, font, Vector2(next_rect.get_center().x, next_rect.end.y - 6.0), short_name, 8, Color("#DCE8FF"), HORIZONTAL_ALIGNMENT_CENTER, -1.0, ArtPalette.OUTLINE_INK, 1)

	func _draw_hand_card(slot_idx: int, card_id: String, font: Font) -> void:
		var cfg: Dictionary = GameConfig.get_card(card_id)
		if cfg.is_empty():
			return
		var cost: int = int(cfg.get("cost", 0))
		var affordable: bool = (elixir + 0.0001 >= float(cost))
		var is_sel: bool = (slot_idx == selected_slot)

		var rect: Rect2 = _get_slot_rect(slot_idx)
		rect.position.y -= _card_lifts[slot_idx]

		# Golden outer aura when selected
		if is_sel:
			var pulse: float = 0.5 + 0.5 * sin(anim_time * 8.0)
			var glow_r: Rect2 = rect.grow(3.5)
			SupercellDraw.draw_rounded_box(self, glow_r, 12.0, Color(1.0, 0.85, 0.25, 0.35 + pulse * 0.25), ArtPalette.GOLD_BRIGHT, 2.5, false)

		var frame_bg: Color = Color("#2F4163") if is_sel else (Color("#24314A") if affordable else Color("#18202E"))
		var border_col: Color = ArtPalette.GOLD_BRIGHT if is_sel else (ArtPalette.OUTLINE_INK if affordable else Color("#3A4559"))
		SupercellDraw.draw_beveled_rect(self, rect, 10.0, frame_bg, border_col, 2.6, 5.0)

		# Portrait artwork
		var art_rect: Rect2 = Rect2(rect.position.x + 5.0, rect.position.y + 6.0, rect.size.x - 10.0, 68.0)
		UnitRenderer.draw_card_portrait(self, card_id, art_rect, affordable)

		# Bottom-up purple recharge curtain when unaffordable
		if not affordable and cost > 0:
			var charge_frac: float = clampf(elixir / float(cost), 0.0, 1.0)
			var uncharged_h: float = art_rect.size.y * (1.0 - charge_frac)
			if uncharged_h > 1.5:
				draw_rect(Rect2(art_rect.position.x, art_rect.position.y, art_rect.size.x, uncharged_h), Color(0.08, 0.05, 0.16, 0.44), true)
			var line_y: float = art_rect.position.y + uncharged_h
			draw_line(Vector2(art_rect.position.x + 2.0, line_y), Vector2(art_rect.end.x - 2.0, line_y), ArtPalette.ELIXIR_BRIGHT, 2.0)

		# Card name banner at bottom of card
		var cname: String = String(cfg.get("name", card_id.to_upper()))
		var name_col: Color = ArtPalette.GOLD_SHINE if is_sel else (Color.WHITE if affordable else Color("#95A2B8"))
		SupercellDraw.draw_outlined_text(self, font, Vector2(rect.get_center().x, rect.end.y - 10.0), cname, 10, name_col, HORIZONTAL_ALIGNMENT_CENTER, -1.0, ArtPalette.OUTLINE_INK, 2)

		# Elixir droplet cost badge at top-left corner
		var badge_c: Vector2 = rect.position + Vector2(12.0, 12.0)
		var drop_col: Color = ArtPalette.ELIXIR_MID if affordable else Color("#5A3E6B")
		SupercellDraw.draw_elixir_drop(self, badge_c, 11.0, drop_col)
		var cost_col: Color = Color.WHITE if affordable else Color("#FFB0B0")
		SupercellDraw.draw_outlined_text(self, font, badge_c + Vector2(0.0, 6.0), str(cost), 13, cost_col, HORIZONTAL_ALIGNMENT_CENTER, -1.0, ArtPalette.OUTLINE_INK, 2)


class _TitleEmblemCanvas extends Control:
	var anim_time: float = 0.0

	func _process(delta: float) -> void:
		if visible:
			anim_time += delta
			queue_redraw()

	func _draw() -> void:
		var font: Font = UITheme.get_font()
		var c: Vector2 = Vector2(size.x * 0.5, 86.0)
		var pulse: float = 0.5 + 0.5 * sin(anim_time * 3.0)

		# Radiant golden sunburst behind royal crest
		SupercellDraw.draw_starburst(self, c, 74.0 + pulse * 6.0, 42.0, 12, Color(1.0, 0.88, 0.28, 0.26), anim_time * 0.35)
		SupercellDraw.draw_starburst(self, c, 54.0, 32.0, 8, Color(1.0, 0.96, 0.65, 0.22), -anim_time * 0.5)

		# Crossed royal swords behind shield crest
		SupercellDraw.draw_sword_icon(self, c + Vector2(-36.0, 12.0), 62.0, -0.75)
		SupercellDraw.draw_sword_icon(self, c + Vector2(36.0, 12.0), 62.0, 0.75)

		# Royal Blue & Gold emblem medallion
		SupercellDraw.draw_chunky_circle(self, c, 44.0, ArtPalette.BLUE_PRIMARY, ArtPalette.OUTLINE_INK, 3.5, true)
		SupercellDraw.draw_outlined_circle(self, c, 36.0, ArtPalette.BLUE_DARK, ArtPalette.GOLD_BRIGHT, 2.8)
		SupercellDraw.draw_crown(self, c + Vector2(0.0, -4.0), 50.0, ArtPalette.GOLD_BRIGHT, true)

		# Chunky arcade title banner
		var ribbon: Rect2 = Rect2(14.0, 132.0, size.x - 28.0, 56.0)
		SupercellDraw.draw_beveled_rect(self, ribbon, 14.0, Color("#1F3052"), ArtPalette.GOLD_BRIGHT, 3.2, 6.0)
		SupercellDraw.draw_outlined_text(self, font, Vector2(size.x * 0.5, 160.0), "CROWN LANE", 25, ArtPalette.GOLD_BRIGHT, HORIZONTAL_ALIGNMENT_CENTER, -1.0, ArtPalette.OUTLINE_INK, 3)
		SupercellDraw.draw_outlined_text(self, font, Vector2(size.x * 0.5, 182.0), "CLASH", 19, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, -1.0, ArtPalette.OUTLINE_INK, 3)


class _CrownResultCanvas extends Control:
	var blue_crowns: int = 0
	var red_crowns: int = 0
	var winner_team: int = -1

	func _draw() -> void:
		var font: Font = UITheme.get_font()
		var cx: float = size.x * 0.5

		# 3 big golden player crowns (center crown slightly raised!)
		var crown_positions: Array[Vector2] = [
			Vector2(cx - 64.0, 44.0),
			Vector2(cx, 32.0),
			Vector2(cx + 64.0, 44.0),
		]
		var crown_sizes: Array[float] = [40.0, 50.0, 40.0]
		for i: int in range(3):
			var earned: bool = (i < blue_crowns)
			if earned:
				SupercellDraw.draw_starburst(self, crown_positions[i], crown_sizes[i] * 0.72, crown_sizes[i] * 0.36, 8, Color(1.0, 0.90, 0.32, 0.35), 0.2)
				SupercellDraw.draw_crown(self, crown_positions[i], crown_sizes[i], ArtPalette.GOLD_BRIGHT, true)
			else:
				SupercellDraw.draw_crown(self, crown_positions[i], crown_sizes[i], Color("#323B4D"), true)

		# Blue vs Red Crown score pill
		var score_rect: Rect2 = Rect2(cx - 110.0, 74.0, 220.0, 36.0)
		SupercellDraw.draw_rounded_box(self, score_rect, 10.0, Color("#131B2B"), ArtPalette.PANEL_BORDER, 2.2, false)
		SupercellDraw.draw_outlined_text(self, font, Vector2(cx - 56.0, 99.0), "BLUE %d" % blue_crowns, 15, ArtPalette.BLUE_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, -1.0, ArtPalette.OUTLINE_INK, 2)
		SupercellDraw.draw_outlined_text(self, font, Vector2(cx, 99.0), "-", 16, ArtPalette.GOLD_BRIGHT, HORIZONTAL_ALIGNMENT_CENTER, -1.0, ArtPalette.OUTLINE_INK, 2)
		SupercellDraw.draw_outlined_text(self, font, Vector2(cx + 56.0, 99.0), "%d RED" % red_crowns, 15, ArtPalette.RED_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, -1.0, ArtPalette.OUTLINE_INK, 2)


var _root_full: Control = null
var _ui_frame: Control = null

# Battle HUD
var _battle_layer: Control = null
var _top_bar: Control = null
var _top_scores: _TopScoreCanvas = null
var _timer_panel: PanelContainer = null
var _timer_label: Label = null
var _pause_btn: Button = null
var _mute_btn: Button = null
var _dock: _CardDockCanvas = null

# Event Banner
var _banner_panel: PanelContainer = null
var _banner_label: Label = null
var _banner_timer: float = 0.0
var _banner_duration: float = 1.6

# Title Overlay
var _title_scrim: ColorRect = null
var _title_layer: Control = null
var _title_emblem: _TitleEmblemCanvas = null
var _title_stats_label: Label = null
var _battle_btn: Button = null
var _title_mute_btn: Button = null

# Pause Modal
var _pause_scrim: ColorRect = null
var _pause_modal: PanelContainer = null
var _pause_mute_btn: Button = null

# Game Over Modal
var _gameover_scrim: ColorRect = null
var _gameover_modal: PanelContainer = null
var _gameover_title: Label = null
var _gameover_reason: Label = null
var _gameover_crowns: _CrownResultCanvas = null
var _gameover_streak: Label = null

# Cached StyleBoxes to prevent per-frame allocations
var _sb_timer_normal: StyleBoxFlat = null
var _sb_timer_double: StyleBoxFlat = null
var _sb_timer_overtime: StyleBoxFlat = null
var _timer_mode_cache: String = ""
var _mute_state_cache: int = -1
var _screen_state: String = GameManager.STATE_MENU


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sb_timer_normal = UITheme.make_panel_style(Color("#1A263D"), ArtPalette.GOLD_MID, 12, 2)
	_sb_timer_double = UITheme.make_panel_style(Color("#4E1666"), ArtPalette.ELIXIR_BRIGHT, 12, 3)
	_sb_timer_overtime = UITheme.make_panel_style(Color("#69151B"), ArtPalette.RED_LIGHT, 12, 3)

	_build_ui()
	_update_layout()
	if get_viewport() != null:
		get_viewport().size_changed.connect(_update_layout)
	set_screen_state(GameManager.STATE_MENU)


func _process(delta: float) -> void:
	if _dock != null and _dock.visible:
		_dock.update_visuals(delta)

	if _banner_timer > 0.0 and _banner_panel != null:
		_banner_timer = maxf(0.0, _banner_timer - delta)
		var elapsed: float = _banner_duration - _banner_timer
		var pop: float = minf(1.0, elapsed * 7.0)
		var scale_val: float = lerpf(0.65, 1.0, pop) if elapsed < 0.16 else 1.0
		var fade: float = 1.0 if _banner_timer > 0.30 else clampf(_banner_timer / 0.30, 0.0, 1.0)
		_banner_panel.scale = Vector2(scale_val, scale_val)
		_banner_panel.modulate = Color(1.0, 1.0, 1.0, fade)
		if _banner_timer <= 0.0:
			_banner_panel.visible = false


func _build_ui() -> void:
	_root_full = Control.new()
	_root_full.name = "RootFull"
	_root_full.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_full.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root_full)

	# Full-viewport scrims for modals (no un-dimmed letterbox margins on tall/wide screens)
	_title_scrim = _make_scrim(Color(0.04, 0.08, 0.14, 0.42))
	_pause_scrim = _make_scrim(Color(0.03, 0.05, 0.10, 0.68))
	_gameover_scrim = _make_scrim(Color(0.03, 0.05, 0.10, 0.72))

	# Centered 390x844 logical frame aligned pixel-for-pixel with WorldRoot
	_ui_frame = Control.new()
	_ui_frame.name = "UIFrame"
	_ui_frame.size = Vector2(GameConfig.VIEWPORT_WIDTH, GameConfig.VIEWPORT_HEIGHT)
	_ui_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_full.add_child(_ui_frame)

	_build_battle_hud()
	_build_banner()
	_build_title_overlay()
	_build_pause_modal()
	_build_gameover_modal()


func _make_scrim(col: Color) -> ColorRect:
	var cr: ColorRect = ColorRect.new()
	cr.set_anchors_preset(Control.PRESET_FULL_RECT)
	cr.color = col
	cr.mouse_filter = Control.MOUSE_FILTER_STOP
	cr.visible = false
	_root_full.add_child(cr)
	return cr


func _build_battle_hud() -> void:
	_battle_layer = Control.new()
	_battle_layer.name = "BattleHUD"
	_battle_layer.size = Vector2(GameConfig.VIEWPORT_WIDTH, GameConfig.VIEWPORT_HEIGHT)
	_battle_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_frame.add_child(_battle_layer)

	# Top bar (positioned dynamically inside safe area y=0..92)
	_top_bar = Control.new()
	_top_bar.name = "TopBar"
	_top_bar.position = Vector2(0.0, 36.0)
	_top_bar.size = Vector2(GameConfig.VIEWPORT_WIDTH, 46.0)
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_battle_layer.add_child(_top_bar)

	_top_scores = _TopScoreCanvas.new()
	_top_scores.name = "CrownScores"
	_top_scores.position = Vector2(4.0, 0.0)
	_top_scores.size = Vector2(284.0, 44.0)
	_top_scores.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(_top_scores)

	# Match Timer Pill centered between Blue and Red crowns
	_timer_panel = PanelContainer.new()
	_timer_panel.name = "TimerPanel"
	_timer_panel.position = Vector2(86.0, 2.0)
	_timer_panel.size = Vector2(118.0, 40.0)
	_timer_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_timer_panel.add_theme_stylebox_override("panel", _sb_timer_normal)
	_top_bar.add_child(_timer_panel)

	_timer_label = Label.new()
	_timer_label.text = "2:00"
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UITheme.style_label(_timer_label, 17, Color.WHITE, 4)
	_timer_panel.add_child(_timer_label)

	# Compact Mute & Pause buttons (44x44 touch targets)
	_mute_btn = Button.new()
	_mute_btn.name = "MuteBtn"
	_mute_btn.text = "SFX"
	_mute_btn.position = Vector2(292.0, 0.0)
	_mute_btn.size = Vector2(44.0, 44.0)
	UITheme.style_button(_mute_btn, ArtPalette.BLUE_PRIMARY, 11)
	_mute_btn.pressed.connect(func() -> void: mute_pressed.emit())
	_top_bar.add_child(_mute_btn)

	_pause_btn = Button.new()
	_pause_btn.name = "PauseBtn"
	_pause_btn.text = "||"
	_pause_btn.position = Vector2(340.0, 0.0)
	_pause_btn.size = Vector2(44.0, 44.0)
	UITheme.style_button(_pause_btn, ArtPalette.GOLD_MID, 14)
	_pause_btn.pressed.connect(func() -> void: pause_pressed.emit())
	_top_bar.add_child(_pause_btn)

	# Bottom Elixir & 4-Card Hand Dock (y = 648..844)
	_dock = _CardDockCanvas.new()
	_dock.name = "CardDock"
	_dock.position = GameConfig.DOCK_RECT.position
	_dock.size = GameConfig.DOCK_RECT.size
	_dock.slot_tapped.connect(func(idx: int) -> void: card_slot_selected.emit(idx))
	_dock.slot_drag_changed.connect(func(idx: int, pos: Vector2, act: bool) -> void: card_drag_updated.emit(idx, pos, act))
	_dock.slot_drag_dropped.connect(func(idx: int, pos: Vector2) -> void: card_drag_released.emit(idx, pos))
	_battle_layer.add_child(_dock)


func _build_banner() -> void:
	_banner_panel = PanelContainer.new()
	_banner_panel.name = "EventBanner"
	_banner_panel.position = Vector2(35.0, 324.0)
	_banner_panel.size = Vector2(320.0, 58.0)
	_banner_panel.pivot_offset = Vector2(160.0, 29.0)
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_panel.visible = false
	_banner_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#2B1740"), ArtPalette.GOLD_BRIGHT, 16, 3))
	_ui_frame.add_child(_banner_panel)

	_banner_label = Label.new()
	_banner_label.text = "2X ELIXIR!"
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UITheme.style_label(_banner_label, 24, ArtPalette.GOLD_BRIGHT, 5)
	_banner_panel.add_child(_banner_label)


func _build_title_overlay() -> void:
	_title_layer = Control.new()
	_title_layer.name = "TitleOverlay"
	_title_layer.size = Vector2(GameConfig.VIEWPORT_WIDTH, GameConfig.VIEWPORT_HEIGHT)
	_title_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_frame.add_child(_title_layer)

	_title_emblem = _TitleEmblemCanvas.new()
	_title_emblem.name = "TitleEmblem"
	_title_emblem.position = Vector2(20.0, 128.0)
	_title_emblem.size = Vector2(350.0, 200.0)
	_title_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_layer.add_child(_title_emblem)

	# Career Stats & Streak Trophy Pill
	var stats_panel: PanelContainer = PanelContainer.new()
	stats_panel.position = Vector2(40.0, 356.0)
	stats_panel.size = Vector2(310.0, 62.0)
	stats_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color(0.10, 0.14, 0.24, 0.92), ArtPalette.GOLD_MID, 14, 3))
	_title_layer.add_child(stats_panel)

	_title_stats_label = Label.new()
	_title_stats_label.text = "WINS: 0   STREAK: 0   BEST: 0 CROWNS"
	_title_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_stats_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UITheme.style_label(_title_stats_label, 12, ArtPalette.GOLD_SHINE, 3)
	stats_panel.add_child(_title_stats_label)

	# Subtitle tagline
	var hint_lbl: Label = Label.new()
	hint_lbl.text = "TAP OR DRAG CARDS  |  DESTROY TOWERS!"
	hint_lbl.position = Vector2(20.0, 434.0)
	hint_lbl.size = Vector2(350.0, 28.0)
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(hint_lbl, 11, Color("#E3EEFF"), 3)
	_title_layer.add_child(hint_lbl)

	# Huge Glossy Green BATTLE! Button with diagonal sheen shader
	_battle_btn = Button.new()
	_battle_btn.name = "BattleBtn"
	_battle_btn.text = "BATTLE!"
	_battle_btn.position = Vector2(75.0, 492.0)
	_battle_btn.size = Vector2(240.0, 68.0)
	UITheme.style_button(_battle_btn, ArtPalette.GREEN_PLAY, 26)
	_battle_btn.material = UITheme.create_gloss_material()
	_battle_btn.pressed.connect(func() -> void: battle_pressed.emit())
	_title_layer.add_child(_battle_btn)

	# Sound toggle pill
	_title_mute_btn = Button.new()
	_title_mute_btn.name = "TitleMuteBtn"
	_title_mute_btn.text = "SOUND: ON"
	_title_mute_btn.position = Vector2(120.0, 580.0)
	_title_mute_btn.size = Vector2(150.0, 46.0)
	UITheme.style_button(_title_mute_btn, ArtPalette.BLUE_PRIMARY, 14)
	_title_mute_btn.pressed.connect(func() -> void: mute_pressed.emit())
	_title_layer.add_child(_title_mute_btn)


func _build_pause_modal() -> void:
	_pause_modal = PanelContainer.new()
	_pause_modal.name = "PauseModal"
	_pause_modal.position = Vector2(45.0, 236.0)
	_pause_modal.size = Vector2(300.0, 326.0)
	_pause_modal.add_theme_stylebox_override("panel", UITheme.make_modal_style())
	_pause_modal.visible = false
	_ui_frame.add_child(_pause_modal)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	_pause_modal.add_child(vbox)

	var title: Label = Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(title, 26, ArtPalette.GOLD_BRIGHT, 5)
	vbox.add_child(title)

	var resume_btn: Button = Button.new()
	resume_btn.text = "RESUME"
	resume_btn.custom_minimum_size = Vector2(0.0, 50.0)
	UITheme.style_button(resume_btn, ArtPalette.GREEN_PLAY, 18)
	resume_btn.pressed.connect(func() -> void: resume_pressed.emit())
	vbox.add_child(resume_btn)

	var restart_btn: Button = Button.new()
	restart_btn.text = "RESTART"
	restart_btn.custom_minimum_size = Vector2(0.0, 48.0)
	UITheme.style_button(restart_btn, ArtPalette.GOLD_MID, 17)
	restart_btn.pressed.connect(func() -> void: restart_pressed.emit())
	vbox.add_child(restart_btn)

	_pause_mute_btn = Button.new()
	_pause_mute_btn.text = "SOUND: ON"
	_pause_mute_btn.custom_minimum_size = Vector2(0.0, 46.0)
	UITheme.style_button(_pause_mute_btn, ArtPalette.BLUE_PRIMARY, 16)
	_pause_mute_btn.pressed.connect(func() -> void: mute_pressed.emit())
	vbox.add_child(_pause_mute_btn)

	var title_btn: Button = Button.new()
	title_btn.text = "TITLE"
	title_btn.custom_minimum_size = Vector2(0.0, 46.0)
	UITheme.style_button(title_btn, ArtPalette.RED_PRIMARY, 16)
	title_btn.pressed.connect(func() -> void: menu_pressed.emit())
	vbox.add_child(title_btn)


func _build_gameover_modal() -> void:
	_gameover_modal = PanelContainer.new()
	_gameover_modal.name = "GameOverModal"
	_gameover_modal.position = Vector2(35.0, 198.0)
	_gameover_modal.size = Vector2(320.0, 412.0)
	_gameover_modal.add_theme_stylebox_override("panel", UITheme.make_modal_style())
	_gameover_modal.visible = false
	_ui_frame.add_child(_gameover_modal)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_gameover_modal.add_child(vbox)

	_gameover_title = Label.new()
	_gameover_title.text = "VICTORY!"
	_gameover_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_gameover_title, 30, ArtPalette.GOLD_BRIGHT, 5)
	vbox.add_child(_gameover_title)

	_gameover_reason = Label.new()
	_gameover_reason.text = "3-CROWN KO!"
	_gameover_reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_gameover_reason, 14, Color("#D8E7FF"), 3)
	vbox.add_child(_gameover_reason)

	_gameover_crowns = _CrownResultCanvas.new()
	_gameover_crowns.custom_minimum_size = Vector2(280.0, 120.0)
	vbox.add_child(_gameover_crowns)

	_gameover_streak = Label.new()
	_gameover_streak.text = "WIN STREAK: 1  |  BEST: 1"
	_gameover_streak.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.style_label(_gameover_streak, 13, ArtPalette.GOLD_SHINE, 3)
	vbox.add_child(_gameover_streak)

	var play_again_btn: Button = Button.new()
	play_again_btn.text = "PLAY AGAIN"
	play_again_btn.custom_minimum_size = Vector2(0.0, 56.0)
	UITheme.style_button(play_again_btn, ArtPalette.GREEN_PLAY, 20)
	play_again_btn.material = UITheme.create_gloss_material()
	play_again_btn.pressed.connect(func() -> void: restart_pressed.emit())
	vbox.add_child(play_again_btn)

	var menu_btn: Button = Button.new()
	menu_btn.text = "TITLE"
	menu_btn.custom_minimum_size = Vector2(0.0, 46.0)
	UITheme.style_button(menu_btn, ArtPalette.BLUE_PRIMARY, 16)
	menu_btn.pressed.connect(func() -> void: menu_pressed.emit())
	vbox.add_child(menu_btn)


func _update_layout() -> void:
	if _ui_frame == null or get_viewport() == null:
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var frame_offset: Vector2 = Vector2((vp.x - GameConfig.VIEWPORT_WIDTH) * 0.5, (vp.y - GameConfig.VIEWPORT_HEIGHT) * 0.5)
	_ui_frame.position = frame_offset

	# Dynamic Island / notch top safe-area adaptation strictly inside y=0..92.
	var safe_top_vp: float = 0.0
	var win_sz: Vector2i = DisplayServer.window_get_size()
	var safe_rect: Rect2i = DisplayServer.get_display_safe_area()
	if win_sz.y > 0 and safe_rect.size.y > 0:
		safe_top_vp = float(safe_rect.position.y) * (vp.y / float(win_sz.y))
	var local_safe_top: float = maxf(0.0, safe_top_vp - frame_offset.y)
	var top_bar_y: float = clampf(local_safe_top + 4.0, 26.0, 44.0)
	if _top_bar != null:
		_top_bar.position.y = top_bar_y


func set_screen_state(state: String) -> void:
	_screen_state = state
	var is_menu: bool = (state == GameManager.STATE_MENU)
	var is_paused: bool = (state == GameManager.STATE_PAUSED)
	var is_over: bool = (state == GameManager.STATE_GAME_OVER)
	var in_match: bool = not is_menu

	if _battle_layer != null:
		_battle_layer.visible = in_match
	if _title_scrim != null:
		_title_scrim.visible = is_menu
	if _title_layer != null:
		_title_layer.visible = is_menu
	if _pause_scrim != null:
		_pause_scrim.visible = is_paused
	if _pause_modal != null:
		_pause_modal.visible = is_paused
	if _gameover_scrim != null:
		_gameover_scrim.visible = is_over
	if _gameover_modal != null:
		_gameover_modal.visible = is_over


func show_banner(text: String, accent_color: Color, duration: float = 1.6) -> void:
	if _banner_panel == null or _banner_label == null:
		return
	_banner_label.text = text
	_banner_label.add_theme_color_override("font_color", accent_color)
	_banner_panel.add_theme_stylebox_override("panel", UITheme.make_panel_style(Color("#1A1328"), accent_color, 16, 3))
	_banner_duration = maxf(0.4, duration)
	_banner_timer = _banner_duration
	_banner_panel.visible = true
	_banner_panel.modulate = Color.WHITE


func sync_from_snapshot(
	snapshot: Dictionary,
	save_stats: Dictionary,
	selected_slot: int,
	is_muted: bool
) -> void:
	# Update mute labels only when mute state changes (zero per-frame style churn).
	var mute_int: int = 1 if is_muted else 0
	if mute_int != _mute_state_cache:
		_mute_state_cache = mute_int
		if _mute_btn != null:
			_mute_btn.text = "OFF" if is_muted else "SFX"
		if _title_mute_btn != null:
			_title_mute_btn.text = "SOUND: OFF" if is_muted else "SOUND: ON"
		if _pause_mute_btn != null:
			_pause_mute_btn.text = "SOUND: OFF" if is_muted else "SOUND: ON"

	# Update Title career stats
	if _title_stats_label != null:
		var wins: int = int(save_stats.get("wins", 0))
		var streak: int = int(save_stats.get("win_streak", 0))
		var best_crowns: int = int(save_stats.get("best_crowns", 0))
		_title_stats_label.text = "WINS: %d  |  STREAK: %d  |  BEST: %d" % [wins, streak, best_crowns]

	# Update Crown scoreboard
	var b_crowns: int = int(snapshot.get("blue_crowns", 0))
	var r_crowns: int = int(snapshot.get("red_crowns", 0))
	if _top_scores != null:
		if _top_scores.blue_crowns != b_crowns or _top_scores.red_crowns != r_crowns:
			_top_scores.blue_crowns = b_crowns
			_top_scores.red_crowns = r_crowns
			_top_scores.queue_redraw()

	# Update Match Timer text & cached state style
	var t_rem: float = maxf(0.0, float(snapshot.get("time_remaining", 120.0)))
	var total_sec: int = int(ceil(t_rem))
	var mins: int = total_sec / 60
	var secs: int = total_sec % 60
	var is_ot: bool = bool(snapshot.get("is_overtime", false))
	var is_2x: bool = bool(snapshot.get("is_double_elixir", false))

	if _timer_label != null:
		if is_ot:
			_timer_label.text = "OT %d:%02d" % [mins, secs]
		elif is_2x:
			_timer_label.text = "2X %d:%02d" % [mins, secs]
		else:
			_timer_label.text = "%d:%02d" % [mins, secs]

	var mode_key: String = "overtime" if is_ot else ("double" if is_2x else "normal")
	if mode_key != _timer_mode_cache and _timer_panel != null and _timer_label != null:
		_timer_mode_cache = mode_key
		match mode_key:
			"overtime":
				_timer_panel.add_theme_stylebox_override("panel", _sb_timer_overtime)
				_timer_label.add_theme_color_override("font_color", Color("#FF9A94"))
			"double":
				_timer_panel.add_theme_stylebox_override("panel", _sb_timer_double)
				_timer_label.add_theme_color_override("font_color", ArtPalette.GOLD_BRIGHT)
			_:
				_timer_panel.add_theme_stylebox_override("panel", _sb_timer_normal)
				_timer_label.add_theme_color_override("font_color", Color.WHITE)

	# Update Dock hand & Elixir state
	if _dock != null:
		_dock.elixir = float(snapshot.get("blue_elixir", GameConfig.START_ELIXIR))
		_dock.is_double_elixir = is_2x
		var hand_raw: Array = snapshot.get("blue_hand", [])
		_dock.hand.clear()
		for cid in hand_raw:
			_dock.hand.append(String(cid))
		_dock.next_card = String(snapshot.get("blue_next_card", ""))
		_dock.selected_slot = selected_slot

	# Update Game Over modal contents when in GAME_OVER
	if _screen_state == GameManager.STATE_GAME_OVER:
		var winner: int = int(snapshot.get("winner", -1))
		var is_draw: bool = bool(snapshot.get("is_draw", false))
		var reason: String = String(snapshot.get("win_reason", "TIME UP"))
		if _gameover_title != null:
			if is_draw:
				_gameover_title.text = "DRAW!"
				_gameover_title.add_theme_color_override("font_color", ArtPalette.BLUE_LIGHT)
			elif winner == GameConfig.TEAM_BLUE:
				_gameover_title.text = "VICTORY!"
				_gameover_title.add_theme_color_override("font_color", ArtPalette.GOLD_BRIGHT)
			else:
				_gameover_title.text = "DEFEAT"
				_gameover_title.add_theme_color_override("font_color", ArtPalette.RED_LIGHT)
		if _gameover_reason != null:
			_gameover_reason.text = reason
		if _gameover_crowns != null:
			_gameover_crowns.blue_crowns = b_crowns
			_gameover_crowns.red_crowns = r_crowns
			_gameover_crowns.winner_team = winner
			_gameover_crowns.queue_redraw()
		if _gameover_streak != null:
			var cur_streak: int = int(save_stats.get("win_streak", 0))
			var best_streak: int = int(save_stats.get("best_streak", 0))
			_gameover_streak.text = "STREAK: %d  |  BEST STREAK: %d" % [cur_streak, best_streak]
