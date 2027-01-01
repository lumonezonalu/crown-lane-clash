class_name UITheme
extends RefCounted

## Unified Supercell UI theme builder for Crown Lane Clash.
## Strictly loads bundled res://assets/fonts/DejaVuSans-Bold.ttf across every control.

const FONT_RES: FontFile = preload("res://assets/fonts/DejaVuSans-Bold.ttf")
const GLOSS_SHADER: Shader = preload("res://assets/shaders/gloss_sweep.gdshader")


static func get_font() -> Font:
	return FONT_RES


static func get_color_by_name(color_name: String) -> Color:
	match color_name.to_lower():
		"blue":
			return ArtPalette.BLUE_PRIMARY
		"green":
			return ArtPalette.GREEN_PLAY
		"gold", "yellow":
			return ArtPalette.GOLD_MID
		"red":
			return ArtPalette.RED_PRIMARY
		"purple", "elixir":
			return ArtPalette.ELIXIR_MID
		"gray", "grey":
			return ArtPalette.GRAY_BTN
		_:
			return ArtPalette.BLUE_PRIMARY


static func make_button_style(base_color: Color, pressed: bool = false, radius: int = 12) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = base_color.darkened(0.08) if pressed else base_color
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.border_color = ArtPalette.OUTLINE_INK
	sb.border_width_left = 3
	sb.border_width_right = 3
	sb.border_width_top = 3
	sb.border_width_bottom = 3 if pressed else 6
	sb.shadow_color = Color(0.05, 0.04, 0.09, 0.42)
	sb.shadow_size = 2 if pressed else 4
	sb.shadow_offset = Vector2(0.0, 1.0 if pressed else 3.0)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 10.0 if pressed else 8.0
	sb.content_margin_bottom = 8.0 if pressed else 10.0
	return sb


static func make_panel_style(bg_color: Color, border_color: Color, radius: int = 14, border_width: int = 3) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.border_color = border_color
	sb.border_width_left = border_width
	sb.border_width_right = border_width
	sb.border_width_top = border_width
	sb.border_width_bottom = border_width + 2
	sb.shadow_color = Color(0.04, 0.05, 0.10, 0.45)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0.0, 4.0)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	return sb


static func make_card_frame_style(state: String = "normal", radius: int = 10) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	match state:
		"selected":
			sb.bg_color = Color("#2C3B57")
			sb.border_color = ArtPalette.GOLD_BRIGHT
			sb.border_width_left = 3
			sb.border_width_right = 3
			sb.border_width_top = 3
			sb.border_width_bottom = 5
			sb.shadow_color = Color(1.0, 0.86, 0.25, 0.55)
			sb.shadow_size = 8
			sb.shadow_offset = Vector2(0.0, 2.0)
		"unaffordable":
			sb.bg_color = Color("#18202E")
			sb.border_color = Color("#3A4559")
			sb.border_width_left = 2
			sb.border_width_right = 2
			sb.border_width_top = 2
			sb.border_width_bottom = 4
			sb.shadow_color = Color(0.0, 0.0, 0.0, 0.30)
			sb.shadow_size = 2
			sb.shadow_offset = Vector2(0.0, 2.0)
		_:
			sb.bg_color = Color("#24314A")
			sb.border_color = ArtPalette.OUTLINE_INK
			sb.border_width_left = 3
			sb.border_width_right = 3
			sb.border_width_top = 3
			sb.border_width_bottom = 5
			sb.shadow_color = Color(0.04, 0.05, 0.10, 0.42)
			sb.shadow_size = 4
			sb.shadow_offset = Vector2(0.0, 3.0)
	return sb


static func make_elixir_bar_bg_style() -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color("#190E26")
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	sb.border_color = ArtPalette.OUTLINE_INK
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 3
	return sb


static func make_elixir_bar_fill_style(double_elixir: bool = false) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = ArtPalette.ELIXIR_BRIGHT if double_elixir else ArtPalette.ELIXIR_MID
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	sb.border_color = ArtPalette.GOLD_BRIGHT if double_elixir else ArtPalette.ELIXIR_SHINE
	sb.border_width_top = 2
	return sb


static func make_pill_style(bg_color: Color, border_color: Color) -> StyleBoxFlat:
	return make_panel_style(bg_color, border_color, 18, 2)


static func make_modal_style() -> StyleBoxFlat:
	return make_panel_style(ArtPalette.PANEL_BG, ArtPalette.GOLD_MID, 18, 4)


static func style_button(btn: Button, base_color: Color, font_size: int = 16) -> void:
	if btn == null:
		return
	var normal_sb: StyleBoxFlat = make_button_style(base_color, false, 12)
	var hover_sb: StyleBoxFlat = make_button_style(base_color.lightened(0.10), false, 12)
	var pressed_sb: StyleBoxFlat = make_button_style(base_color.darkened(0.06), true, 12)
	var disabled_sb: StyleBoxFlat = make_button_style(ArtPalette.GRAY_BTN.darkened(0.25), true, 12)

	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", pressed_sb)
	btn.add_theme_stylebox_override("disabled", disabled_sb)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	btn.add_theme_font_override("font", FONT_RES)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color("#FFFDF0"))
	btn.add_theme_color_override("font_pressed_color", Color("#EAEAEA"))
	btn.add_theme_color_override("font_disabled_color", Color(0.75, 0.78, 0.84, 0.75))
	btn.add_theme_color_override("font_outline_color", ArtPalette.OUTLINE_INK)
	btn.add_theme_constant_override("outline_size", 4)


static func style_button_preset(btn: Button, preset: String, font_size: int = 16) -> void:
	style_button(btn, get_color_by_name(preset), font_size)


static func style_label(lbl: Label, font_size: int = 16, text_color: Color = Color.WHITE, outline_size: int = 4) -> void:
	if lbl == null:
		return
	lbl.add_theme_font_override("font", FONT_RES)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", text_color)
	lbl.add_theme_color_override("font_outline_color", ArtPalette.OUTLINE_INK)
	lbl.add_theme_constant_override("outline_size", outline_size)
	lbl.add_theme_color_override("font_shadow_color", Color(0.08, 0.05, 0.12, 0.55))
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 2)


static func create_gloss_material() -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = GLOSS_SHADER
	return mat
