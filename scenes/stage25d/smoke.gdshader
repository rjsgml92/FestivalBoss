shader_type spatial;
// Soft dark puff for after-smoke and dust; round, dithered edge so it stays pixel-like.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float bayer = fract(dot(floor(FRAGCOORD.xy), vec2(0.5, 0.25)) + 0.125);
	float a = COLOR.a * step(bayer * 0.6 + 0.2, 1.0 - d);
	ALBEDO = COLOR.rgb;
	ALPHA = a;
}
