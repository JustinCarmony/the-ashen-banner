shader_type canvas_item;
// Subtle PS1-inspired warm twilight/dawn/lantern ambient grade & edge vignette (GL Compatibility).

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

uniform vec4 tint_color : source_color = vec4(1.0, 0.90, 0.76, 0.35);
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.32;
uniform float vignette_radius : hint_range(0.1, 1.2) = 0.55;
uniform float vignette_softness : hint_range(0.05, 1.2) = 0.65;
uniform vec4 vignette_color : source_color = vec4(0.12, 0.08, 0.06, 1.0);
uniform float warm_lift : hint_range(0.0, 0.25) = 0.025;
uniform float dusk_gradient : hint_range(0.0, 0.5) = 0.07;
uniform float lantern_pulse : hint_range(0.0, 0.15) = 0.02;

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	vec4 src = texture(screen_texture, SCREEN_UV);

	// Gentle living lantern warmth modulation
	float pulse = 1.0 + sin(TIME * 1.35) * lantern_pulse;
	float tint_mix = clamp(tint_color.a, 0.0, 1.0);

	// Soft vertical twilight/dawn gradient (slightly warmer/richer near top horizon)
	float horizon = mix(1.0 + dusk_gradient, 1.0 - dusk_gradient * 0.5, UV.y);

	// Ambient color grade + subtle golden lift
	vec3 graded = mix(src.rgb, src.rgb * tint_color.rgb * horizon, tint_mix);
	graded += tint_color.rgb * (warm_lift * tint_mix * pulse);

	// Soft elliptical edge vignette
	vec2 centered = UV - vec2(0.5);
	float dist = length(centered * vec2(1.12, 1.0)) * 1.41421356;
	float vig_mask = smoothstep(vignette_radius, vignette_radius + max(vignette_softness, 0.001), dist);
	float vig = clamp(vig_mask * vignette_strength, 0.0, 1.0);

	vec3 final_rgb = mix(graded, graded * vignette_color.rgb, vig);
	final_rgb = clamp(final_rgb, vec3(0.0), vec3(1.0));

	COLOR = vec4(final_rgb, v_modulate.a);
}
