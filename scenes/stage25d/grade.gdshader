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

void fragment() {
	// Sharp-bilinear upscale: flat texels, one blended screen pixel on each texel edge, so
	// the pixel grid stays even at any zoom and smooth while the camera slides.
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 p = UV * size;
	vec2 cell = floor(p);
	vec2 inside = clamp((p - cell - 0.5) * px_per_texel, -0.5, 0.5) + 0.5;
	vec3 c = texture(TEXTURE, (cell + inside) / size).rgb;
	vec2 uv = SCREEN_UV;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c + shadow_tone * (1.0 - l) * 0.35, c * light_tone, l);
	vec2 d = (uv - 0.5) * vec2(1.0, 0.78);
	float v = smoothstep(0.75, 0.18, length(d));
	c *= mix(1.0 - vignette, 1.0, v);
	c = mix(c, c * vec3(1.35, 0.55, 0.6) + vec3(0.06, 0.0, 0.01), danger * (1.0 - v) * 0.9);
	c += vec3(flash);
	c = mix(c, vec3(1.0), cut);
	COLOR = vec4(c, 1.0);
}
