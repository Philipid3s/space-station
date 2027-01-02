// Tenue et mains d'un personnage, teintées. Les images viennent de tools/personnages/tenues.py.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D couleur : filter_linear_mipmap_anisotropic;
// Rouge, la peau ; vert, le haut ; bleu, le bas.
uniform sampler2D masque : filter_linear_mipmap, hint_default_black;
uniform sampler2D relief : filter_linear_mipmap_anisotropic;
uniform vec3 teint = vec3(0.80, 0.60, 0.48);
uniform vec3 couleur_haut = vec3(0.35);
uniform vec3 couleur_bas = vec3(0.25);
// Mains de travailleur, de 0 à 1 : peau rougie, grain fin, un peu de cambouis.
uniform float travail = 0.0;

float hasard(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float nuage(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hasard(i), hasard(i + vec2(1.0, 0.0)), f.x), mix(hasard(i + vec2(0.0, 1.0)), hasard(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec3 base = texture(couleur, UV).rgb;
	vec3 m = texture(masque, UV).rgb;
	vec3 creux = texture(relief, UV).rgb;
	vec3 c = base;
	c = mix(c, base * 2.0 * couleur_haut, m.g);
	c = mix(c, base * 2.0 * couleur_bas, m.b);
	c = mix(c, base * 2.0 * teint, m.r);
	vec2 n = creux.rg * 2.0 - 1.0;
	float main = m.r * travail;
	float gras = 0.0;
	if (main > 0.01) {
		// Le relief d'origine creuse trop les sillons entre les tendons, vus de si près : on l'adoucit, et on ajoute
		// le grain fin de la peau.
		float e = 0.0006;
		float h = nuage(UV * 900.0);
		n = n * mix(1.0, 0.38, main) + vec2(h - nuage((UV + vec2(e, 0.0)) * 900.0), h - nuage((UV + vec2(0.0, e)) * 900.0)) * 0.10 * main;
		// Peau rosée, plus rouge par endroits, et un peu de cambouis.
		c *= mix(vec3(1.0), mix(vec3(1.0, 0.90, 0.86), vec3(0.98, 0.78, 0.73), nuage(UV * 38.0)), main);
		float tache = nuage(UV * 90.0) * 0.6 + nuage(UV * 260.0) * 0.4;
		gras = smoothstep(0.62, 0.90, tache) * main;
		c = mix(c, vec3(0.24, 0.19, 0.16), gras * 0.35);
	}
	NORMAL_MAP = vec3(n * 0.5 + 0.5, sqrt(clamp(1.0 - dot(n, n), 0.0, 1.0)) * 0.5 + 0.5);
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = mix(max(creux.b, 0.4), mix(0.62, 0.48, gras), m.r);
	SPECULAR = 0.35;
}
