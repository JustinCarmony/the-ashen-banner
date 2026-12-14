shader_type canvas_item;
// Gentle 32-bit pixel-art water ripple shimmer & sun glint for GL Compatibility.

uniform float ripple_speed : hint_range(0.0, 5.0) = 1.35;
uniform float ripple_amplitude : hint_range(0.0, 0.05) = 0.008;
uniform float ripple_frequency : hint_range(1.0, 64.0) = 20.0;
uniform float pixel_snap : hint_range(4.0, 256.0) = 48.0;

uniform vec4 water_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 glint_color : source_color = vec4(0.88, 0.96, 1.0, 1.0);
uniform float glint_strength : hint_range(0.0, 1.0) = 0.22;
uniform float glint_speed : hint_range(0.0, 5.0) = 1.15;

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	float grid = max(pixel_snap, 4.0);
	vec2 pix_uv = floor(UV * grid) / grid;

	// Pixel-locked horizontal ripple wave
	float wave_a = sin(pix_uv.y * ripple_frequency + TIME * ripple_speed);
	float wave_b = cos(pix_uv.y * (ripple_frequency * 1.65) - TIME * (ripple_speed * 0.8) + pix_uv.x * 6.2831853);
	float wave = wave_a * 0.7 + wave_b * 0.3;

	// Snap horizontal shift to exact texture pixels when sampling a sprite/tile texture
	vec2 texel = (TEXTURE_PIXEL_SIZE.x < 0.5) ? TEXTURE_PIXEL_SIZE : vec2(1.0 / grid);
	float shift_pixels = clamp(wave * ripple_amplitude * 125.0, -1.5, 1.5);
	float snapped_dx = floor(shift_pixels + 0.5) * texel.x;

	vec2 sample_uv = clamp(vec2(UV.x + snapped_dx, UV.y), vec2(0.0), vec2(1.0));
	vec4 base = texture(TEXTURE, sample_uv) * v_modulate;

	// Subtle pixel-locked sun glint sparkle bands
	float g_a = sin(pix_uv.x * 22.0 + pix_uv.y * 10.0 + TIME * glint_speed) * 0.5 + 0.5;
	float g_b = cos(pix_uv.x * 14.0 - pix_uv.y * 26.0 - TIME * (glint_speed * 1.25)) * 0.5 + 0.5;
	float glint_spark = smoothstep(0.68, 0.94, g_a * g_b * 1.45);
	float glint_line = smoothstep(0.82, 0.98, sin(pix_uv.y * ripple_frequency * 1.35 + TIME * (ripple_speed * 1.1)) * 0.5 + 0.5);
	float glint = clamp(glint_spark * 0.8 + glint_line * 0.3, 0.0, 1.0) * glint_strength;

	vec3 tinted = base.rgb * water_tint.rgb;
	vec3 final_rgb = mix(tinted, glint_color.rgb, glint * glint_color.a);

	COLOR = vec4(final_rgb, base.a * water_tint.a);
}
