shader_type canvas_item;
// Final screen pass over the upscaled 3D image: vignette, a little split-tone, a red pulse
// for hits and white flashes. No sampling offsets, so the pixel grid is untouched.
uniform float vignette = 0.42;
uniform vec3 shadow_tone : source_color = vec3(0.05, 0.07, 0.16);
uniform vec3 light_tone : source_color = vec3(1.0, 0.97, 0.94);
uniform float danger = 0.0;
uniform float flash = 0.0;
uniform float cut = 0.0;
uniform float px_per_texel = 3.0;
// The wild booth mode: deeper blacks, richer color, warm edges.
uniform float wild = 0.0;
// The last question: the white room sinks into violet dusk, while saturated warnings stay lit.
uniform float storm = 0.0;

void fragment() {
	// Sharp-bilinear upscale: every screen pixel inside a texel samples that texel's centre;
	// only the last screen pixel before a texel edge blends, and only when the scale is not
	// a whole number. At whole scales the picture is exactly nearest-neighbour.
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 p = UV * size;
	vec2 cell = floor(p);
	vec2 from_center = p - cell - 0.5;
	float flat_reach = 0.5 - 0.5 / max(px_per_texel, 1.0);
	vec2 edge = (from_center - clamp(from_center, -flat_reach, flat_reach)) * px_per_texel;
	vec3 c = texture(TEXTURE, (cell + 0.5 + edge) / size).rgb;
	vec2 uv = SCREEN_UV;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c + shadow_tone * (1.0 - l) * 0.35, c * light_tone, l);
	vec2 d = (uv - 0.5) * vec2(1.0, 0.78);
	float v = smoothstep(0.75, 0.18, length(d));
	c *= mix(1.0 - vignette, 1.0, v);
	c = mix(c, c * vec3(1.35, 0.55, 0.6) + vec3(0.06, 0.0, 0.01), danger * (1.0 - v) * 0.9);
	float grey = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 rich = mix(vec3(grey), c, 1.4);
	rich = mix(rich, rich * rich * 1.55, 0.35);
	rich += vec3(0.16, 0.0, 0.07) * (1.0 - v);
	c = mix(c, max(rich, vec3(0.0)), wild);
	float top = max(c.r, max(c.g, c.b));
	float low = min(c.r, min(c.g, c.b));
	float pale = 1.0 - smoothstep(0.25, 0.65, (top - low) / max(top, 0.001));
	pale *= 1.0 - smoothstep(0.80, 0.96, top); // the white heart of a beam still burns
	c *= mix(vec3(1.0), vec3(0.46, 0.34, 0.62), storm * pale);
	c += vec3(flash);
	c = mix(c, vec3(1.0), cut);
	COLOR = vec4(c, 1.0);
}
