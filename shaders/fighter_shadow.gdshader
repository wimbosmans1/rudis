shader_type canvas_item;
render_mode unshaded;

// Job 92: flattened current-frame shadow. Sunlight comes from the upper left,
// so every shadow falls toward world +x regardless of fighter facing.
// All visual values are ASSUMED.
uniform float facing = 1.0;
uniform vec2 body_scale = vec2(1.0, 1.0);
uniform float lean = 0.0;
uniform vec2 shadow_projection = vec2(0.62, 0.105);
varying float shadow_height;

void vertex() {
	vec2 p = VERTEX * body_scale;
	float c = cos(lean);
	float s = sin(lean);
	p = vec2(c * p.x - s * p.y, s * p.x + c * p.y);
	float h = max(0.0, -p.y);
	shadow_height = h;
	VERTEX = vec2(p.x + facing * shadow_projection.x * h, -shadow_projection.y * h);
}

void fragment() {
	float a = texture(TEXTURE, UV).a;
	float opacity = shadow_height < 55.0 ? 0.52 : 0.38;
	COLOR = vec4(vec3(83.0, 55.0, 31.0) / 255.0, a < 0.5 ? 0.0 : opacity);
}
