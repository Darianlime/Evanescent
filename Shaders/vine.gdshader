shader_type canvas_item;

uniform float speed = 1.0;

void fragment() {
	vec2 path_uv = vec2(UV.x - TIME * speed, UV.y);
	COLOR = texture(TEXTURE, path_uv);
}

//void light() {
//	// Called for every pixel for every light affecting the CanvasItem.
//	// Uncomment to replace the default light processing function with this one.
//}
