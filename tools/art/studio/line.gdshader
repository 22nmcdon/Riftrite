shader_type spatial;
// Places' ink line: as wide on the screen near as far, thinning into haze.
render_mode unshaded, cull_front, shadows_disabled;
uniform float width = 0.0011;
uniform vec3 ink : source_color = vec3(0.102, 0.063, 0.141);
uniform vec3 haze_color : source_color = vec3(0.75, 0.94, 0.89);
uniform float haze_from = 30.0;
uniform float haze_to = 120.0;
uniform float haze_most = 0.85;
uniform bool glow_only = false;
void vertex() {
	vec4 at = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 out_from = normalize((MODELVIEW_MATRIX * vec4(normalize(NORMAL), 0.0)).xyz);
	float away = length(at.xyz);
	at.xyz += out_from * width * away;
	POSITION = PROJECTION_MATRIX * at;
	VERTEX = at.xyz;
}
void fragment() {
	float haze = clamp((length(VERTEX) - haze_from) / (haze_to - haze_from), 0.0, 1.0) * haze_most;
	ALBEDO = glow_only ? vec3(0.0) : mix(ink, haze_color, min(haze * 1.15, 1.0));
}
