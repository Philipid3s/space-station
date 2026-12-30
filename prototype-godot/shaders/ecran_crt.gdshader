// Verre d'un vieil écran : bombé, lignes de balayage, léger halo, grain et couleurs qui bavent.
shader_type spatial;
render_mode unshaded;

uniform sampler2D image : source_color, filter_linear;
uniform float allume = 1.0;
// Lignes de balayage sur la hauteur, et part de noir et blanc teinté par la lueur.
uniform float balayage = 200.0;
uniform float monochrome = 0.0;
uniform vec3 lueur : source_color = vec3(0.3, 1.0, 0.5);

// Ligne claire qui descend l'image de temps en temps. Tous les « bande_periode » secondes, elle passe ou
// non selon « bande_chance ». Chaque passage tire au sort son départ, sa force et sa durée, entre
// « bande_duree_min » et « bande_duree_max » secondes. « bande_phase » décale les écrans entre eux.
uniform float bande_force = 0.0;
uniform float bande_periode = 12.0;
uniform float bande_duree_min = 1.2;
uniform float bande_duree_max = 5.0;
uniform float bande_chance = 0.5;
uniform float bande_phase = 0.0;

float hasard(float graine) {
	return fract(sin(graine * 12.9898 + bande_phase * 78.233) * 43758.5453);
}

float bande(float y) {
	float temps = TIME / bande_periode + bande_phase;
	float tour = floor(temps);
	if (bande_force <= 0.0 || hasard(tour) > bande_chance) {
		return 0.0;
	}
	float duree = bande_duree_min * pow(bande_duree_max / bande_duree_min, hasard(tour + 0.31));
	float depart = hasard(tour + 0.57) * max(bande_periode - duree, 0.0);
	float avance = (fract(temps) * bande_periode - depart) / duree;
	if (avance < 0.0 || avance > 1.0) {
		return 0.0;
	}
	// Elle accélère et ralentit un peu en route.
	float elan = hasard(tour + 0.83) * 6.2832;
	avance += 0.07 * (sin(avance * 6.2832 + elan) - sin(elan));
	// Une traînée la suit au-dessus.
	float ecart = avance * 1.4 - y;
	float trace = ecart > 0.0 ? 0.45 * exp(-ecart * 9.0) + 0.55 * exp(-ecart * 90.0) : smoothstep(-0.008, 0.0, ecart);
	return bande_force * mix(0.6, 1.0, hasard(tour + 0.71)) * trace;
}

vec3 lire(vec2 p) {
	return texture(image, clamp(p, 0.0, 1.0)).rgb;
}

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	c *= 1.0 + 0.03 * c.yx * c.yx;
	vec2 p = c * 0.5 + 0.5;
	float ligne = bande(p.y);
	p.x += 0.015 * ligne;
	vec3 couleur = vec3(lire(p + vec2(0.0012, 0.0)).r, lire(p).g, lire(p - vec2(0.0012, 0.0)).b);
	vec3 halo = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float angle = float(i) * 0.7854;
		halo += lire(p + vec2(cos(angle), sin(angle)) * 0.007);
	}
	couleur += halo * 0.015;
	couleur = mix(couleur, dot(couleur, vec3(0.3, 0.6, 0.1)) * lueur, monochrome);
	couleur += lueur * ligne * (0.16 + 0.8 * dot(couleur, vec3(0.33)));
	couleur *= 0.88 + 0.12 * sin(p.y * 6.2832 * balayage);
	couleur *= 1.0 + 0.025 * sin(TIME * 47.0);
	float grain = fract(sin(dot(floor(p * 400.0) + floor(TIME * 20.0), vec2(12.9898, 78.233))) * 43758.5453);
	couleur += lueur * (0.012 * grain + 0.03 * pow(max(abs(c.x), abs(c.y)), 6.0));
	float coin = length(max(abs(c) - vec2(0.92), 0.0));
	ALBEDO = couleur * (1.0 - smoothstep(0.06, 0.08, coin)) * allume * 1.25;
}
