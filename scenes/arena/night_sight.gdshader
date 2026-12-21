shader_type canvas_item;
render_mode unshaded;

uniform vec2 player_uv = vec2(0.5, 0.72);

uniform sampler2D ai_room : source_color, filter_nearest;
uniform float domain_light : hint_range(0.0, 1.0) = 0.0;
uniform vec2 beam_origin = vec2(0.5, 0.24);
uniform vec2 beam_axis = vec2(0.0, 1.0);
uniform float beam_charge : hint_range(0.0, 1.0) = 0.0;
uniform float beam_light : hint_range(0.0, 1.0) = 0.0;
uniform float ai_level : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 ratio = vec2(1.0, 0.5625);
	float from_player = length((UV - player_uv) * ratio);
	float from_boss = length((UV - vec2(0.5, 0.32)) * ratio);
	float player_light = 1.0 - smoothstep(0.11, 0.46, from_player);
	float boss_light = 1.0 - smoothstep(0.05, 0.26, from_boss);
	float rim = smoothstep(0.0, 0.23, min(UV.x, 1.0 - UV.x));
	float illumination = 0.51 + 0.37 * max(player_light, boss_light) + 0.12 * rim;
	vec4 texel = texture(TEXTURE, UV);
	vec3 dark = texel.rgb * illumination + vec3(0.005, 0.006, 0.015);
	if (UV.y < 0.19 || UV.x < 0.067 || UV.x > 0.933) {
		dark = mix(dark, texel.rgb, 0.62);
	}
	float focus = exp(-from_boss * 14.0);
	dark *= 1.0 - domain_light * 0.54 * (1.0-focus);
	dark += vec3(0.31, 0.018, 0.12) * focus * domain_light;
	vec3 light = texture(ai_room, UV).rgb;
	vec2 cells = floor(UV * vec2(80.0, 45.0));
	float noise = fract(sin(dot(cells, vec2(31.2, 17.6))) * 1143.39);
	float radius = length((cells / vec2(80.0, 45.0) - vec2(0.5, 0.27)) * ratio);
	float wipe = ai_level * 0.86 - radius - noise * 0.076;
	vec3 room = mix(dark, light, smoothstep(0.0, 0.10, wipe));
	if (ai_level > 0.01 && ai_level < 0.98 && wipe > 0.0 && wipe < 0.022) {
		room = mix(room, vec3(1.0, 0.12, 0.27), 0.6);
	}
	vec2 world_offset = (UV-beam_origin) * vec2(1920.0,1080.0);
	float along = clamp(dot(world_offset,beam_axis), 0.0, 1500.0);
	float distance_to_beam = length(world_offset-beam_axis*along);
	float bounce = beam_light * exp(-distance_to_beam * 0.018) * (0.71+0.29*sin(along*0.019));
	float local_glow = beam_charge * exp(-length(world_offset)*0.014);
	room += vec3(0.40,0.042,0.093) * bounce + vec3(0.25,0.012,0.054) * local_glow;
	COLOR = vec4(room, texel.a);
}
