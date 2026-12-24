shader_type spatial;
// The light on places: the figures' two flat steps, with the sun's real
// shadows, lamps' pools of light, each act's own ground color, and haze that
// takes far things into the sky.
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
uniform sampler2D albedo_tex : source_color, filter_nearest;
uniform bool vertex_color = false;
uniform float glow = 0.0;
uniform bool glow_only = false;
uniform vec3 shade_color : source_color = vec3(0.30, 0.22, 0.55);
uniform float shade_mix = 0.34;
uniform float shade_dark = 0.74;
uniform vec3 sun_color : source_color = vec3(1.0, 0.92, 0.72);
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 grass : source_color = vec3(1.0);
uniform float grass_mix = 0.0;
uniform vec3 stone : source_color = vec3(1.0);
uniform float stone_mix = 0.0;
uniform vec3 haze_color : source_color = vec3(0.75, 0.94, 0.89);
uniform float haze_from = 30.0;
uniform float haze_to = 120.0;
uniform float haze_most = 0.85;
varying vec3 own;
varying float haze;
void fragment() {
	vec3 c = vertex_color ? COLOR.rgb : texture(albedo_tex, UV).rgb;
	// The kits' greens become the act's own.
	float green = smoothstep(0.02, 0.12, c.g - max(c.r, c.b)) * grass_mix;
	c = mix(c, grass * (0.45 + 1.1 * dot(c, vec3(0.3, 0.59, 0.11))), green);
	// And their grey stone its marble.
	float most = max(c.r, max(c.g, c.b));
	float grey = 1.0 - smoothstep(0.16, 0.34, (most - min(c.r, min(c.g, c.b))) / max(most, 0.001));
	c = mix(c, stone * (0.10 + 1.25 * sqrt(dot(c, vec3(0.3, 0.59, 0.11)))), grey * stone_mix * step(green, 0.5));
	c *= mix(tint, vec3(1.0), glow);
	own = c;
	haze = clamp((length(VERTEX) - haze_from) / (haze_to - haze_from), 0.0, 1.0) * haze_most;
	if (glow_only) {
		own = vec3(0.0);
		ALBEDO = vec3(0.0);
		EMISSION = glow > 0.5 ? c * (1.0 - haze) : vec3(0.0);
	} else {
		ALBEDO = vec3(1.0);
		vec3 shade = mix(c * shade_dark, shade_color * 0.6, shade_mix);
		EMISSION = mix(mix(shade, c * 1.05, glow), haze_color, haze);
	}
}
void light() {
	if (!glow_only && glow < 0.5) {
		float d = dot(NORMAL, LIGHT);
		if (LIGHT_IS_DIRECTIONAL) {
			float lit = smoothstep(-0.02, 0.06, d) * smoothstep(0.35, 0.65, ATTENUATION);
			vec3 shade = mix(own * shade_dark, shade_color * 0.6, shade_mix);
			vec3 bright = own * mix(vec3(1.0), sun_color, 0.45) * 1.04;
			bright += own * sun_color * 0.16 * smoothstep(0.80, 0.90, d);
			DIFFUSE_LIGHT += (bright - shade) * lit * (1.0 - haze);
		} else {
			float pool = smoothstep(0.02, 0.05, ATTENUATION) * 0.45 + smoothstep(0.12, 0.18, ATTENUATION) * 0.55;
			DIFFUSE_LIGHT += own * LIGHT_COLOR / 3.14159 * pool * (0.55 + 0.45 * smoothstep(-0.1, 0.1, d)) * (1.0 - haze);
		}
	}
}
