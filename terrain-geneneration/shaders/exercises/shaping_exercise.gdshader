shader_type canvas_item;

float draw_circle(vec2 uv, vec2 center, float radius) {
	return step(distance(uv, center), radius);
}

float draw_rect(vec2 uv, vec2 top_left, vec2 dims) {
	return step(top_left.x + dims.x, uv.x)
	           + step(uv.x, top_left.x)
	           + step(top_left.y + dims.y, uv.y)
			   + step(uv.y, top_left.y);
}

void fragment() {
	float c = draw_circle(UV, vec2(0.5, 0.5), 0.25);
	vec2 uv_grid = fract(UV*4.0);
	// Line art
	c = draw_rect(uv_grid, vec2(0.45, 0.05), vec2(0.1, 0.9))
	  * draw_rect(uv_grid, vec2(0.05, 0.05), vec2(0.1, 0.25))
	  * draw_rect(uv_grid, vec2(0.05, 0.7), vec2(0.1, 0.25))
	  * draw_rect(uv_grid, vec2(0.85, 0.05), vec2(0.1, 0.25))
	  * draw_rect(uv_grid, vec2(0.85, 0.7), vec2(0.1, 0.25))
	  * draw_rect(uv_grid, vec2(0.25, 0.45), vec2(0.5, 0.1));
	COLOR = vec4(vec3(c), 1.0);
}

//void light() {
//	// Called for every pixel for every light affecting the CanvasItem.
//	// Uncomment to replace the default light processing function with this one.
//}
