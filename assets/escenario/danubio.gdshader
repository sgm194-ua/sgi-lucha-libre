shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.055, 0.21, 0.23, 1.0);
uniform vec4 surface_color : source_color = vec4(0.25, 0.46, 0.49, 1.0);
uniform float current_speed : hint_range(0.0, 5.0) = 1.1;
uniform float ripple_strength : hint_range(0.0, 1.0) = 0.24;

varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 current = world_xz - vec2(0.13, 1.0) * TIME * current_speed;
	float drift = sin(dot(current, vec2(0.07, -0.035))) + 0.55 * sin(current.y * 0.13);
	float swell = dot(current, vec2(0.33, 0.45)) + drift * 1.7;
	float ripple = dot(current, vec2(-0.88, 1.08)) + drift * 2.4 - TIME * 0.7;
	float detail = dot(current, vec2(1.46, 2.3)) + TIME * 0.45;

	vec2 slope = vec2(0.33, 0.45) * cos(swell)
		+ vec2(-0.29, 0.36) * cos(ripple)
		+ vec2(0.13, 0.21) * cos(detail);
	vec3 water_normal = normalize(vec3(-slope.x * ripple_strength, 1.0, -slope.y * ripple_strength));
	NORMAL = normalize(mat3(VIEW_MATRIX) * water_normal);

	float grazing = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	float light_bands = 0.5 + 0.5 * sin(swell + sin(ripple) * 0.3);
	vec3 water_color = mix(deep_color.rgb, surface_color.rgb, 0.09 * light_bands + 0.58 * grazing);
	ALBEDO = water_color;
	EMISSION = water_color * 0.16;
	ROUGHNESS = 0.26;
	SPECULAR = 0.55;
}
