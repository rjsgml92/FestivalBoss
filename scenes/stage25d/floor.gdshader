shader_type spatial;
// Lab vinyl tiles: two tones, darker grout, glossy enough to mirror monitor and beam light.
uniform vec3 tile_a : source_color = vec3(0.155, 0.185, 0.255);
uniform vec3 tile_b : source_color = vec3(0.13, 0.16, 0.225);
uniform vec3 grout : source_color = vec3(0.06, 0.07, 0.11);
uniform float tile_size = 0.6;
uniform float wet = 0.0;
varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 g = wpos.xz / tile_size;
	vec2 id = floor(g);
	vec2 f = fract(g);
	float h = hash(id);
	vec3 col = mix(tile_a, tile_b, step(0.5, mod(id.x + id.y, 2.0)));
	col *= 0.9 + 0.2 * h;
	float edge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	float gr = 1.0 - smoothstep(0.0, 0.035, edge);
	col = mix(col, grout, gr);
	ALBEDO = col;
	ROUGHNESS = mix(0.18, 0.42, h) + gr * 0.4 - wet * 0.1;
	SPECULAR = 0.55;
}
