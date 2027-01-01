// Saleté posée sur un sol ou au bas d'un mur : un film gras et des taches. Elle s'efface là où le jet est
// passé, d'après l'image de Crasse. Par-dessus la matière d'origine.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

uniform sampler2D masque : filter_linear, repeat_disable;
// Le tour de chaque petite zone, et le temps qu'elle met à se salir : voir Crasse.
uniform sampler2D zones : filter_nearest, repeat_disable;
uniform float montee = 1.0;
uniform sampler2D depot : filter_linear, repeat_disable;
// Ce que le blob a laissé en éclatant.
uniform sampler2D gelee : filter_linear, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float niveau = 0.0;
uniform float maille = 0.04;
// De 0 à 1 : fait ressortir ce qui reste à laver.
uniform float reperage = 0.0;
// Plus claire que la tôle du sol, plus foncée que celle des murs : une trace propre se voit partout.
uniform vec3 boue : source_color = vec3(0.58, 0.46, 0.26);
uniform vec3 film : source_color = vec3(0.24, 0.18, 0.10);
uniform vec3 tache : source_color = vec3(0.07, 0.05, 0.03);
uniform vec3 vert : source_color = vec3(0.17, 0.34, 0.04);
uniform mat4 vers_piece;

// La surface : son coin dans la pièce, ses deux axes, et sa place dans l'image, en cases.
instance uniform vec3 coin;
instance uniform vec3 axe_x;
instance uniform vec3 axe_y;
instance uniform vec2 place;
instance uniform vec2 taille;
// Passe de 1 à 0 quand la surface vient d'être finie.
instance uniform float eclat = 0.0;

varying vec3 ici;
varying vec3 face;

void vertex() {
	mat4 pose = vers_piece * MODEL_MATRIX;
	ici = (pose * vec4(VERTEX, 1.0)).xyz;
	face = mat3(pose) * NORMAL;
}

float cumul(float n, float tour) {
	return floor(n - tour) + min(1.0, fract(n - tour) / montee);
}

void fragment() {
	vec3 vers_nous = cross(axe_x, axe_y);
	if (dot(normalize(face), vers_nous) < 0.7) {
		discard;
	}
	vec2 p = vec2(dot(ici - coin, axe_x), dot(ici - coin, axe_y));
	if (p.x < 0.0 || p.y < 0.0 || p.x > taille.x || p.y > taille.y) {
		discard;
	}
	vec2 ou = (place + clamp(p / maille, vec2(0.5), taille / maille - 0.5)) / vec2(textureSize(masque, 0));
	// Chaque case compte avec son propre tour et son propre lavage, comme dans Crasse, puis on fond les neuf plus
	// proches. Mélanger le tour de l'une et le lavage de l'autre laissait un liseré que le jet ne pouvait pas enlever.
	// Un léger flou de place, tiré du grain, casse la grille : les bords ne sont plus en escalier.
	vec2 bouge = vec2(texture(grain, p * 0.9 + 0.1).r, texture(grain, p * 0.9 + 0.6).r) - 0.5;
	vec2 grille = clamp(p / maille + bouge * 2.5, vec2(0.5), taille / maille - 0.5);
	ivec2 centre = ivec2(grille);
	vec2 part = fract(grille);
	ivec2 bout = ivec2(ceil(taille / maille)) - 1;
	float sale = 0.0;
	for (int k = 0; k < 9; k++) {
		ivec2 cote = ivec2(k % 3, k / 3) - 1;
		ivec2 c = ivec2(place) + clamp(centre + cote, ivec2(0), bout);
		float tour = texelFetch(zones, c, 0).r;
		float lave = texelFetch(masque, c, 0).r * 3.0;
		vec2 loin = abs(vec2(cote) + 0.5 - part);
		vec2 poids = mix(0.5 * (1.5 - loin) * (1.5 - loin), 0.75 - loin * loin, lessThan(loin, vec2(0.5)));
		sale += max(poids.x, 0.0) * max(poids.y, 0.0) * clamp(cumul(niveau, tour) - cumul(lave, tour), 0.0, 1.0);
	}
	sale *= texture(depot, ou).r;
	float mur = 1.0 - abs(vers_nous.y);
	float gros = texture(grain, p * 0.16 + place * 0.37).r;
	float fin = texture(grain, p * 0.83 + 0.4).r;
	float amas = mix(gros * 0.65 + fin * 0.35, gros * 0.45 + fin * 0.55, mur);
	float seuil = 0.80 - 0.42 * sale;
	float couvert = smoothstep(seuil, seuil + 0.16, amas) * smoothstep(0.0, 0.25, sale);
	ALBEDO = mix(mix(boue, film, mur) * (0.65 + 0.6 * fin), tache, couvert);
	ALPHA = clamp(0.85 * sale * (0.6 + 0.7 * gros) + 0.62 * couvert, 0.0, 0.93);
	ROUGHNESS = mix(0.95, 0.5, couvert * fin);
	SPECULAR = 0.35;
	// Une flaque épaisse et luisante, plus sombre au milieu, avec des bulles.
	float bave = smoothstep(0.02, 0.3, texture(gelee, ou).r);
	ALBEDO = mix(ALBEDO, vert * (0.45 + 1.1 * fin), bave);
	ALPHA = max(ALPHA, 0.95 * bave);
	ROUGHNESS = mix(ROUGHNESS, 0.12 + 0.25 * gros, bave);
	SPECULAR = mix(SPECULAR, 0.7, bave);
	sale = max(sale, bave);
	float reste = reperage * smoothstep(0.04, 0.40, sale) * (0.75 + 0.25 * sin(TIME * 6.0));
	EMISSION = vert * bave * 0.06 + vec3(1.0, 0.55, 0.08) * reste * 0.3 + vec3(0.75, 0.95, 1.0) * eclat * 0.9;
	ALPHA = max(ALPHA, max(reste * 0.45, eclat * 0.55));
}
