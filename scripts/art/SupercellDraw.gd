class_name SupercellDraw
extends RefCounted

## Stylized 2.5D Supercell vector drawing primitives with clean deduplicated polygons
## (zero Godot triangulation warnings) and strict PRD Section 6.3 signatures.


## Builds a clean, deduplicated convex rounded-rectangle polygon safe for draw_colored_polygon.
static func build_rounded_rect_points(rect: Rect2, radius: float, corner_steps: int = 6) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	if rect.size.x < 1.0 or rect.size.y < 1.0:
		return pts

	var r: float = clampf(radius, 0.0, minf(rect.size.x, rect.size.y) * 0.48)
	if r <= 0.5:
		pts.append(rect.position)
		pts.append(Vector2(rect.end.x, rect.position.y))
		pts.append(rect.end)
		pts.append(Vector2(rect.position.x, rect.end.y))
		return pts

	var steps: int = maxi(corner_steps, 3)
	var centers: Array[Vector2] = [
		Vector2(rect.position.x + r, rect.position.y + r),
		Vector2(rect.end.x - r, rect.position.y + r),
		Vector2(rect.end.x - r, rect.end.y - r),
		Vector2(rect.position.x + r, rect.end.y - r),
	]
	var start_angles: Array[float] = [PI, -PI * 0.5, 0.0, PI * 0.5]

	for c_idx in range(4):
		var c: Vector2 = centers[c_idx]
		var a0: float = start_angles[c_idx]
		for s in range(steps + 1):
			var t: float = float(s) / float(steps)
			var ang: float = a0 + t * (PI * 0.5)
			var p: Vector2 = c + Vector2(cos(ang) * r, sin(ang) * r)
			if pts.is_empty() or pts[pts.size() - 1].distance_squared_to(p) > 0.04:
				pts.append(p)

	if pts.size() >= 2 and pts[0].distance_squared_to(pts[pts.size() - 1]) <= 0.04:
		pts.remove_at(pts.size() - 1)
	return pts


## Builds a clean ellipse polygon with optional rotation.
static func build_ellipse_points(center: Vector2, rx: float, ry: float, segments: int = 20, rotation: float = 0.0) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	if rx < 0.5 or ry < 0.5:
		return pts
	var count: int = maxi(segments, 8)
	var cr: float = cos(rotation)
	var sr: float = sin(rotation)
	for i in range(count):
		var ang: float = (TAU * float(i)) / float(count)
		var lx: float = cos(ang) * rx
		var ly: float = sin(ang) * ry
		var p: Vector2 = center + Vector2(lx * cr - ly * sr, lx * sr + ly * cr)
		if pts.is_empty() or pts[pts.size() - 1].distance_squared_to(p) > 0.04:
			pts.append(p)
	if pts.size() >= 2 and pts[0].distance_squared_to(pts[pts.size() - 1]) <= 0.04:
		pts.remove_at(pts.size() - 1)
	return pts


static func _safe_fill_polygon(ci: CanvasItem, pts: PackedVector2Array, color: Color) -> void:
	if pts.size() >= 3 and color.a > 0.001:
		ci.draw_colored_polygon(pts, color)


static func _safe_outline_polygon(ci: CanvasItem, pts: PackedVector2Array, color: Color, width: float) -> void:
	if pts.size() >= 3 and width > 0.1 and color.a > 0.001:
		var closed: PackedVector2Array = PackedVector2Array(pts)
		closed.append(pts[0])
		ci.draw_polyline(closed, color, width, true)


## Outlined arbitrary polygon with clean closed border.
static func draw_outlined_polygon(ci: CanvasItem, points: PackedVector2Array, fill: Color, outline_color: Color = Color("#261B2E"), outline_width: float = 2.0) -> void:
	if points.size() < 3:
		return
	var clean: PackedVector2Array = PackedVector2Array()
	for p in points:
		if clean.is_empty() or clean[clean.size() - 1].distance_squared_to(p) > 0.04:
			clean.append(p)
	if clean.size() >= 2 and clean[0].distance_squared_to(clean[clean.size() - 1]) <= 0.04:
		clean.remove_at(clean.size() - 1)
	if clean.size() < 3:
		return
	_safe_fill_polygon(ci, clean, fill)
	_safe_outline_polygon(ci, clean, outline_color, outline_width)


## PRD Section 6.3: Soft cool ground contact shadow ellipse.
static func draw_shadow(ci: CanvasItem, pos: Vector2, rx: float, ry: float, alpha: float = 0.28) -> void:
	draw_shadow_ellipse(ci, pos, rx, ry, alpha)


static func draw_shadow_ellipse(ci: CanvasItem, center: Vector2, rx: float, ry: float, alpha: float = 0.28) -> void:
	if rx < 1.0 or ry < 1.0 or alpha <= 0.001:
		return
	var outer: PackedVector2Array = build_ellipse_points(center, rx, ry, 18)
	_safe_fill_polygon(ci, outer, Color(0.09, 0.12, 0.20, clampf(alpha * 0.65, 0.0, 1.0)))
	var inner: PackedVector2Array = build_ellipse_points(center, rx * 0.72, ry * 0.72, 16)
	_safe_fill_polygon(ci, inner, Color(0.07, 0.09, 0.16, clampf(alpha * 0.55, 0.0, 1.0)))


## PRD Section 6.3: Rounded box with thick cartoon outline and optional glossy top highlight strip.
static func draw_rounded_box(ci: CanvasItem, rect: Rect2, radius: float, fill: Color, border_color: Color = Color("#1B1410"), border_width: float = 2.5, top_gloss: bool = true) -> void:
	if rect.size.x < 1.0 or rect.size.y < 1.0:
		return
	var pts: PackedVector2Array = build_rounded_rect_points(rect, radius, 6)
	_safe_fill_polygon(ci, pts, fill)

	if top_gloss and rect.size.x > 6.0 and rect.size.y > 6.0:
		var inset: float = minf(2.5, rect.size.x * 0.1)
		var gloss_h: float = maxf(2.0, rect.size.y * 0.36)
		var gloss_rect: Rect2 = Rect2(
			rect.position.x + inset,
			rect.position.y + inset * 0.6,
			rect.size.x - inset * 2.0,
			gloss_h
		)
		var gloss_pts: PackedVector2Array = build_rounded_rect_points(gloss_rect, maxf(1.0, radius - inset), 4)
		_safe_fill_polygon(ci, gloss_pts, Color(1.0, 1.0, 1.0, 0.22))

	_safe_outline_polygon(ci, pts, border_color, border_width)


## 2.5D beveled rounded rectangle (dark lower bevel -> body -> top highlight -> outline).
static func draw_beveled_rect(ci: CanvasItem, rect: Rect2, radius: float, base_color: Color, border_color: Color = Color("#261B2E"), border_width: float = 2.5, bevel_height: float = 4.0) -> void:
	if rect.size.x < 2.0 or rect.size.y < 2.0:
		return
	var bh: float = minf(bevel_height, rect.size.y * 0.35)
	var base_pts: PackedVector2Array = build_rounded_rect_points(rect, radius, 6)
	_safe_fill_polygon(ci, base_pts, base_color.darkened(0.28))

	var top_rect: Rect2 = Rect2(rect.position, Vector2(rect.size.x, maxf(2.0, rect.size.y - bh)))
	var top_pts: PackedVector2Array = build_rounded_rect_points(top_rect, radius, 6)
	_safe_fill_polygon(ci, top_pts, base_color)

	if top_rect.size.x > 6.0 and top_rect.size.y > 5.0:
		var hi_rect: Rect2 = Rect2(
			top_rect.position.x + 2.5,
			top_rect.position.y + 1.5,
			top_rect.size.x - 5.0,
			maxf(2.0, top_rect.size.y * 0.34)
		)
		var hi_pts: PackedVector2Array = build_rounded_rect_points(hi_rect, maxf(1.0, radius - 2.0), 4)
		_safe_fill_polygon(ci, hi_pts, Color(1.0, 1.0, 1.0, 0.25))

	_safe_outline_polygon(ci, base_pts, border_color, border_width)


## PRD Section 6.3: Glossy 3D Supercell candy button with bottom shadow lip & press-down feedback.
static func draw_glossy_button(ci: CanvasItem, rect: Rect2, base_color: Color, pressed: bool = false, radius: float = 12.0) -> void:
	if rect.size.x < 4.0 or rect.size.y < 4.0:
		return
	var lip: float = 2.0 if pressed else 5.0
	var offset_y: float = 3.0 if pressed else 0.0
	var draw_rect: Rect2 = Rect2(rect.position + Vector2(0.0, offset_y), Vector2(rect.size.x, rect.size.y - offset_y))

	# Outer subtle drop shadow
	var sh_rect: Rect2 = Rect2(draw_rect.position + Vector2(0.0, 3.0), draw_rect.size)
	_safe_fill_polygon(ci, build_rounded_rect_points(sh_rect, radius, 6), Color(0.06, 0.05, 0.10, 0.32))

	# Thick 3D bottom lip
	var body_pts: PackedVector2Array = build_rounded_rect_points(draw_rect, radius, 6)
	_safe_fill_polygon(ci, body_pts, base_color.darkened(0.32))

	# Saturated upper face
	var face_rect: Rect2 = Rect2(draw_rect.position, Vector2(draw_rect.size.x, maxf(4.0, draw_rect.size.y - lip)))
	var face_pts: PackedVector2Array = build_rounded_rect_points(face_rect, radius, 6)
	_safe_fill_polygon(ci, face_pts, base_color)

	# Bright glossy top highlight band
	var shine_rect: Rect2 = Rect2(
		face_rect.position.x + 4.0,
		face_rect.position.y + 2.5,
		maxf(2.0, face_rect.size.x - 8.0),
		maxf(3.0, face_rect.size.y * 0.38)
	)
	_safe_fill_polygon(ci, build_rounded_rect_points(shine_rect, maxf(2.0, radius - 3.0), 4), Color(1.0, 1.0, 1.0, 0.28))

	# Specular pill dot on top-left
	if face_rect.size.x > 24.0 and face_rect.size.y > 16.0:
		var pill: Rect2 = Rect2(face_rect.position.x + 7.0, face_rect.position.y + 4.0, minf(16.0, face_rect.size.x * 0.18), 3.5)
		_safe_fill_polygon(ci, build_rounded_rect_points(pill, 1.7, 3), Color(1.0, 1.0, 1.0, 0.55))

	# Crisp dark outline
	_safe_outline_polygon(ci, body_pts, ArtPalette.OUTLINE_INK, 2.8)


## PRD Section 6.3: Outlined cartoon circle.
static func draw_outlined_circle(ci: CanvasItem, center: Vector2, radius: float, fill: Color, outline_color: Color = Color("#1B1410"), outline_width: float = 2.2) -> void:
	if radius < 0.5:
		return
	ci.draw_circle(center, radius, fill)
	if outline_width > 0.1 and outline_color.a > 0.001:
		ci.draw_arc(center, radius, 0.0, TAU, 24, outline_color, outline_width, true)


## 2.5D shaded Supercell sphere/circle (dark rim -> saturated body -> top highlight -> shine dot).
static func draw_chunky_circle(ci: CanvasItem, center: Vector2, radius: float, base_color: Color, outline_color: Color = Color("#261B2E"), outline_width: float = 2.2, highlight: bool = true) -> void:
	if radius < 0.8:
		return
	ci.draw_circle(center, radius, base_color.darkened(0.22))
	ci.draw_circle(center + Vector2(0.0, -radius * 0.08), radius * 0.88, base_color)
	if highlight and radius >= 3.0:
		var hi_pts: PackedVector2Array = build_ellipse_points(
			center + Vector2(-radius * 0.24, -radius * 0.30),
			radius * 0.36,
			radius * 0.22,
			12,
			-0.45
		)
		_safe_fill_polygon(ci, hi_pts, Color(1.0, 1.0, 1.0, 0.36))
		if radius >= 7.0:
			ci.draw_circle(center + Vector2(-radius * 0.34, -radius * 0.36), maxf(1.2, radius * 0.12), Color(1.0, 1.0, 1.0, 0.68))
	if outline_width > 0.1 and outline_color.a > 0.001:
		ci.draw_arc(center, radius, 0.0, TAU, 24, outline_color, outline_width, true)


## 2.5D shaded Supercell chunky ellipse with optional highlight & rotation.
static func draw_chunky_ellipse(ci: CanvasItem, center: Vector2, rx: float, ry: float, base_color: Color, outline_color: Color = Color("#261B2E"), outline_width: float = 2.0, highlight: bool = true, rotation: float = 0.0) -> void:
	if rx < 0.8 or ry < 0.8:
		return
	var outer: PackedVector2Array = build_ellipse_points(center, rx, ry, 20, rotation)
	_safe_fill_polygon(ci, outer, base_color.darkened(0.20))
	var inner: PackedVector2Array = build_ellipse_points(center + Vector2(0.0, -ry * 0.07), rx * 0.88, ry * 0.84, 18, rotation)
	_safe_fill_polygon(ci, inner, base_color)
	if highlight and rx >= 3.5 and ry >= 3.0:
		var hi: PackedVector2Array = build_ellipse_points(center + Vector2(-rx * 0.2, -ry * 0.28), rx * 0.36, ry * 0.22, 12, rotation - 0.25)
		_safe_fill_polygon(ci, hi, Color(1.0, 1.0, 1.0, 0.32))
	_safe_outline_polygon(ci, outer, outline_color, outline_width)


## PRD Section 6.3: Iconic golden 3-point Clash Royale Crown with ruby/gem dots and shine.
static func draw_crown(ci: CanvasItem, center: Vector2, size: float, fill: Color, outlined: bool = true) -> void:
	if size < 2.0:
		return
	var s: float = size * 0.5
	var pts: PackedVector2Array = PackedVector2Array([
		center + Vector2(-s * 0.88, s * 0.58),
		center + Vector2(-s * 1.02, -s * 0.42),
		center + Vector2(-s * 0.44, s * 0.04),
		center + Vector2(0.0, -s * 0.72),
		center + Vector2(s * 0.44, s * 0.04),
		center + Vector2(s * 1.02, -s * 0.42),
		center + Vector2(s * 0.88, s * 0.58),
	])
	# Main crown body
	_safe_fill_polygon(ci, pts, fill)

	# Darker gold base band
	var band: Rect2 = Rect2(center.x - s * 0.86, center.y + s * 0.24, s * 1.72, s * 0.34)
	_safe_fill_polygon(ci, build_rounded_rect_points(band, maxf(1.0, s * 0.12), 3), fill.darkened(0.24))

	# Bright top bevel highlight on central spire
	var spire_hi: PackedVector2Array = PackedVector2Array([
		center + Vector2(-s * 0.22, s * 0.14),
		center + Vector2(0.0, -s * 0.56),
		center + Vector2(s * 0.16, s * 0.14),
	])
	_safe_fill_polygon(ci, spire_hi, Color(1.0, 0.99, 0.82, 0.48))

	if outlined:
		_safe_outline_polygon(ci, pts, ArtPalette.OUTLINE_INK, clampf(size * 0.09, 1.4, 3.0))

	# Crown tip pearls + center gem
	var tip_r: float = clampf(size * 0.085, 1.2, 4.0)
	var tips: Array[Vector2] = [
		center + Vector2(-s * 1.02, -s * 0.45),
		center + Vector2(0.0, -s * 0.75),
		center + Vector2(s * 1.02, -s * 0.45),
	]
	for tpos in tips:
		draw_outlined_circle(ci, tpos, tip_r, fill.lightened(0.25), ArtPalette.OUTLINE_INK, maxf(1.1, tip_r * 0.45))

	if size >= 12.0:
		var gem_r: float = maxf(1.6, size * 0.095)
		draw_outlined_circle(ci, center + Vector2(0.0, s * 0.40), gem_r, Color("#E53935"), ArtPalette.OUTLINE_INK, 1.2)


## PRD Section 6.3: Glossy magenta-purple Clash Royale Elixir droplet.
static func draw_elixir_drop(ci: CanvasItem, center: Vector2, radius: float, fill: Color = Color("#D63AF9")) -> void:
	if radius < 2.0:
		return
	var r: float = radius
	var pts: PackedVector2Array = PackedVector2Array()
	# Tip at top
	pts.append(center + Vector2(0.0, -r * 1.28))
	# Smooth right curve down into round bottom bulb and up left curve
	var arc_steps: int = 16
	for i in range(arc_steps + 1):
		var t: float = float(i) / float(arc_steps)
		var ang: float = lerpf(-0.42, PI + 0.42, t)
		var px: float = cos(ang) * r * 0.92
		var py: float = r * 0.22 + sin(ang) * r * 0.92
		var p: Vector2 = center + Vector2(px, py)
		if pts[pts.size() - 1].distance_squared_to(p) > 0.04:
			pts.append(p)

	# Dark rim body + brighter inner core
	_safe_fill_polygon(ci, pts, fill.darkened(0.24))
	var inner_c: Vector2 = center + Vector2(0.0, r * 0.16)
	ci.draw_circle(inner_c, r * 0.72, fill)
	ci.draw_circle(inner_c + Vector2(0.0, -r * 0.16), r * 0.46, fill.lightened(0.24))

	# Glossy curved specular droplet highlight
	var hi: PackedVector2Array = build_ellipse_points(
		center + Vector2(-r * 0.28, r * 0.02),
		r * 0.20,
		r * 0.36,
		10,
		0.32
	)
	_safe_fill_polygon(ci, hi, Color(1.0, 0.92, 1.0, 0.72))
	ci.draw_circle(center + Vector2(-r * 0.20, -r * 0.46), maxf(1.2, r * 0.11), Color(1.0, 1.0, 1.0, 0.85))

	_safe_outline_polygon(ci, pts, ArtPalette.OUTLINE_INK, clampf(r * 0.18, 1.6, 3.0))


## Stylized sword icon for banners, badges, and battle buttons.
static func draw_sword_icon(ci: CanvasItem, center: Vector2, size: float, angle: float = -0.65) -> void:
	if size < 4.0:
		return
	var s: float = size * 0.5
	var ca: float = cos(angle)
	var sa: float = sin(angle)
	var xform := func(v: Vector2) -> Vector2:
		return center + Vector2(v.x * ca - v.y * sa, v.x * sa + v.y * ca)

	# Blade polygon
	var blade: PackedVector2Array = PackedVector2Array([
		xform.call(Vector2(-s * 0.16, s * 0.25)),
		xform.call(Vector2(-s * 0.14, -s * 0.68)),
		xform.call(Vector2(0.0, -s * 1.0)),
		xform.call(Vector2(s * 0.14, -s * 0.68)),
		xform.call(Vector2(s * 0.16, s * 0.25)),
	])
	draw_outlined_polygon(ci, blade, ArtPalette.STEEL_LIGHT, ArtPalette.OUTLINE_PLUM, maxf(1.4, size * 0.06))

	# Blade ridge highlight
	ci.draw_line(xform.call(Vector2(0.0, -s * 0.86)), xform.call(Vector2(0.0, s * 0.20)), Color(1.0, 1.0, 1.0, 0.65), maxf(1.2, size * 0.05), true)

	# Crossguard
	var guard: PackedVector2Array = PackedVector2Array([
		xform.call(Vector2(-s * 0.44, s * 0.18)),
		xform.call(Vector2(s * 0.44, s * 0.18)),
		xform.call(Vector2(s * 0.38, s * 0.36)),
		xform.call(Vector2(-s * 0.38, s * 0.36)),
	])
	draw_outlined_polygon(ci, guard, ArtPalette.GOLD_MID, ArtPalette.OUTLINE_PLUM, maxf(1.4, size * 0.06))

	# Grip + Pommel
	ci.draw_line(xform.call(Vector2(0.0, s * 0.36)), xform.call(Vector2(0.0, s * 0.78)), ArtPalette.LEATHER_DARK, maxf(2.4, size * 0.12), true)
	draw_outlined_circle(ci, xform.call(Vector2(0.0, s * 0.84)), maxf(2.0, size * 0.11), ArtPalette.GOLD_BRIGHT, ArtPalette.OUTLINE_PLUM, maxf(1.2, size * 0.05))


## PRD Section 6.3: Team-colored Clash Royale HP bar with thick outline, top gloss, and optional numeric HP.
static func draw_hp_bar(ci: CanvasItem, center_top: Vector2, width: float, height: float, ratio: float, team: int, show_text: bool = false, font: Font = null, hp_text: String = "") -> void:
	var clamped_ratio: float = clampf(ratio, 0.0, 1.0)
	var bg_rect: Rect2 = Rect2(center_top.x - width * 0.5, center_top.y, width, height)
	var r: float = minf(height * 0.45, 4.5)

	# Dark recessed bar background
	var bg_pts: PackedVector2Array = build_rounded_rect_points(bg_rect, r, 4)
	_safe_fill_polygon(ci, bg_pts, Color("#15111C"))

	# Team fill bar
	var pad: float = 1.5
	var inner_w: float = maxf(0.0, (width - pad * 2.0) * clamped_ratio)
	var inner_h: float = maxf(2.0, height - pad * 2.0)
	if inner_w >= 2.0:
		var fill_color: Color = ArtPalette.get_team_primary(team)
		var fill_rect: Rect2 = Rect2(bg_rect.position.x + pad, bg_rect.position.y + pad, inner_w, inner_h)
		var fill_r: float = minf(r - 0.8, minf(inner_w, inner_h) * 0.45)
		var fill_pts: PackedVector2Array = build_rounded_rect_points(fill_rect, maxf(0.5, fill_r), 4)
		_safe_fill_polygon(ci, fill_pts, fill_color)

		# Top bright specular strip inside HP fill
		if inner_w >= 4.0 and inner_h >= 4.0:
			var hi_rect: Rect2 = Rect2(fill_rect.position.x + 1.0, fill_rect.position.y + 0.8, inner_w - 2.0, maxf(1.5, inner_h * 0.38))
			_safe_fill_polygon(ci, build_rounded_rect_points(hi_rect, maxf(0.5, fill_r * 0.6), 3), Color(1.0, 1.0, 1.0, 0.38))

	# Crisp dark outer frame
	_safe_outline_polygon(ci, bg_pts, ArtPalette.OUTLINE_INK, 1.8)

	if show_text and not hp_text.is_empty():
		var use_font: Font = font if font != null else UITheme.get_font()
		var fsize: int = maxi(9, int(round(height * 0.92)))
		var text_y: float = bg_rect.position.y + height * 0.82
		draw_outlined_text(ci, use_font, Vector2(center_top.x, text_y), hp_text, fsize, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, -1.0, ArtPalette.OUTLINE_INK, 2)


## Convenience alias matching SupercellDraw naming.
static func draw_health_bar(ci: CanvasItem, center_top: Vector2, width: float, height: float, ratio: float, team: int, show_text: bool = false, font: Font = null, hp_text: String = "") -> void:
	draw_hp_bar(ci, center_top, width, height, ratio, team, show_text, font, hp_text)


## PRD Section 6.3: Multi-directional bold outlined text strictly using bundled Font (no OS fallback).
static func draw_outlined_text(ci: CanvasItem, font: Font, pos: Vector2, text: String, font_size: int, fill: Color, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, width: float = -1.0, outline_color: Color = Color("#1A120E"), outline_px: int = 2) -> void:
	if text.is_empty():
		return
	var f: Font = font if font != null else UITheme.get_font()
	if f == null:
		return

	var draw_pos: Vector2 = pos
	var draw_align: HorizontalAlignment = alignment
	var draw_width: float = width
	if width < 0.0:
		var sz: Vector2 = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		if alignment == HORIZONTAL_ALIGNMENT_CENTER:
			draw_pos.x -= sz.x * 0.5
		elif alignment == HORIZONTAL_ALIGNMENT_RIGHT:
			draw_pos.x -= sz.x
		draw_align = HORIZONTAL_ALIGNMENT_LEFT
		draw_width = -1.0

	if outline_px > 0:
		var o: float = float(outline_px)
		# Drop shadow slightly lower for chunky 3D Supercell lettering
		ci.draw_string(f, draw_pos + Vector2(0.0, o + 1.0), text, draw_align, draw_width, font_size, outline_color)
		var offsets: Array[Vector2] = [
			Vector2(-o, 0.0), Vector2(o, 0.0),
			Vector2(0.0, -o), Vector2(0.0, o),
			Vector2(-o * 0.72, -o * 0.72), Vector2(o * 0.72, -o * 0.72),
			Vector2(-o * 0.72, o * 0.72), Vector2(o * 0.72, o * 0.72),
		]
		for off in offsets:
			ci.draw_string(f, draw_pos + off, text, draw_align, draw_width, font_size, outline_color)

	ci.draw_string(f, draw_pos, text, draw_align, draw_width, font_size, fill)


## Stylized cartoon starburst polygon for hit sparks and crown celebrations.
static func draw_starburst(ci: CanvasItem, center: Vector2, outer_r: float, inner_r: float, spikes: int, fill: Color, rotation: float = 0.0, outline_color: Color = Color(0.0, 0.0, 0.0, 0.0), outline_width: float = 0.0) -> void:
	if outer_r < 1.0 or inner_r < 0.4 or spikes < 3:
		return
	var total: int = spikes * 2
	var pts: PackedVector2Array = PackedVector2Array()
	for i in range(total):
		var ang: float = rotation + (TAU * float(i)) / float(total)
		var rad: float = outer_r if (i % 2 == 0) else inner_r
		pts.append(center + Vector2(cos(ang) * rad, sin(ang) * rad))
	_safe_fill_polygon(ci, pts, fill)
	if outline_width > 0.1 and outline_color.a > 0.001:
		_safe_outline_polygon(ci, pts, outline_color, outline_width)
