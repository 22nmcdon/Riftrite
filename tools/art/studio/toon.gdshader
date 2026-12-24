shader_type spatial;
// The style guide's light (docs/plans/art/art-style-guide.md, section 2): a
// two-step cel shade, gold from the top left, the shadow a flat violet.
render_mode unshaded, cull_disabled;
uniform sampler2D albedo_tex : source_color, filter_nearest;
uniform bool vertex_color = false;
uniform float glow = 0.0;
uniform vec3 light_dir = vec3(-0.62, 0.70, 0.42);
varying vec3 wn;
void vertex() { wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec3 c = vertex_color ? COLOR.rgb : texture(albedo_tex, UV).rgb;
	vec3 n = normalize(wn);
	float d = dot(n, normalize(light_dir));
	float lit = smoothstep(-0.10, 0.0, d);
	vec3 shade = mix(c * 0.78, vec3(0.16, 0.10, 0.36), 0.38);
	vec3 col = mix(shade, c, lit);
	float hi = smoothstep(0.80, 0.90, d);
	col = mix(col, min(vec3(1.0), c * 1.10 + vec3(0.12, 0.085, 0.01)), hi * 0.75);
	ALBEDO = mix(col, c * 1.08, glow);
}
