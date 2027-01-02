// Photo d'identité passée au fax : l'image du studio (scripts/portrait_points.gd) réduite à quatre verts, avec une
// trame de points pour les demi-teintes. Le balayage la dévoile de haut en bas.
shader_type canvas_item;

// Points en largeur et en hauteur.
uniform vec2 points = vec2(138.0, 174.0);
// Part déjà balayée.
uniform float devoile = 1.0;

float trame(vec2 point) {
	vec2 a = mod(point, 2.0);
	vec2 b = floor(mod(point, 4.0) / 2.0);
	float fin = mod(2.0 * a.x + 3.0 * a.y, 4.0);
	float gros = mod(2.0 * b.x + 3.0 * b.y, 4.0);
	return (4.0 * fin + gros + 0.5) / 16.0;
}

vec3 encre(float n) {
	vec3 nuit = vec3(0.008, 0.05, 0.03);
	vec3 sombre = vec3(0.05, 0.27, 0.15);
	vec3 moyen = vec3(0.20, 0.60, 0.34);
	vec3 clair = vec3(0.70, 1.0, 0.76);
	return n < 0.5 ? nuit : (n < 1.5 ? sombre : (n < 2.5 ? moyen : clair));
}

// La fonction reçoit la couleur déjà lue, pas TEXTURE : le compilateur du rendu factice (mode headless) ne connaît
// pas l'échantillonneur de TEXTURE passé en paramètre à une fonction, et signale une erreur.
float clarte(vec4 c) {
	return dot(c.rgb, vec3(0.35, 0.55, 0.10)) / max(c.a, 0.01);
}

void fragment() {
	vec2 point = floor(UV * points);
	vec2 ici = (point + 0.5) / points;
	vec2 pas = 1.0 / points;
	vec2 v = ici * 2.0 - 1.0;
	float plein = step(0.5, textureLod(TEXTURE, ici, 0.0).a);
	// Fond de photo d'identité : une toise à peine visible.
	float lumiere = 0.10 + 0.10 * (1.0 - length(v)) + 0.16 * step(0.93, fract((v.y + 1.0) * 5.0));
	float ton = clarte(textureLod(TEXTURE, ici, 0.0));
	if (plein > 0.5) {
		// Contours renforcés : lunettes, cicatrices et barbe restent lisibles en si peu de points.
		float autour = (clarte(textureLod(TEXTURE, ici + vec2(pas.x, 0.0), 0.0)) + clarte(textureLod(TEXTURE, ici - vec2(pas.x, 0.0), 0.0))
			+ clarte(textureLod(TEXTURE, ici + vec2(0.0, pas.y), 0.0)) + clarte(textureLod(TEXTURE, ici - vec2(0.0, pas.y), 0.0))) * 0.25;
		lumiere = 0.06 + pow(clamp(ton, 0.0, 1.0), 0.8) * 1.12 + (ton - autour) * 1.6;
	}
	float limite = devoile * 1.05;
	if (ici.y > limite) {
		// Pas encore balayé : le relief, en courbes de niveau.
		lumiere = plein > 0.5 && mod(floor(ton * 22.0), 3.0) < 0.5 ? 0.45 : 0.0;
	}
	float niveau = clamp(floor(lumiere * 3.0 + trame(point)), 0.0, 3.0);
	if (abs(ici.y - limite) < 0.010) {
		niveau = 3.0;
	}
	COLOR = vec4(encre(niveau), 1.0);
}
