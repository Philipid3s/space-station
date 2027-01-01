// Tube rond du radar d'approche, comme un vrai écran cathodique : un verre bombé qui reflète la pièce, un phosphore vert
// qui garde la trace du faisceau, des lignes de balayage, un halo et un peu de souffle. Réglé par RadarVue.
shader_type spatial;
render_mode specular_schlick_ggx;

uniform vec3 lueur : source_color = vec3(0.30, 1.0, 0.42);
uniform float force = 0.0;
uniform float angle = 0.0;
// Vaisseau : place dans l'écran, de -1 à 1, et éclat.
uniform vec2 echo = vec2(0.0);
uniform float eclat = 0.0;
// Rayon du verre, en mètres, et nombre de lignes de balayage.
uniform float rayon = 0.1665;
uniform float lignes = 150.0;

varying vec2 place;

void vertex() {
	place = VERTEX.xy / rayon;
}

float hasard(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// Un trait de lumière et le halo que le phosphore étale autour.
float trait(float d, float fin) {
	return exp(-pow(d / fin, 2.0)) + 0.16 * exp(-abs(d) / (fin * 5.0));
}

void fragment() {
	// Le bombé du tube tasse l'image vers le bord.
	vec2 p = place * vec2(1.0, -1.0) * (1.0 + 0.05 * dot(place, place));
	float r = length(p);
	float dedans = 1.0 - smoothstep(0.93, 0.97, r);
	float a = atan(p.y, p.x);
	// Secousse du balayage, à peine visible.
	p.x += 0.0025 * sin(p.y * 40.0 + TIME * 9.0);

	float dessin = 0.0;
	for (int i = 1; i <= 3; i++) {
		dessin += trait(r - float(i) * 0.3, 0.0055) * 0.30;
	}
	dessin += (trait(p.x, 0.0045) + trait(p.y, 0.0045)) * 0.20;
	// Graduations du dernier cercle.
	float cran = abs(fract(a / TAU * 36.0) - 0.5) * 2.0;
	dessin += smoothstep(0.90, 0.97, cran) * step(0.86, r) * step(r, 0.90) * 0.35;

	// Le faisceau, puis le phosphore qui s'éteint derrière lui : vite d'abord, longtemps ensuite.
	float retard = mod(angle - a, TAU) / TAU;
	float trace = 0.42 * exp(-retard * 9.0) + 0.16 * exp(-retard * 2.6);
	float fil = exp(-retard * 260.0) + exp(-(1.0 - retard) * 420.0);
	// Le faisceau réveille de la friture, qui s'efface avec lui.
	float neige = step(0.975, hasard(floor(p * 62.0))) * hasard(floor(p * 62.0) + 3.7);
	float image = dessin * (0.55 + 1.3 * trace) + trace * 0.55 + fil * 0.75 + neige * trace * 0.8;

	float vu = mod(angle - atan(echo.y, echo.x), TAU) / TAU;
	float d = length((p - echo) * vec2(1.0, 1.35));
	float point = (exp(-pow(d / 0.040, 2.0)) + 0.30 * exp(-d / 0.075)) * eclat * (0.30 + 2.0 * exp(-vu * 3.2));

	// Lignes de balayage, grain, léger battement, et le coeur du tube plus clair que son bord.
	float balayage = 0.74 + 0.26 * sin(p.y * 3.14159 * lignes);
	float grain = 0.92 + 0.16 * hasard(floor(p * 210.0) + floor(TIME * 24.0));
	float battement = 1.0 + 0.025 * sin(TIME * 43.0) + 0.02 * sin(TIME * 7.3);
	float fond = 0.060 * (1.0 - 0.55 * r * r);
	vec3 couleur = lueur * (image + fond) + mix(lueur, vec3(1.0), 0.55) * point + vec3(0.7, 1.0, 0.8) * pow(fil, 2.0) * 0.18;
	couleur *= balayage * grain * battement * dedans * (1.0 - 0.45 * pow(r, 4.0));

	// Éteint, c'est du verre gris vert ; allumé, la même vitre reflète toujours les néons.
	ALBEDO = mix(vec3(0.020, 0.030, 0.024), vec3(0.006), step(0.97, r));
	EMISSION = couleur * 1.5 * force;
	ROUGHNESS = 0.10;
	SPECULAR = 0.55;
	METALLIC = 0.0;
}
