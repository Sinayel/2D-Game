shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform vec2 center = vec2(0.5, 0.5);
uniform float inner_radius : hint_range(0.0, 1.0) = 0.35;
uniform float outer_radius : hint_range(0.0, 1.5) = 1.0;
uniform float blur_strength : hint_range(0.0, 3.0) = 0.4;
uniform float darkness : hint_range(0.0, 1.0) = 0.0;

uniform float oval : hint_range(0.5, 2.0) = 1.3;            // > 1 : plus large que haut
uniform float flicker_speed : hint_range(0.0, 10.0) = 3.0;  // vitesse de la flamme
uniform float flicker_amount : hint_range(0.0, 0.1) = 0.02; // la zone qui « respire »
uniform float wobble_amount : hint_range(0.0, 0.1) = 0.015; // le bord qui ondule

void fragment() {
	vec2 centered = SCREEN_UV - center;
	centered.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	centered.y *= oval; // écrase la forme → ovale

	float dist = length(centered);

	// flamme : la taille de la zone nette varie dans le temps
	float t = TIME * flicker_speed;
	float flicker = sin(t) * 0.5 + sin(t * 2.3 + 1.7) * 0.3 + sin(t * 5.1 + 0.4) * 0.2;

	// le bord ondule selon l'angle autour du perso
	float angle = atan(centered.y, centered.x);
	float wobble = sin(angle * 3.0 + t * 0.8) * 0.6 + sin(angle * 5.0 - t * 1.3) * 0.4;

	dist += flicker * flicker_amount + wobble * wobble_amount;

	float mask = smoothstep(inner_radius, outer_radius, dist);

	vec3 col = vec3(0.0);
	float total = 0.0;
	for (int x = -3; x <= 3; x++) {
		for (int y = -3; y <= 3; y++) {
			float w = exp(-float(x * x + y * y) / 4.5);
			vec2 offset = vec2(float(x), float(y)) * SCREEN_PIXEL_SIZE * blur_strength * mask;
			col += texture(screen_texture, SCREEN_UV + offset).rgb * w;
			total += w;
		}
	}
	col /= total;
	col *= 1.0 - darkness * mask;
	COLOR = vec4(col, 1.0);
}