shader_type canvas_item;
// Final screen pass over the upscaled 3D image: vignette, a little split-tone and an
// optional red pulse / aberration for hits and the domain. Pixel grid is untouched.
uniform float vignette = 0.42;
uniform vec3 shadow_tone : source_color = vec3(0.05, 0.07, 0.16);
uniform vec3 light_tone : source_color = vec3(1.0, 0.97, 0.94);
uniform float danger = 0.0;
uniform float aberration = 0.0;
uniform float flash = 0.0;

void fragment() {
	vec2 uv = UV;
	vec3 c;
	if (aberration > 0.0) {
		vec2 dir = (uv - 0.5) * aberration * 0.012;
		c = vec3(texture(TEXTURE, uv + dir).r, texture(TEXTURE, uv).g, texture(TEXTURE, uv - dir).b);
	} else {
		c = texture(TEXTURE, uv).rgb;
	}
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c + shadow_tone * (1.0 - l) * 0.35, c * light_tone, l);
	vec2 d = (uv - 0.5) * vec2(1.0, 0.78);
	float v = smoothstep(0.75, 0.18, length(d));
	c *= mix(1.0 - vignette, 1.0, v);
	c = mix(c, c * vec3(1.35, 0.55, 0.6) + vec3(0.06, 0.0, 0.01), danger * (1.0 - v) * 0.9);
	c += vec3(flash);
	COLOR = vec4(c, 1.0);
}
