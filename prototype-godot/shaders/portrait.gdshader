// Portrait d'identité : un buste sculpté par le calcul, éclairé de côté, puis réduit à quelques verts en
// gros points, comme une photo passée au fax. Chaque visiteur a ses propres réglages (Visiteur.visage).
shader_type canvas_item;

// Points en largeur et en hauteur.
uniform vec2 points = vec2(92.0, 116.0);
// Part déjà balayée, de haut en bas, et rotation de la tête en radians.
uniform float devoile = 1.0;
uniform float lacet = 0.4;
uniform float largeur = 1.0;
uniform float machoire = 1.0;
uniform float nez = 1.0;
uniform float arcade = 1.0;
// 0 chauve, 1 courts, 2 longs, 3 crête, 4 chignon, 5 bonnet.
uniform float cheveux = 1.0;
uniform float barbe = 0.0;
// 0 sans, 1 lunettes de soudeur, 2 oeil artificiel.
uniform float lunettes = 0.0;
// 0 col rond, 1 col montant, 2 collier de scaphandre.
uniform float col = 0.0;
uniform float clairs = 0.0;
// Ouverture de la bouche, de 0 à 1.
uniform float parole = 0.0;

const float PEAU = 0.0;
const float POILS = 1.0;
const float TISSU = 2.0;
const float VERRE = 3.0;
const float OEIL = 4.0;
const float METAL = 5.0;

float fondre(float a, float b, float k) {
	float h = max(k - abs(a - b), 0.0) / k;
	return min(a, b) - h * h * k * 0.25;
}

float creuser(float a, float b, float k) {
	return -fondre(-a, b, k);
}

float oeuf(vec3 p, vec3 r) {
	float a = length(p / r);
	return a * (a - 1.0) / max(length(p / (r * r)), 0.0001);
}

float baton(vec3 p, vec3 a, vec3 b, float r) {
	vec3 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)) - r;
}

float bague(vec3 p, float grand, float petit) {
	return length(vec2(length(p.xz) - grand, p.y)) - petit;
}

vec2 proche(vec2 a, vec2 b) {
	return a.x < b.x ? a : b;
}

// Distance à la surface, et matière.
vec2 buste(vec3 p) {
	vec3 m = vec3(abs(p.x), p.yz);
	float tete = oeuf(p - vec3(0.0, 0.28, -0.08), vec3(0.60 * largeur, 0.74, 0.72));
	tete = fondre(tete, oeuf(p - vec3(0.0, -0.26, 0.10), vec3(0.43 * machoire, 0.46, 0.50)), 0.22);
	tete = fondre(tete, length(m - vec3(0.30 * largeur, 0.0, 0.36)) - 0.15, 0.14);
	tete = fondre(tete, length(p - vec3(0.0, -0.60, 0.42)) - 0.12 * machoire, 0.16);
	tete = fondre(tete, oeuf(p - vec3(0.0, 0.29, 0.56), vec3(0.40, 0.06 * arcade, 0.11)), 0.09);
	tete = creuser(tete, length(m - vec3(0.235, 0.14, 0.75)) - 0.14, 0.10);
	tete = fondre(tete, baton(p, vec3(0.0, 0.20, 0.60), vec3(0.0, -0.05, 0.70 + 0.09 * nez), 0.055), 0.07);
	tete = fondre(tete, oeuf(p - vec3(0.0, -0.08, 0.67), vec3(0.115 * nez, 0.06, 0.10)), 0.06);
	tete = fondre(tete, oeuf(p - vec3(0.0, -0.30, 0.57), vec3(0.17, 0.065, 0.08)), 0.05);
	tete = creuser(tete, oeuf(p - vec3(0.0, -0.30, 0.67), vec3(0.17 - 0.05 * parole, 0.012 + 0.055 * parole, 0.09)), 0.02);
	tete = fondre(tete, oeuf(m - vec3(0.61 * largeur, 0.10, -0.06), vec3(0.06, 0.17, 0.11)), 0.04);
	tete = fondre(tete, baton(p, vec3(0.0, -0.5, -0.12), vec3(0.0, -1.3, -0.20), 0.27), 0.12);
	vec2 d = vec2(tete, PEAU);
	d = proche(d, vec2(length(m - vec3(0.225, 0.14, 0.53)) - 0.105, OEIL));

	float calotte = oeuf(p - vec3(0.0, 0.34, -0.13), vec3(0.67 * largeur, 0.76, 0.75));
	float front = (p.y - 0.56 - (p.z - 0.55) * 0.76) * 0.8;
	if (cheveux > 4.5) {
		d = proche(d, vec2(max(calotte - 0.03, 0.42 - p.y - 0.1 * p.z), TISSU));
		d = proche(d, vec2(max(abs(calotte - 0.03) - 0.05, abs(p.y - 0.42) - 0.07), TISSU));
	} else if (cheveux > 2.5 && cheveux < 3.5) {
		d = proche(d, vec2(oeuf(p - vec3(0.0, 0.72, -0.15), vec3(0.09, 0.50, 0.74)), POILS));
	} else if (cheveux > 0.5) {
		float masse = creuser(calotte, front, 0.05);
		if (cheveux > 1.5 && cheveux < 2.5) {
			masse = fondre(masse, oeuf(p - vec3(0.0, -0.20, -0.34), vec3(0.74 * largeur, 1.0, 0.44)), 0.1);
		} else if (cheveux > 3.5) {
			masse = fondre(masse, length(p - vec3(0.0, 1.08, -0.38)) - 0.24, 0.05);
		}
		d = proche(d, vec2(masse, POILS));
	}
	if (barbe > 0.5) {
		float poils = oeuf(p - vec3(0.0, -0.34, 0.12), vec3(0.47 * machoire, 0.46, 0.53));
		poils = max(poils, max(p.y + 0.17 - 0.25 * abs(p.x), 0.02 - p.z));
		poils = creuser(poils, oeuf(p - vec3(0.0, -0.30, 0.66), vec3(0.17, 0.06, 0.2)), 0.04);
		d = proche(d, vec2(poils, POILS));
	}
	if (lunettes > 0.5 && lunettes < 1.5) {
		d = proche(d, vec2(oeuf(m - vec3(0.23, 0.15, 0.64), vec3(0.19, 0.15, 0.13)), VERRE));
		d = proche(d, vec2(max(abs(calotte) - 0.035, abs(p.y - 0.15) - 0.05), METAL));
	} else if (lunettes > 1.5) {
		vec3 q = p - vec3(0.235, 0.14, 0.60);
		d = proche(d, vec2(max(length(q.xy) - 0.15, abs(q.z) - 0.10), METAL));
		d = proche(d, vec2(length(q - vec3(0.0, 0.0, 0.07)) - 0.085, VERRE));
	}

	d = proche(d, vec2(oeuf(p - vec3(0.0, -1.85, -0.18), vec3(1.40, 0.80, 0.60)), TISSU));
	vec3 c = p - vec3(0.0, -1.08, -0.16);
	if (col < 0.5) {
		d = proche(d, vec2(bague(c, 0.36, 0.09), TISSU));
	} else if (col < 1.5) {
		float rayon = 0.40 + 0.22 * (c.y + 0.1);
		float montant = max(abs(length(c.xz) - rayon) - 0.035, abs(c.y - 0.08) - 0.27);
		d = proche(d, vec2(max(montant, 0.16 - abs(p.x) - 1.5 * step(p.z, 0.0)), TISSU));
	} else {
		d = proche(d, vec2(bague(c + vec3(0.0, 0.02, 0.0), 0.58, 0.11), METAL));
		d = proche(d, vec2(bague(c - vec3(0.0, 0.14, 0.0), 0.54, 0.05), METAL));
	}
	return d;
}

vec3 pente(vec3 p) {
	vec2 e = vec2(0.012, -0.012);
	return normalize(e.xyy * buste(p + e.xyy).x + e.yyx * buste(p + e.yyx).x
		+ e.yxy * buste(p + e.yxy).x + e.xxx * buste(p + e.xxx).x);
}

// Trame de points : les demi-teintes deviennent un damier plus ou moins serré.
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

void fragment() {
	vec2 point = floor(UV * points);
	vec2 v = (point + 0.5) / points * 2.0 - 1.0;
	vec3 origine = vec3(v.x * 1.20, -v.y * 1.51 - 0.24, 2.4);
	float cosinus = cos(lacet);
	float sinus = sin(lacet);
	mat3 tour = mat3(vec3(cosinus, 0.0, sinus), vec3(0.0, 1.0, 0.0), vec3(-sinus, 0.0, cosinus));
	vec3 ici = tour * origine;
	vec3 vers = tour * vec3(0.0, 0.0, -1.0);
	float chemin = 0.0;
	vec2 d = vec2(1.0, 0.0);
	for (int i = 0; i < 56; i++) {
		d = buste(ici + vers * chemin);
		if (d.x < 0.004 || chemin > 4.6) {
			break;
		}
		chemin += d.x * 0.85;
	}
	bool touche = d.x < 0.03;
	// Fond de photo d'identité : une toise à peine visible.
	float lumiere = 0.10 + 0.10 * (1.0 - length(v)) + 0.16 * step(0.93, fract((v.y + 1.0) * 5.0));
	vec3 lieu = ici + vers * chemin;
	if (touche) {
		vec3 n = pente(lieu);
		vec3 lampe = tour * normalize(vec3(-0.62, 0.50, 0.60));
		vec3 contre = tour * normalize(vec3(0.90, 0.25, -0.30));
		float ombre = 1.0;
		float pas = 0.06;
		for (int i = 0; i < 14; i++) {
			float h = buste(lieu + n * 0.02 + lampe * pas).x;
			ombre = min(ombre, 9.0 * h / pas);
			pas += clamp(h, 0.03, 0.2);
		}
		ombre = clamp(ombre, 0.0, 1.0);
		float jour = max(dot(n, lampe), 0.0) * ombre;
		float bord = max(dot(n, contre), 0.0);
		float eclat = pow(max(dot(reflect(vers, n), lampe), 0.0), 18.0) * ombre;
		float teinte = 0.95;
		if (d.y == POILS) {
			float meche = 0.5 + 0.5 * sin(lieu.x * 46.0 + lieu.y * 9.0);
			teinte = (clairs > 0.5 ? 0.95 : 0.30) * (0.65 + 0.35 * meche);
		} else if (d.y == TISSU) {
			teinte = 0.42;
		} else if (d.y == VERRE) {
			teinte = 0.12;
			eclat *= 3.0;
			bord *= 1.5;
		} else if (d.y == METAL) {
			teinte = 0.6;
			eclat *= 2.0;
		} else if (d.y == OEIL) {
			vec2 iris = vec2(abs(lieu.x) - 0.228, lieu.y - 0.14);
			teinte = length(iris) < 0.048 ? 0.02 : 1.2;
			jour = max(jour, 0.45);
		}
		lumiere = teinte * (0.13 + 1.02 * jour) + 0.55 * bord * (0.35 + 0.65 * teinte) + 0.35 * eclat;
	}
	float limite = devoile * 1.05;
	float hauteur = point.y / points.y;
	if (hauteur > limite) {
		// Pas encore balayé : le relief, en courbes de niveau.
		lumiere = touche && mod(floor(lieu.y * 26.0 + lieu.z * 9.0), 3.0) < 0.5 ? 0.45 : 0.0;
	}
	float niveau = clamp(floor(lumiere * 3.0 + trame(point)), 0.0, 3.0);
	if (abs(hauteur - limite) < 0.012) {
		niveau = 3.0;
	}
	COLOR = vec4(encre(niveau), 1.0);
}
