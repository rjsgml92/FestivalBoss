shader_type canvas_item;
render_mode unshaded;

uniform vec2 player_uv = vec2(0.5, 0.72);

void fragment() {
	vec2 ratio = vec2(1.0, 0.5625);
	float from_player = length((UV - player_uv) * ratio);
	float from_boss = length((UV - vec2(0.5, 0.28)) * ratio);
	float player_light = 1.0 - smoothstep(0.11, 0.46, from_player);
	float boss_light = 1.0 - smoothstep(0.05, 0.26, from_boss);
	float rim = smoothstep(0.0, 0.23, min(UV.x, 1.0 - UV.x));
	float illumination = 0.51 + 0.37 * max(player_light, boss_light) + 0.12 * rim;
	vec4 texel = texture(TEXTURE, UV);
	COLOR = vec4(texel.rgb * illumination + vec3(0.004, 0.004, 0.012), texel.a);
}
