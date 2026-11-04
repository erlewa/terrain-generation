shader_type canvas_item;

void vertex() {
	
}

float random(vec2 uv) {
    return fract(sin(dot(uv.xy, vec2(12.9898, 78.233))) * 43758.5453123);
}


void fragment() {
	vec2 scaled_uv = UV * 3.0;
	vec2 uv_grid = fract(scaled_uv);
	vec2 grid_id = floor(scaled_uv);
	float height = smoothstep(1.0-distance(uv_grid, vec2(0.5, 0.5)), 0.0, 0.35)
		+ smoothstep(1.0-distance(fract(UV*2.0), vec2(0.5, 0.5)), 0.0, 0.35);
	
	COLOR = vec4(height, height, height, 1.0);
}

//void light() {
//	// Called for every pixel for every light affecting the material.
//	// Uncomment to replace the default light processing function with this one.
//}
