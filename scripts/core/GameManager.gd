class_name GameManager
extends Node2D

## Main match controller for Crown Lane Clash.
## Orchestrates the state machine, deterministic combat simulation, 2X Elixir,
## Sudden Death Overtime, Tiebreaker, card deployment, AI opponent, VFX, SFX, and HUD.

const STATE_MENU: String = "MENU"
const STATE_PLAYING: String = "PLAYING"
const STATE_PAUSED: String = "PAUSED"
const STATE_GAME_OVER: String = "GAME_OVER"

var state: String = STATE_MENU
var time_remaining: float = GameConfig.MATCH_DURATION
var is_double_elixir: bool = false
var is_overtime: bool = false
var blue_crowns: int = 0
var red_crowns: int = 0
var winner_team: int = -1
var is_draw: bool = false
var win_reason: String = ""

var blue_deck: DeckManager = DeckManager.new()
var red_deck: DeckManager = DeckManager.new()
var ai_opponent: AIOpponent = AIOpponent.new()

var blue_towers: Dictionary = {}
var red_towers: Dictionary = {}
var units: Array[Unit] = []
var projectiles: Array[Projectile] = []
var save_stats: Dictionary = {}

var world_root: Node2D = null
var arena_renderer: ArenaRenderer = null
var towers_layer: Node2D = null
var units_layer: Node2D = null
var projectiles_layer: Node2D = null
var vfx_manager: VFXManager = null
var sound_synth: SoundSynth = null
var hud: HUDController = null

var _selected_slot: int = -1
var _is_dragging_card: bool = false
var _last_preview_world_pos: Vector2 = Vector2(GameConfig.CENTER_X, 490.0)
var _base_world_offset: Vector2 = Vector2.ZERO
var _hitstop_timer: float = 0.0
var _hud_wired: bool = false
var _initialized: bool = false


func _ready() -> void:
	_ensure_initialized()
	if get_tree() != null:
		get_tree().set_quit_on_go_back(false)
	if get_viewport() != null and not get_viewport().size_changed.is_connected(_update_world_layout):
		get_viewport().size_changed.connect(_update_world_layout)
	_update_world_layout()
	return_to_menu()


func _ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true
	_ensure_scene_tree()
	save_stats = SaveManager.load_data()
	if sound_synth != null:
		sound_synth.set_muted(bool(save_stats.get("muted", false)))
	_wire_hud_signals()


func _ensure_scene_tree() -> void:
	world_root = get_node_or_null("WorldRoot") as Node2D
	if world_root == null:
		world_root = Node2D.new()
		world_root.name = "WorldRoot"
		add_child(world_root)

	arena_renderer = world_root.get_node_or_null("ArenaRenderer") as ArenaRenderer
	if arena_renderer == null:
		arena_renderer = ArenaRenderer.new()
		arena_renderer.name = "ArenaRenderer"
		world_root.add_child(arena_renderer)

	towers_layer = world_root.get_node_or_null("TowersLayer") as Node2D
	if towers_layer == null:
		towers_layer = Node2D.new()
		towers_layer.name = "TowersLayer"
		world_root.add_child(towers_layer)

	units_layer = world_root.get_node_or_null("UnitsLayer") as Node2D
	if units_layer == null:
		units_layer = Node2D.new()
		units_layer.name = "UnitsLayer"
		units_layer.y_sort_enabled = true
		world_root.add_child(units_layer)

	projectiles_layer = world_root.get_node_or_null("ProjectilesLayer") as Node2D
	if projectiles_layer == null:
		projectiles_layer = Node2D.new()
		projectiles_layer.name = "ProjectilesLayer"
		world_root.add_child(projectiles_layer)

	vfx_manager = world_root.get_node_or_null("VFXManager") as VFXManager
	if vfx_manager == null:
		vfx_manager = VFXManager.new()
		vfx_manager.name = "VFXManager"
		world_root.add_child(vfx_manager)

	sound_synth = get_node_or_null("SoundSynth") as SoundSynth
	if sound_synth == null:
		sound_synth = SoundSynth.new()
		sound_synth.name = "SoundSynth"
		add_child(sound_synth)

	hud = get_node_or_null("HUDController") as HUDController
	if hud == null:
		hud = HUDController.new()
		hud.name = "HUDController"
		add_child(hud)


func _wire_hud_signals() -> void:
	if hud == null or _hud_wired:
		return
	_hud_wired = true
	hud.battle_pressed.connect(_on_hud_battle_pressed)
	hud.pause_pressed.connect(_on_hud_pause_pressed)
	hud.resume_pressed.connect(_on_hud_resume_pressed)
	hud.restart_pressed.connect(_on_hud_restart_pressed)
	hud.menu_pressed.connect(_on_hud_menu_pressed)
	hud.mute_pressed.connect(_on_hud_mute_pressed)
	hud.card_slot_selected.connect(select_card_slot)
	hud.card_drag_updated.connect(_on_hud_card_drag_updated)
	hud.card_drag_released.connect(_on_hud_card_drag_released)


func _update_world_layout() -> void:
	if world_root == null or get_viewport() == null:
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	_base_world_offset = Vector2(
		(vp.x - GameConfig.VIEWPORT_WIDTH) * 0.5,
		(vp.y - GameConfig.VIEWPORT_HEIGHT) * 0.5
	)
	world_root.position = _base_world_offset


func screen_to_world(screen_pos: Vector2) -> Vector2:
	if world_root != null and is_inside_tree():
		return world_root.get_global_transform_with_canvas().affine_inverse() * screen_pos
	return screen_pos - _base_world_offset


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)

	if world_root != null:
		var shake: Vector2 = vfx_manager.get_shake_offset() if vfx_manager != null else Vector2.ZERO
		world_root.position = _base_world_offset + shake

	if state == STATE_PLAYING:
		if _hitstop_timer > 0.0:
			_hitstop_timer = maxf(0.0, _hitstop_timer - dt)
		else:
			step_simulation(dt)
	elif state == STATE_MENU:
		# Keep towers gently animated on the live title arena backdrop.
		for t: CrownTower in _get_all_towers():
			t.anim_time += dt
			t.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if state != STATE_PLAYING:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var world_pos: Vector2 = screen_to_world(mb.position)
			if world_pos.y < GameConfig.DOCK_RECT.position.y:
				handle_arena_tap(world_pos)
	elif event is InputEventMouseMotion:
		if _selected_slot >= 0 and not _is_dragging_card:
			var mm: InputEventMouseMotion = event as InputEventMouseMotion
			var world_pos: Vector2 = screen_to_world(mm.position)
			if world_pos.y < GameConfig.DOCK_RECT.position.y:
				update_deploy_preview(world_pos)


func start_match(rng_seed: int = -1) -> void:
	_ensure_initialized()
	_clear_entities()

	state = STATE_PLAYING
	time_remaining = GameConfig.MATCH_DURATION
	is_double_elixir = false
	is_overtime = false
	blue_crowns = 0
	red_crowns = 0
	winner_team = -1
	is_draw = false
	win_reason = ""
	_selected_slot = -1
	_is_dragging_card = false
	_hitstop_timer = 0.0

	var ai_seed: int = (rng_seed + 1337) if rng_seed >= 0 else -1
	blue_deck.init_deck(GameConfig.TEAM_BLUE, rng_seed)
	red_deck.init_deck(GameConfig.TEAM_RED, ai_seed)
	ai_opponent.reset(ai_seed)

	if arena_renderer != null:
		arena_renderer.reset_visuals()
	if vfx_manager != null:
		vfx_manager.clear_all()

	_spawn_all_towers()

	if hud != null:
		hud.set_screen_state(STATE_PLAYING)
		hud.show_banner("BATTLE!", ArtPalette.GOLD_BRIGHT, 1.1)
	_sync_hud()


func start_new_match(rng_seed: int = -1) -> void:
	start_match(rng_seed)


func restart_match() -> void:
	start_match(-1)


func return_to_menu() -> void:
	_ensure_initialized()
	_clear_entities()
	state = STATE_MENU
	_selected_slot = -1
	_is_dragging_card = false
	_hitstop_timer = 0.0
	if arena_renderer != null:
		arena_renderer.reset_visuals()
	if vfx_manager != null:
		vfx_manager.clear_all()
	_spawn_all_towers()
	save_stats = SaveManager.load_data()
	if hud != null:
		hud.set_screen_state(STATE_MENU)
	_sync_hud()


func return_to_title() -> void:
	return_to_menu()


func set_paused(paused: bool) -> void:
	if paused and state == STATE_PLAYING:
		state = STATE_PAUSED
		_clear_deploy_preview()
		if hud != null:
			hud.set_screen_state(STATE_PAUSED)
		_sync_hud()
	elif not paused and state == STATE_PAUSED:
		state = STATE_PLAYING
		if hud != null:
			hud.set_screen_state(STATE_PLAYING)
		_sync_hud()


func toggle_pause() -> void:
	if state == STATE_PLAYING:
		set_paused(true)
	elif state == STATE_PAUSED:
		set_paused(false)


func handle_android_back() -> String:
	match state:
		STATE_PLAYING:
			set_paused(true)
			if sound_synth != null:
				sound_synth.play_ui_click()
			return "paused"
		STATE_PAUSED:
			set_paused(false)
			if sound_synth != null:
				sound_synth.play_ui_click()
			return "resumed"
		STATE_GAME_OVER:
			if sound_synth != null:
				sound_synth.play_ui_click()
			return_to_title()
			return "returned_title"
		STATE_MENU:
			if DisplayServer.get_name() != "headless" and get_tree() != null:
				get_tree().quit()
			return "quit_requested"
		_:
			return ""


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			handle_android_back()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if state == STATE_PLAYING:
				set_paused(true)


func toggle_mute() -> void:
	_ensure_initialized()
	var next_muted: bool = not sound_synth.is_muted()
	sound_synth.set_muted(next_muted)
	SaveManager.set_muted(next_muted)
	save_stats["muted"] = next_muted
	if not next_muted:
		sound_synth.play_ui_click()
	_sync_hud()


func select_card_slot(slot_idx: int) -> void:
	if state != STATE_PLAYING:
		return
	if slot_idx < 0 or slot_idx >= blue_deck.hand.size():
		_selected_slot = -1
		_clear_deploy_preview()
		_sync_hud()
		return

	if _selected_slot == slot_idx:
		_selected_slot = -1
		_clear_deploy_preview()
		sound_synth.play_ui_click()
		_sync_hud()
		return

	_selected_slot = slot_idx
	sound_synth.play_card_select()
	update_deploy_preview(_last_preview_world_pos)
	_sync_hud()


func update_deploy_preview(world_pos: Vector2) -> void:
	_last_preview_world_pos = world_pos
	if arena_renderer == null or _selected_slot < 0 or _selected_slot >= blue_deck.hand.size():
		_clear_deploy_preview()
		return

	var card_id: String = blue_deck.hand[_selected_slot]
	var red_left_down: bool = _is_tower_down(red_towers, GameConfig.TOWER_PRINCESS_LEFT)
	var red_right_down: bool = _is_tower_down(red_towers, GameConfig.TOWER_PRINCESS_RIGHT)
	var rects: Array[Rect2] = GameConfig.get_valid_deploy_rects(GameConfig.TEAM_BLUE, card_id, red_left_down, red_right_down)
	var valid: bool = GameConfig.is_valid_deploy_pos(GameConfig.TEAM_BLUE, card_id, world_pos, red_left_down, red_right_down)
	arena_renderer.set_deploy_preview(true, card_id, rects, world_pos, valid)


func _clear_deploy_preview() -> void:
	if arena_renderer != null:
		var empty_rects: Array[Rect2] = []
		arena_renderer.set_deploy_preview(false, "", empty_rects, Vector2.ZERO, false)


func handle_arena_tap(world_pos: Vector2) -> void:
	if state != STATE_PLAYING or _selected_slot < 0:
		return
	var ok: bool = try_deploy_card(GameConfig.TEAM_BLUE, _selected_slot, world_pos)
	if not ok:
		update_deploy_preview(world_pos)


func try_deploy_card(team: int, slot_idx: int, world_pos: Vector2) -> bool:
	if state != STATE_PLAYING:
		return false

	var deck: DeckManager = blue_deck if team == GameConfig.TEAM_BLUE else red_deck
	if slot_idx < 0 or slot_idx >= deck.hand.size():
		return false

	var card_id: String = deck.hand[slot_idx]
	var enemy_towers: Dictionary = red_towers if team == GameConfig.TEAM_BLUE else blue_towers
	var enemy_left_down: bool = _is_tower_down(enemy_towers, GameConfig.TOWER_PRINCESS_LEFT)
	var enemy_right_down: bool = _is_tower_down(enemy_towers, GameConfig.TOWER_PRINCESS_RIGHT)

	if not deck.can_play_slot(slot_idx):
		if team == GameConfig.TEAM_BLUE:
			sound_synth.play_invalid()
			if vfx_manager != null:
				vfx_manager.spawn_floating_text(world_pos, "LOW ELIXIR!", ArtPalette.ELIXIR_BRIGHT, 13)
		return false

	if not GameConfig.is_valid_deploy_pos(team, card_id, world_pos, enemy_left_down, enemy_right_down):
		if team == GameConfig.TEAM_BLUE:
			sound_synth.play_invalid()
			sound_synth.haptic_light()
			if vfx_manager != null:
				vfx_manager.spawn_floating_text(world_pos, "INVALID!", ArtPalette.RED_LIGHT, 13)
		return false

	var played: String = deck.play_slot(slot_idx)
	if played.is_empty():
		return false

	var card: Dictionary = GameConfig.get_card(played)
	if String(card.get("type", "troop")) == "spell":
		_launch_spell(played, team, world_pos, card)
	else:
		_spawn_troop_card(played, team, world_pos, card)

	if team == GameConfig.TEAM_BLUE:
		_selected_slot = -1
		_is_dragging_card = false
		_clear_deploy_preview()
	_sync_hud()
	return true


func _launch_spell(card_id: String, team: int, target_pos: Vector2, card: Dictionary) -> void:
	var start_pos: Vector2 = GameConfig.get_tower_pos(team, GameConfig.TOWER_KING) + Vector2(0.0, -16.0)
	var proj: Projectile = Projectile.new()
	proj.setup_spell(
		card_id,
		team,
		start_pos,
		target_pos,
		float(card.get("damage", 220.0)),
		float(card.get("tower_damage", 90.0)),
		float(card.get("splash_radius", 66.0)),
		float(card.get("knockback", 32.0)),
		float(card.get("flight_time", 0.45))
	)
	projectiles_layer.add_child(proj)
	projectiles.append(proj)
	sound_synth.play_fireball_launch()
	if team == GameConfig.TEAM_BLUE:
		sound_synth.haptic_light()


func _spawn_troop_card(card_id: String, team: int, deploy_pos: Vector2, card: Dictionary) -> void:
	var offsets: Array = card.get("spawn_offsets", [Vector2.ZERO])
	var u_radius: float = float(card.get("radius", 12.0))
	var all_towers: Array = _get_all_towers()

	for raw_off in offsets:
		var off: Vector2 = Vector2(raw_off)
		var pos: Vector2 = deploy_pos + off
		pos = _push_out_of_towers(pos, u_radius, team, all_towers)
		pos.x = clampf(pos.x, GameConfig.ARENA_RECT.position.x + u_radius + 2.0, GameConfig.ARENA_RECT.end.x - u_radius - 2.0)
		pos.y = clampf(pos.y, GameConfig.ARENA_RECT.position.y + u_radius + 2.0, GameConfig.ARENA_RECT.end.y - u_radius - 2.0)
		if GameConfig.is_in_river(pos) or (pos.y >= GameConfig.BRIDGE_TOP_Y and pos.y <= GameConfig.BRIDGE_BOTTOM_Y):
			pos.y = (GameConfig.BLUE_DEPLOY_Y_MIN + 2.0) if deploy_pos.y >= GameConfig.RIVER_CENTER_Y else (GameConfig.RED_DEPLOY_Y_MAX - 2.0)

		var u: Unit = Unit.new()
		u.setup(card_id, team, pos)
		u.died.connect(_on_unit_died)
		units_layer.add_child(u)
		units.append(u)

	if vfx_manager != null:
		vfx_manager.spawn_deploy_ring(deploy_pos, team, maxf(24.0, u_radius * 2.0))
	sound_synth.play_card_deploy(card_id)
	if team == GameConfig.TEAM_BLUE:
		sound_synth.haptic_light()


func _push_out_of_towers(pos: Vector2, u_radius: float, team: int, all_towers: Array) -> Vector2:
	var p: Vector2 = pos
	for item in all_towers:
		var t: CrownTower = item as CrownTower
		if t == null or not is_instance_valid(t) or t.is_destroyed:
			continue
		var min_d: float = t.radius + u_radius + 4.0
		var diff: Vector2 = p - t.position
		var d_sq: float = diff.length_squared()
		if d_sq < min_d * min_d:
			var dir: Vector2 = (diff / sqrt(d_sq)) if d_sq > 0.001 else (Vector2.UP if team == GameConfig.TEAM_BLUE else Vector2.DOWN)
			p = t.position + dir * min_d
	return p


func step_simulation(sim_dt: float) -> void:
	if state != STATE_PLAYING or sim_dt <= 0.0:
		return

	# 1. Match Clock, 2X Elixir trigger, Overtime & Tiebreaker
	time_remaining = maxf(0.0, time_remaining - sim_dt)
	if not is_overtime and not is_double_elixir and time_remaining <= GameConfig.DOUBLE_ELIXIR_REMAINING:
		is_double_elixir = true
		if arena_renderer != null:
			arena_renderer.set_double_elixir_mode(true)
		sound_synth.play_double_elixir()
		if hud != null:
			hud.show_banner("2X ELIXIR!", ArtPalette.ELIXIR_BRIGHT, 1.8)

	if time_remaining <= 0.0:
		_handle_clock_expired()
		if state != STATE_PLAYING:
			_sync_hud()
			return

	# 2. Fair Elixir regeneration for both Blue and Red
	var blue_gained_int: bool = blue_deck.tick_elixir(sim_dt, is_double_elixir)
	red_deck.tick_elixir(sim_dt, is_double_elixir)
	if blue_gained_int and _selected_slot >= 0 and blue_deck.can_play_slot(_selected_slot):
		sound_synth.play_elixir_ready()

	# 3. Collect live entity lists once for deterministic step
	var blue_units: Array[Unit] = []
	var red_units: Array[Unit] = []
	var all_alive_units: Array[Unit] = []
	for u: Unit in units:
		if u != null and is_instance_valid(u) and not u.is_dead:
			all_alive_units.append(u)
			if u.team == GameConfig.TEAM_BLUE:
				blue_units.append(u)
			else:
				red_units.append(u)

	var blue_tower_arr: Array[CrownTower] = _get_team_towers(GameConfig.TEAM_BLUE)
	var red_tower_arr: Array[CrownTower] = _get_team_towers(GameConfig.TEAM_RED)
	var all_towers: Array[CrownTower] = _get_all_towers()

	# 4. Fair Tactical AI Opponent decision
	var ai_action: Dictionary = ai_opponent.decide_action(
		sim_dt,
		red_deck,
		blue_units,
		red_units,
		blue_towers,
		red_towers,
		is_double_elixir
	)
	if not ai_action.is_empty():
		try_deploy_card(GameConfig.TEAM_RED, int(ai_action["slot_idx"]), Vector2(ai_action["pos"]))

	# 5. Step Crown Towers
	for bt: CrownTower in blue_tower_arr:
		bt.step_combat(sim_dt, red_units, _on_tower_fire)
	for rt: CrownTower in red_tower_arr:
		rt.step_combat(sim_dt, blue_units, _on_tower_fire)

	# 6. Step Units
	for u: Unit in all_alive_units:
		if state != STATE_PLAYING:
			break
		if u.is_dead:
			continue
		if u.team == GameConfig.TEAM_BLUE:
			u.step_ai(sim_dt, red_units, red_tower_arr, all_alive_units, all_towers, _on_unit_attack)
		else:
			u.step_ai(sim_dt, blue_units, blue_tower_arr, all_alive_units, all_towers, _on_unit_attack)

	# 7. Step Projectiles
	var proj_snapshot: Array[Projectile] = projectiles.duplicate()
	for p: Projectile in proj_snapshot:
		if state != STATE_PLAYING:
			break
		if p != null and is_instance_valid(p) and not p.is_finished:
			p.step_flight(sim_dt, _on_projectile_impact)

	# 8. Prune finished entities
	_prune_entities()
	_sync_hud()


func _handle_clock_expired() -> void:
	if not is_overtime:
		if blue_crowns > red_crowns:
			_end_match(GameConfig.TEAM_BLUE, false, "TIME UP")
		elif red_crowns > blue_crowns:
			_end_match(GameConfig.TEAM_RED, false, "TIME UP")
		else:
			# Sudden Death 30s Overtime with 2X Elixir!
			is_overtime = true
			is_double_elixir = true
			time_remaining = GameConfig.OVERTIME_DURATION
			if arena_renderer != null:
				arena_renderer.set_double_elixir_mode(true)
				arena_renderer.set_overtime_mode(true)
			sound_synth.play_double_elixir()
			if hud != null:
				hud.show_banner("SUDDEN DEATH!", ArtPalette.RED_LIGHT, 2.0)
	else:
		# Tiebreaker: lowest current HP among alive towers loses!
		var blue_min: float = _get_lowest_alive_tower_hp(blue_towers)
		var red_min: float = _get_lowest_alive_tower_hp(red_towers)
		if blue_min > red_min + 0.01:
			_end_match(GameConfig.TEAM_BLUE, false, "TIEBREAKER")
		elif red_min > blue_min + 0.01:
			_end_match(GameConfig.TEAM_RED, false, "TIEBREAKER")
		else:
			_end_match(-1, true, "DRAW")


func _get_lowest_alive_tower_hp(team_towers: Dictionary) -> float:
	var lowest: float = INF
	for slot_name in team_towers.keys():
		var t: CrownTower = team_towers[slot_name] as CrownTower
		if t != null and is_instance_valid(t) and not t.is_destroyed:
			lowest = minf(lowest, t.hp)
	return lowest if lowest < INF else 0.0


func _on_tower_fire(tower: CrownTower, target: Unit) -> void:
	if state != STATE_PLAYING or target == null or not is_instance_valid(target):
		return
	var proj: Projectile = Projectile.new()
	proj.setup_targeted(
		tower.projectile_type,
		tower.team,
		tower.position + Vector2(0.0, -10.0),
		target,
		tower.damage,
		tower.projectile_speed,
		0.0
	)
	projectiles_layer.add_child(proj)
	projectiles.append(proj)
	sound_synth.play_arrow_shoot()


func _on_unit_attack(attacker: Unit, target: Node2D) -> void:
	if state != STATE_PLAYING or attacker == null or target == null or not is_instance_valid(target):
		return

	if attacker.projectile_type.is_empty():
		# Melee hit (knight, giant, imp_swarm)
		if target is Unit:
			(target as Unit).take_damage(attacker.damage)
		elif target is CrownTower:
			(target as CrownTower).take_damage(attacker.damage)
		sound_synth.play_hit_melee()
		if vfx_manager != null:
			var slash_pos: Vector2 = attacker.position + attacker.facing_dir * (attacker.radius + 5.0)
			vfx_manager.spawn_melee_slash(slash_pos, attacker.facing_dir, ArtPalette.get_team_light(attacker.team), attacker.radius + 10.0)
			vfx_manager.spawn_hit_sparks(target.position, ArtPalette.GOLD_BRIGHT, 5)
			vfx_manager.spawn_floating_text(target.position + Vector2(0.0, -12.0), "-%d" % int(round(attacker.damage)), ArtPalette.GOLD_BRIGHT, 11)
	else:
		# Ranged projectile (archers, bomber)
		var proj: Projectile = Projectile.new()
		proj.setup_targeted(
			attacker.projectile_type,
			attacker.team,
			attacker.position + Vector2(0.0, -6.0),
			target,
			attacker.damage,
			attacker.projectile_speed,
			attacker.splash_radius
		)
		projectiles_layer.add_child(proj)
		projectiles.append(proj)
		if attacker.projectile_type == "arrow":
			sound_synth.play_arrow_shoot()


func _on_projectile_impact(proj: Projectile, impact_pos: Vector2, direct_target: Node2D) -> void:
	if state != STATE_PLAYING or proj == null:
		return

	var enemy_team: int = GameConfig.TEAM_RED if proj.team == GameConfig.TEAM_BLUE else GameConfig.TEAM_BLUE
	var enemy_tower_dict: Dictionary = red_towers if enemy_team == GameConfig.TEAM_RED else blue_towers

	if proj.proj_type == "fireball":
		var radius: float = proj.splash_radius
		# Damage + radial knockback to opposing troops inside Fireball radius
		for u: Unit in units:
			if u == null or not is_instance_valid(u) or u.is_dead or u.team != enemy_team:
				continue
			if u.position.distance_to(impact_pos) <= radius + 2.0:
				u.take_damage(proj.damage)
				if not u.is_dead:
					var kb_vec: Vector2 = u.position - impact_pos
					var kb_dir: Vector2 = kb_vec.normalized() if kb_vec.length_squared() > 0.01 else (Vector2.UP if proj.team == GameConfig.TEAM_BLUE else Vector2.DOWN)
					u.apply_knockback(kb_dir * proj.knockback)

		# Reduced Crown Tower damage (90) to opposing towers inside radius (wakes dormant King!)
		for slot_name in enemy_tower_dict.keys():
			if state != STATE_PLAYING:
				break
			var t: CrownTower = enemy_tower_dict[slot_name] as CrownTower
			if t != null and is_instance_valid(t) and not t.is_destroyed:
				if t.position.distance_to(impact_pos) <= radius + t.radius * 0.5:
					t.take_damage(proj.tower_damage)

		if vfx_manager != null:
			vfx_manager.spawn_splash_explosion(impact_pos, radius, true)
			vfx_manager.trigger_shake(10.0, 0.28)
			vfx_manager.spawn_floating_text(impact_pos + Vector2(0.0, -14.0), "BOOM!", ArtPalette.FIRE_YELLOW, 16)
		sound_synth.play_fireball_impact()
		sound_synth.haptic_heavy()
		_hitstop_timer = 0.035
	elif proj.splash_radius > 0.0:
		# Bomber AOE splash damage
		var radius: float = proj.splash_radius
		for u: Unit in units:
			if u == null or not is_instance_valid(u) or u.is_dead or u.team != enemy_team:
				continue
			if u.position.distance_to(impact_pos) <= radius + 2.0:
				u.take_damage(proj.damage)
		for slot_name in enemy_tower_dict.keys():
			if state != STATE_PLAYING:
				break
			var t: CrownTower = enemy_tower_dict[slot_name] as CrownTower
			if t != null and is_instance_valid(t) and not t.is_destroyed:
				if t.position.distance_to(impact_pos) <= radius + t.radius * 0.5:
					t.take_damage(proj.damage)
		if vfx_manager != null:
			vfx_manager.spawn_splash_explosion(impact_pos, radius, false)
			vfx_manager.trigger_shake(3.5, 0.14)
		sound_synth.play_bomb_explode()
	else:
		# Single-target arrow / tower_arrow / king_cannon
		if direct_target != null and is_instance_valid(direct_target):
			if direct_target is Unit:
				var u: Unit = direct_target as Unit
				if not u.is_dead:
					u.take_damage(proj.damage)
			elif direct_target is CrownTower:
				var t: CrownTower = direct_target as CrownTower
				if not t.is_destroyed:
					t.take_damage(proj.damage)
		if vfx_manager != null:
			vfx_manager.spawn_hit_sparks(impact_pos, ArtPalette.get_team_light(proj.team), 4)


func _on_unit_died(unit: Unit) -> void:
	if vfx_manager != null and unit != null:
		vfx_manager.spawn_hit_sparks(unit.position, ArtPalette.get_team_light(unit.team), 6)


func _on_tower_woke_up(tower: CrownTower) -> void:
	sound_synth.play_king_wake()
	if vfx_manager != null and tower != null:
		vfx_manager.spawn_floating_text(tower.position + Vector2(0.0, -28.0), "KING AWAKE!", ArtPalette.GOLD_BRIGHT, 14)


func _on_tower_destroyed(tower: CrownTower) -> void:
	if tower == null:
		return
	var is_king: bool = (tower.tower_slot == GameConfig.TOWER_KING)
	var attacker_team: int = GameConfig.TEAM_RED if tower.team == GameConfig.TEAM_BLUE else GameConfig.TEAM_BLUE

	if arena_renderer != null:
		arena_renderer.set_tower_ruin_state(tower.team, tower.tower_slot, true)
	if vfx_manager != null:
		vfx_manager.spawn_tower_collapse(tower.position, tower.team, is_king)
		vfx_manager.spawn_crown_burst(tower.position, attacker_team)
	sound_synth.play_tower_destroy()
	sound_synth.haptic_heavy()

	if is_king:
		if attacker_team == GameConfig.TEAM_BLUE:
			blue_crowns = 3
		else:
			red_crowns = 3
		if hud != null:
			hud.show_banner("3-CROWN KO!", ArtPalette.GOLD_BRIGHT, 1.9)
		_end_match(attacker_team, false, "3-CROWN KO!")
		return

	# Princess Tower destroyed -> +1 Crown, wake friendly King, unlock opponent pocket!
	if attacker_team == GameConfig.TEAM_BLUE:
		blue_crowns = mini(3, blue_crowns + 1)
	else:
		red_crowns = mini(3, red_crowns + 1)

	var friendly_dict: Dictionary = blue_towers if tower.team == GameConfig.TEAM_BLUE else red_towers
	var friendly_king: CrownTower = friendly_dict.get(GameConfig.TOWER_KING, null) as CrownTower
	if friendly_king != null and is_instance_valid(friendly_king) and not friendly_king.is_destroyed:
		friendly_king.wake_up()

	if is_overtime:
		if hud != null:
			hud.show_banner("OVERTIME KO!", ArtPalette.GOLD_BRIGHT, 1.8)
		_end_match(attacker_team, false, "OVERTIME KO!")
		return

	if hud != null:
		if attacker_team == GameConfig.TEAM_BLUE:
			hud.show_banner("CROWN! POCKET OPEN!", ArtPalette.GOLD_BRIGHT, 1.6)
		else:
			hud.show_banner("TOWER LOST!", ArtPalette.RED_LIGHT, 1.5)


func _end_match(p_winner: int, p_draw: bool, p_reason: String) -> void:
	if state == STATE_GAME_OVER:
		return
	state = STATE_GAME_OVER
	winner_team = p_winner
	is_draw = p_draw
	win_reason = p_reason
	_selected_slot = -1
	_is_dragging_card = false
	_clear_deploy_preview()

	var player_won: bool = (not p_draw and p_winner == GameConfig.TEAM_BLUE)
	save_stats = SaveManager.record_match(player_won, p_draw, blue_crowns)

	if player_won:
		sound_synth.play_victory()
	else:
		sound_synth.play_defeat()

	if hud != null:
		hud.set_screen_state(STATE_GAME_OVER)
	_sync_hud()


func _spawn_all_towers() -> void:
	blue_towers.clear()
	red_towers.clear()
	var slots: Array[String] = [
		GameConfig.TOWER_KING,
		GameConfig.TOWER_PRINCESS_LEFT,
		GameConfig.TOWER_PRINCESS_RIGHT,
	]
	for team: int in [GameConfig.TEAM_BLUE, GameConfig.TEAM_RED]:
		for slot_name: String in slots:
			var t: CrownTower = CrownTower.new()
			t.name = "%s_%s" % ["Blue" if team == GameConfig.TEAM_BLUE else "Red", slot_name]
			t.setup(team, slot_name)
			t.destroyed.connect(_on_tower_destroyed)
			t.woke_up.connect(_on_tower_woke_up)
			towers_layer.add_child(t)
			if team == GameConfig.TEAM_BLUE:
				blue_towers[slot_name] = t
			else:
				red_towers[slot_name] = t


func _clear_entities() -> void:
	for u: Unit in units:
		if u != null and is_instance_valid(u):
			u.queue_free()
	units.clear()

	for p: Projectile in projectiles:
		if p != null and is_instance_valid(p):
			p.queue_free()
	projectiles.clear()

	for t: CrownTower in _get_all_towers():
		if t != null and is_instance_valid(t):
			t.queue_free()
	blue_towers.clear()
	red_towers.clear()


func _prune_entities() -> void:
	for i: int in range(units.size() - 1, -1, -1):
		var u: Unit = units[i]
		if u == null or not is_instance_valid(u) or u.is_dead:
			if u != null and is_instance_valid(u):
				u.queue_free()
			units.remove_at(i)

	for i: int in range(projectiles.size() - 1, -1, -1):
		var p: Projectile = projectiles[i]
		if p == null or not is_instance_valid(p) or p.is_finished:
			if p != null and is_instance_valid(p):
				p.queue_free()
			projectiles.remove_at(i)


func _get_team_towers(team: int) -> Array[CrownTower]:
	var out: Array[CrownTower] = []
	var dict: Dictionary = blue_towers if team == GameConfig.TEAM_BLUE else red_towers
	for slot_name in dict.keys():
		var t: CrownTower = dict[slot_name] as CrownTower
		if t != null and is_instance_valid(t):
			out.append(t)
	return out


func _get_all_towers() -> Array[CrownTower]:
	var out: Array[CrownTower] = []
	out.append_array(_get_team_towers(GameConfig.TEAM_BLUE))
	out.append_array(_get_team_towers(GameConfig.TEAM_RED))
	return out


func _is_tower_down(team_towers: Dictionary, slot_name: String) -> bool:
	var t: CrownTower = team_towers.get(slot_name, null) as CrownTower
	return t == null or not is_instance_valid(t) or t.is_destroyed


func _count_units(team: int) -> int:
	var c: int = 0
	for u: Unit in units:
		if u != null and is_instance_valid(u) and not u.is_dead and u.team == team:
			c += 1
	return c


func get_match_snapshot() -> Dictionary:
	return {
		"state": state,
		"time_remaining": time_remaining,
		"is_double_elixir": is_double_elixir,
		"is_overtime": is_overtime,
		"blue_crowns": blue_crowns,
		"red_crowns": red_crowns,
		"blue_elixir": blue_deck.elixir,
		"red_elixir": red_deck.elixir,
		"blue_hand": blue_deck.hand.duplicate(),
		"blue_next_card": blue_deck.next_card,
		"winner": winner_team,
		"is_draw": is_draw,
		"win_reason": win_reason,
		"blue_unit_count": _count_units(GameConfig.TEAM_BLUE),
		"red_unit_count": _count_units(GameConfig.TEAM_RED),
		"projectile_count": projectiles.size(),
	}


func _sync_hud() -> void:
	if hud == null:
		return
	var muted: bool = sound_synth.is_muted() if sound_synth != null else false
	hud.sync_from_snapshot(get_match_snapshot(), save_stats, _selected_slot, muted)


func _on_hud_battle_pressed() -> void:
	sound_synth.play_ui_click()
	start_match(-1)


func _on_hud_pause_pressed() -> void:
	sound_synth.play_ui_click()
	toggle_pause()


func _on_hud_resume_pressed() -> void:
	sound_synth.play_ui_click()
	set_paused(false)


func _on_hud_restart_pressed() -> void:
	sound_synth.play_ui_click()
	restart_match()


func _on_hud_menu_pressed() -> void:
	sound_synth.play_ui_click()
	return_to_menu()


func _on_hud_mute_pressed() -> void:
	toggle_mute()


func _on_hud_card_drag_updated(slot_idx: int, screen_pos: Vector2, active: bool) -> void:
	if state != STATE_PLAYING:
		return
	_is_dragging_card = active
	if active:
		_selected_slot = slot_idx
		update_deploy_preview(screen_to_world(screen_pos))
		_sync_hud()
	else:
		_clear_deploy_preview()


func _on_hud_card_drag_released(slot_idx: int, screen_pos: Vector2) -> void:
	if state != STATE_PLAYING:
		return
	_is_dragging_card = false
	var world_pos: Vector2 = screen_to_world(screen_pos)
	if world_pos.y < GameConfig.DOCK_RECT.position.y - 6.0:
		if not try_deploy_card(GameConfig.TEAM_BLUE, slot_idx, world_pos):
			_selected_slot = -1
			_clear_deploy_preview()
			_sync_hud()
	else:
		_selected_slot = -1
		_clear_deploy_preview()
		_sync_hud()
