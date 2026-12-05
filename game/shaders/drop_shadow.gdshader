shader_type canvas_item;

// Ombre portée « de jour ».
// Appliqué sur le CanvasGroup qui contient toutes les silhouettes (créé par lighting.gd).
// Le CanvasGroup dessine d'abord toutes les silhouettes dans une image à part,
// puis ce shader repeint cette image en une seule couleur d'ombre.
// Avantage : quand deux ombres se chevauchent, elles ne deviennent PAS plus sombres.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec4 shadow_color : source_color = vec4(0.05, 0.05, 0.15, 0.45);
uniform float softness : hint_range(0.0, 3.0) = 1.0; // flou du bord, en pixels
uniform float strength : hint_range(0.0, 1.0) = 1.0;  // 0 = ombres cachées (la nuit)

float alpha_at(vec2 uv) {
	return textureLod(screen_texture, uv, 0.0).a;
}

void fragment() {
	// Petit flou : on moyenne le pixel avec ses 4 voisins
	vec2 px = SCREEN_PIXEL_SIZE * softness;
	float a = alpha_at(SCREEN_UV) * 4.0;
	a += alpha_at(SCREEN_UV + vec2(px.x, 0.0));
	a += alpha_at(SCREEN_UV - vec2(px.x, 0.0));
	a += alpha_at(SCREEN_UV + vec2(0.0, px.y));
	a += alpha_at(SCREEN_UV - vec2(0.0, px.y));
	a /= 8.0;

	COLOR = vec4(shadow_color.rgb, a * shadow_color.a * strength);
}
