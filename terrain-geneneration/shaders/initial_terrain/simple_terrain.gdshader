shader_type spatial;

float circle_radius(vec2 uv) {
	return pow(uv.x - 0.5, 2) + pow(uv.y-0.5, 2);
}

void vertex() {
	VERTEX = vec3(VERTEX.x, circle_radius(UV), VERTEX.z);
}

void fragment() {
	ALBEDO = vec3(circle_radius(UV));
	ALPHA = 1.0;
}

//void light() {
//	// Called for every pixel for every light affecting the material.
//	// Uncomment to replace the default light processing function with this one.
//}
