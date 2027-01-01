shader_type spatial;
render_mode cull_disabled;
void vertex() {
	float bend=VERTEX.y*VERTEX.y;
	VERTEX.x += sin(TIME*1.65+MODEL_MATRIX[3].x*.5+MODEL_MATRIX[3].z*.3)*bend*.8;
	VERTEX.z += cos(TIME*1.2+MODEL_MATRIX[3].z*.7)*bend*.5;
}
void fragment() {
	ALBEDO=vec3(.23,.36,.13);
	ROUGHNESS=.95;
	BACKLIGHT=vec3(.11,.18,.045);
}
