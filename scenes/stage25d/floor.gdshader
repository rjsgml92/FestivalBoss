shader_type spatial;
render_mode diffuse_toon, specular_toon;
// Lab vinyl tiles: two tones, darker grout, glossy enough to mirror monitor and beam light.
// Phase 2 swaps tile by tile to the white AI floor with glowing circuit traces and the
// </> sigil ring, using the same global wipe as room.gdshader.
uniform vec3 tile_a : source_color = vec3(0.30, 0.31, 0.35);
uniform vec3 tile_b : source_color = vec3(0.265, 0.275, 0.315);
uniform vec3 grout : source_color = vec3(0.12, 0.13, 0.17);
uniform vec3 ai_a : source_color = vec3(0.80, 0.86, 0.94);
uniform vec3 ai_b : source_color = vec3(0.74, 0.81, 0.91);
uniform vec3 ai_grout : source_color = vec3(0.56, 0.66, 0.80);
uniform vec3 trace : source_color = vec3(0.35, 0.85, 1.0);
uniform vec3 sigil_center = vec3(0.0, 0.0, 0.0);
uniform float tile_size = 0.72;
uniform float wet = 0.0;
uniform float time_s = 0.0;
// Screen squeeze of floor depth (view_25d.gd FLOOR): tiles are square in the room.
uniform float floor_squash = 1.0;
// The fight floor: slightly lighter tiles inside, a thin trim line and corner marks on its edge.
uniform vec2 arena_min = vec2(-8.3, -3.64);
uniform vec2 arena_max = vec2(8.3, 3.88);
global uniform float ai_wipe;
global uniform vec3 ai_origin;
varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 room = vec2(wpos.x, wpos.z / floor_squash);
	vec2 g = room / tile_size;
	vec2 id = floor(g);
	vec2 f = fract(g);
	float h = hash(id);
	float checker = step(0.5, mod(id.x + id.y, 2.0));
	float edge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	float gr = 1.0 - smoothstep(0.0, 0.035, edge);
	vec3 night = mix(mix(tile_a, tile_b, checker) * (0.9 + 0.2 * h), grout, gr);
	vec2 inside_d = min(room - arena_min, arena_max - room);
	float inside = step(0.0, min(inside_d.x, inside_d.y));
	night *= mix(0.78, 1.0, inside);
	float edge_d = abs(min(inside_d.x, inside_d.y));
	float trim = (1.0 - step(0.035, edge_d)) * step(-0.035, min(inside_d.x, inside_d.y));
	vec2 corner = min(abs(room - arena_min), abs(room - arena_max));
	float mark = (1.0 - step(0.04, min(corner.x, corner.y))) * step(max(corner.x, corner.y), 0.32);
	night = mix(night, vec3(0.42, 0.5, 0.66), max(trim * 0.55, mark * 0.8));
	vec3 ai = mix(mix(ai_a, ai_b, checker) * (0.96 + 0.06 * h), ai_grout, gr);
	// Wipe in whole tiles, with a finer pixel jitter on the front.
	vec2 sub = floor(room / 0.18);
	float n = hash(sub) * 0.5 + h * 0.5;
	vec2 d = (wpos.xz - ai_origin.xz) * vec2(1.0, 0.8);
	float w = ai_wipe * 30.0 - length(d) - n * 0.7;
	float on = max(step(0.0, w), step(0.999, ai_wipe));
	vec3 glow = vec3(0.0);
	if (on > 0.5) {
		// Circuit traces: some grout lines carry a pulse; a few tiles hold a node.
		float lane_x = step(0.72, hash(vec2(id.x, 3.0))) * (1.0 - smoothstep(0.0, 0.03, f.x));
		float lane_y = step(0.75, hash(vec2(5.0, id.y))) * (1.0 - smoothstep(0.0, 0.03, f.y));
		float pulse = 0.55 + 0.45 * sin(time_s * 3.0 - (room.x + room.y) * 1.7);
		float node = step(0.86, h) * (1.0 - step(0.09, length(f - 0.5)));
		vec2 c = room - vec2(sigil_center.x, sigil_center.z);
		float r = length(c);
		float ring = (1.0 - step(0.035, abs(r - 2.3))) + (1.0 - step(0.022, abs(r - 2.62)))
			+ (1.0 - step(0.018, abs(r - 1.2))) * step(0.0, sin(atan(c.y, c.x) * 12.0 + time_s));
		glow = trace * (max(lane_x, lane_y) * pulse * 2.4 + node * 3.0 + ring * 2.2);
	}
	ALBEDO = mix(night, ai, on);
	float seam = on * (1.0 - step(0.25, w)) * step(0.001, ai_wipe) * step(ai_wipe, 0.999);
	EMISSION = glow + vec3(1.0, 0.1, 0.25) * 3.5 * seam;
	ROUGHNESS = mix(mix(0.18, 0.42, h) + gr * 0.4 - wet * 0.1, 0.12 + gr * 0.3, on);
	SPECULAR = mix(0.55, 0.7, on);
}
