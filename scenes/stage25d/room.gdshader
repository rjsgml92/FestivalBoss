shader_type spatial;
render_mode diffuse_toon, specular_toon;
// Room surfaces with two palettes: the night lab and the white AI room of phase 2.
// The switch spreads from the teacher in hard pixel steps (global ai_wipe / ai_origin),
// climbing walls a little later than the floor, with a red seam on the front.
uniform vec3 night_color : source_color = vec3(0.2);
uniform vec3 ai_color : source_color = vec3(0.9);
uniform float roughness = 0.8;
global uniform float ai_wipe;
global uniform vec3 ai_origin;
varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 cell = floor(wpos / 0.16);
	float n = hash(cell.xz + cell.y * 17.0);
	vec2 d = (wpos.xz - ai_origin.xz) * vec2(1.0, 0.8);
	float w = ai_wipe * 30.0 - length(d) - wpos.y * 0.9 - n * 0.7;
	float on = max(step(0.0, w), step(0.999, ai_wipe));
	ALBEDO = mix(night_color, ai_color, on);
	ROUGHNESS = roughness;
	float seam = on * (1.0 - step(0.22, w)) * step(0.001, ai_wipe) * step(ai_wipe, 0.999);
	EMISSION = vec3(1.0, 0.1, 0.25) * 3.0 * seam;
}
