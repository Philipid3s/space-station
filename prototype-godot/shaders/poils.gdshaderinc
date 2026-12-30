// Cheveux et poils, communs à la tête et aux mèches découpées pour qu'ils aient exactement la même teinte.
float hasard(vec2 p) {
	return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.5453);
}

float nuage(vec2 p) {
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hasard(p), hasard(p + vec2(1.0, 0.0)), f.x), mix(hasard(p + vec2(0.0, 1.0)), hasard(p + vec2(1.0)), f.x), f.y);
}

// « blancs » : part de cheveux blancs. Le blanc gagne par zones, et d'abord les brins clairs.
vec3 poil(vec3 couleur, float blancs, float meche, vec2 lieu) {
	// Un cheveu clair ne brûle pas l'image : les reflets s'écrasent.
	meche = meche < 0.4 ? meche : 0.4 + (meche - 0.4) * 0.4;
	float blanc = clamp(blancs * 1.7 - 0.45 * nuage(lieu * 16.0) + (meche - 0.4) * 0.5 * blancs - 0.12, 0.0, 1.0);
	return mix(couleur, vec3(0.56, 0.54, 0.51), blanc * step(0.01, blancs)) * meche * 2.5;
}
