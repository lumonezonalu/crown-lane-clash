shader_type canvas_item;

// GL Compatibility-safe periodic diagonal glossy shine sweep shader
// Works cleanly on TextureRect, Sprite2D, Panel, and Button StyleBoxFlat controls.

uniform float sweep_speed : hint_range(0.1, 4.0) = 1.35;
uniform float sweep_interval : hint_range(1.0, 8.0) = 3.2;
uniform float sweep_width : hint_range(0.05, 0.5) = 0.16;
uniform float sweep_slope : hint_range(-1.5, 1.5) = 0.55;
uniform float shine_intensity : hint_range(0.0, 1.0) = 0.34;
uniform vec4 shine_color : source_color = vec4(1.0, 0.98, 0.88, 1.0);

void fragment() {
	vec4 base_col = COLOR;
	float cycle_time = mod(TIME * sweep_speed, sweep_interval);
	float progress = cycle_time * 1.4 - 0.35;
	float diag = UV.x + UV.y * sweep_slope;
	float dist = abs(diag - progress);
	float band = smoothstep(sweep_width, 0.0, dist);
	float core = smoothstep(sweep_width * 0.38, 0.0, dist);
	float gloss = clamp(band * 0.65 + core * 0.55, 0.0, 1.0) * shine_intensity;

	vec3 final_rgb = mix(base_col.rgb, shine_color.rgb, gloss);
	COLOR = vec4(final_rgb, base_col.a);
}
