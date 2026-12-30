// Vue d'un joueur qui manque d'air : floue, dédoublée, et sombre sur les bords.
shader_type canvas_item;

uniform sampler2D ecran : hint_screen_texture, filter_linear_mipmap, repeat_disable;
// 0 : vue normale, 1 : au plus fort.
uniform float force = 0.0;
// Rayon du flou et écart des deux images, en part de la hauteur de l'écran.
uniform float flou = 0.007;
uniform float dedoublement = 0.011;

vec3 lire(vec2 p, vec2 rayon, float niveau) {
	vec3 somme = textureLod(ecran, p, niveau).rgb;
	for (int i = 0; i < 12; i++) {
		float angle = float(i) * 2.4;
		somme += textureLod(ecran, p + vec2(cos(angle), sin(angle)) * rayon * sqrt(float(i + 1) / 12.0), niveau).rgb;
	}
	return somme / 13.0;
}

void fragment() {
	vec2 forme = vec2(SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y, 1.0);
	// Le trouble va et vient, sans jamais disparaître.
	float vague = force * (0.7 + 0.3 * sin(TIME * 1.3));
	vec2 ecart = vec2(sin(TIME * 0.9), 0.4 * cos(TIME * 0.7)) * forme * dedoublement * vague;
	vec2 rayon = forme * flou * vague;
	vec3 couleur = mix(lire(SCREEN_UV - ecart, rayon, vague), lire(SCREEN_UV + ecart, rayon, vague), 0.5);
	float bord = length((SCREEN_UV - 0.5) * 1.5);
	COLOR = vec4(couleur * (1.0 - 0.75 * force * smoothstep(0.35, 1.0, bord)), 1.0);
}
