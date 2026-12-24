shader_type spatial;
// Camera-facing character card. The card leans back with the camera so pixel art keeps
// its proportions; tint and rim let scene lights (beam, monitors, domain) color the sprite.
// Drawn without depth test so the part of the card below the feet is never cut by the floor.
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D card : source_color, filter_nearest;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 rim : source_color = vec3(0.0);
uniform float rim_strength = 0.0;
uniform vec2 rim_dir = vec2(0.0, -1.0);
// Below 1 while the teacher stands in front of the student.
uniform float fade = 1.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec4 c = texture(card, UV);
	// The 2D canvas was drawn onto a transparent target, so its color is premultiplied.
	vec3 straight = c.a > 0.001 ? c.rgb / c.a : vec3(0.0);
	vec2 px = 1.0 / vec2(textureSize(card, 0));
	float edge = c.a * (1.0 - texture(card, UV + rim_dir * px).a);
	edge = max(edge, c.a * (1.0 - texture(card, UV + rim_dir * px * 2.0).a) * 0.5);
	ALBEDO = straight * tint + rim * rim_strength * edge;
	ALPHA = c.a * fade;
}
