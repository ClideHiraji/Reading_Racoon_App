shader_type canvas_item;
// Moving river water: light wave strokes that drift along, on top of the river drawn in the scene's ground layer.
// `scroll` follows the scene (so the waves stay on the water as Racoon walks); TIME makes them drift on their own.
// Debug by hand: set line_color alpha to 1.0 in the inspector to see the strokes clearly.

uniform float scroll = 0.0;
uniform vec2 px_size = vec2(1280.0, 130.0);
uniform vec4 line_color : source_color = vec4(0.80, 0.95, 0.97, 0.65);

void fragment() {
	vec2 p = UV * px_size;
	float x = p.x + scroll + TIME * 18.0;
	float a = 0.0;
	for (int r = 0; r < 4; r++) {
		float fr = float(r);
		float y = px_size.y * (0.2 + 0.2 * fr) + 3.0 * sin(x * 0.045 + fr * 1.7);
		float on = step(0.35, sin(x * 0.012 + fr * 2.3 + fr * TIME * 0.05));
		a = max(a, on * (1.0 - smoothstep(1.5, 3.0, abs(p.y - y))));
	}
	COLOR = vec4(line_color.rgb, line_color.a * a);
}
