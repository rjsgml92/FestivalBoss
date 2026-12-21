shader_type spatial;
// The 2D hazard layer, re-rendered into a texture and laid on the 3D floor. Its colors
// are pushed above 1.0 so the glow pass blooms warnings the way lit decals would.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D overlay : source_color, filter_nearest;
uniform float glow = 1.6;

void fragment() {
	vec4 c = texture(overlay, UV);
	ALBEDO = c.rgb * glow;
	ALPHA = c.a;
}
