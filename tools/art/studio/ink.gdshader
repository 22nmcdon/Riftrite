shader_type spatial;
// The ink outline: the mesh's back faces pushed out along its smoothed normals.
render_mode unshaded, cull_front;
uniform float width = 0.021;
uniform vec3 ink : source_color = vec3(0.102, 0.063, 0.141);
void vertex() { VERTEX += normalize(NORMAL) * width; }
void fragment() { ALBEDO = ink; }
