shader_type spatial;
// Full-screen pass over the opaque room: a one-pixel dark line where a nearer surface
// meets a farther one, the outline every object gets in hand-drawn pixel rooms.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D normal_tex : hint_normal_roughness_texture, filter_nearest;
uniform float depth_gap = 0.08;
uniform float strength = 0.62;
uniform float crease = 0.35;
uniform vec3 ink : source_color = vec3(0.02, 0.025, 0.06);

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

float view_depth(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).r;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -v.z / v.w;
}

void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	float d = view_depth(SCREEN_UV, INV_PROJECTION_MATRIX);
	float far_n = max(
		max(view_depth(SCREEN_UV + vec2(px.x, 0.0), INV_PROJECTION_MATRIX), view_depth(SCREEN_UV - vec2(px.x, 0.0), INV_PROJECTION_MATRIX)),
		max(view_depth(SCREEN_UV + vec2(0.0, px.y), INV_PROJECTION_MATRIX), view_depth(SCREEN_UV - vec2(0.0, px.y), INV_PROJECTION_MATRIX)));
	float edge = step(depth_gap, far_n - d);
	vec3 n = texture(normal_tex, SCREEN_UV).xyz * 2.0 - 1.0;
	vec3 n_up = texture(normal_tex, SCREEN_UV - vec2(0.0, px.y)).xyz * 2.0 - 1.0;
	float fold = step(0.5, 1.0 - dot(n, n_up)) * (1.0 - edge);
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	c = mix(c, ink, edge * strength);
	c = mix(c, c * 1.35 + vec3(0.02), fold * crease);
	ALBEDO = c;
}
