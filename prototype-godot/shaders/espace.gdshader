// Ce qu'on voit au loin par les vitres : les étoiles, le soleil, la géante gazeuse et ses anneaux de glace. Peint à
// l'intérieur d'une grande sphère autour de la station, comme si tout était infiniment loin. Les longueurs
// sont en rayons de la planète. scripts/ciel.gd fait bouger le soleil et tourner la planète ; les blocs de
// glace tout proches sont de vrais objets, dans shaders/blocs.gdshader.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, ambient_light_disabled, fog_disabled;

// Vers la planète, vers le soleil, et axe de la planète, dans le repère de la station.
uniform vec3 planete = vec3(0.64, 0.03, 0.77);
uniform vec3 soleil = vec3(0.75, 0.35, -0.9);
uniform vec3 axe = vec3(-0.41, 0.905, 0.027);
// La station est au bord des anneaux.
uniform float distance_planete = 3.4;
uniform float anneau_debut = 1.32;
uniform float anneau_fin = 2.4;
uniform vec3 teinte_claire : source_color = vec3(0.80, 0.62, 0.42);
uniform vec3 teinte_sombre : source_color = vec3(0.42, 0.25, 0.16);
uniform vec3 teinte_glace : source_color = vec3(0.70, 0.72, 0.70);
uniform float force = 0.8;
// De combien la planète a tourné sur elle-même, en radians.
uniform float rotation = 0.0;

float alea(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float bruit(float x) {
	float i = floor(x);
	return mix(alea(vec3(i, 7.0, 3.0)), alea(vec3(i + 1.0, 7.0, 3.0)), smoothstep(0.0, 1.0, x - i));
}

float bruit3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(alea(i), alea(i + vec3(1, 0, 0)), f.x), mix(alea(i + vec3(0, 1, 0)), alea(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(alea(i + vec3(0, 0, 1)), alea(i + vec3(1, 0, 1)), f.x), mix(alea(i + vec3(0, 1, 1)), alea(i + vec3(1)), f.x), f.y), f.z);
}

float volutes(vec3 p) {
	return bruit3(p) * 0.5 + bruit3(p * 2.1 + 7.0) * 0.27 + bruit3(p * 4.3 + 3.0) * 0.15 + bruit3(p * 8.7) * 0.08;
}

vec3 etoiles(vec3 d, float pixel) {
	vec3 cellule = floor(d * 90.0);
	float tirage = alea(cellule);
	if (tirage > 0.03) {
		return vec3(0.0);
	}
	vec3 hasard = vec3(alea(cellule + 11.0), alea(cellule + 23.0), alea(cellule + 37.0));
	vec3 vers = normalize(cellule + 0.5 + (hasard - 0.5) * 0.5);
	float taille = max(0.0011, pixel);
	float eclat = pow(alea(cellule + 51.0), 4.0) + 0.12;
	vec3 couleur = mix(vec3(1.0, 0.82, 0.62), vec3(0.72, 0.84, 1.0), hasard.x);
	return couleur * eclat * smoothstep(taille, 0.0, length(cross(d, vers)));
}

// Opacité des anneaux à cette distance du centre : des bandes de glace et des vides.
float glace(float r, float pixel) {
	float place = (r - anneau_debut) / (anneau_fin - anneau_debut);
	float bords = smoothstep(0.0, 0.03, place) * smoothstep(1.0, 0.97, place);
	float fin = clamp(1.0 - pixel * 60.0, 0.0, 1.0);
	float dense = 0.35 + 0.65 * bruit(r * 14.0);
	dense *= mix(0.75, 0.5 + 0.5 * bruit(r * 90.0), fin);
	dense *= 1.0 - 0.92 * smoothstep(0.035, 0.02, abs(place - 0.62));
	// Au-delà, un voile de plus en plus rare va jusqu'à la station.
	float frange = smoothstep(anneau_fin, anneau_fin + 0.05, r) * smoothstep(4.6, 2.5, r) * (0.05 + 0.22 * pow(bruit(r * 22.0), 2.0)) * mix(1.0, 0.55 + 0.9 * bruit(r * 260.0), fin);
	return bords * dense + frange;
}

void fragment() {
	vec3 d = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
	float pixel = length(fwidth(d));
	vec3 vers_soleil = normalize(soleil);
	vec3 pole = normalize(axe);
	vec3 centre = normalize(planete) * distance_planete;
	vec3 couleur = etoiles(d, pixel);

	// La planète : une sphère de rayon 1.
	float milieu = dot(d, centre);
	float ecart = length(centre - d * milieu);
	float bord = max(pixel * distance_planete, 0.002);
	float devant = 1e6;
	if (milieu > 0.0 && ecart < 1.0) {
		devant = milieu - sqrt(1.0 - ecart * ecart);
		vec3 n = d * devant - centre;
		float latitude = dot(n, pole);
		vec3 est = normalize(cross(pole, vec3(0.0, 0.0, 1.0)));
		vec3 nord = cross(est, pole);
		// Chaque bande tourne à sa vitesse, et des volutes les déforment.
		float tour = rotation * (1.0 + 0.25 * bruit(latitude * 6.0));
		vec2 plan = vec2(dot(n, est), dot(n, nord));
		plan = mat2(vec2(cos(tour), sin(tour)), vec2(-sin(tour), cos(tour))) * plan;
		vec3 q = vec3(plan.x * 2.2, latitude * 9.0, plan.y * 2.2);
		float remous = volutes(q * 1.3 + volutes(q * 2.0) * 1.6);
		latitude += (remous - 0.5) * 0.09;
		float bandes = bruit(latitude * 9.0 + 40.0) * 0.5 + bruit(latitude * 27.0 + 90.0) * 0.25 + remous * 0.35;
		float jour = smoothstep(-0.10, 0.75, dot(n, vers_soleil));
		// Les anneaux font une ombre sur la planète.
		float vers_plan = -dot(n, pole) / dot(vers_soleil, pole);
		float ombre = vers_plan > 0.0 ? glace(length(n + vers_soleil * vers_plan), 1.0) : 0.0;
		vec3 sol = mix(teinte_sombre, teinte_claire, bandes) * jour * (1.0 - 0.75 * ombre) * force;
		float rasant = pow(1.0 - clamp(-dot(n, d), 0.0, 1.0), 3.0);
		sol += vec3(0.95, 0.62, 0.35) * rasant * jour * 0.5 * force;
		couleur = mix(couleur, sol, smoothstep(1.0, 1.0 - bord, ecart));
	}

	else {
		// Le soleil et son halo.
		float cote = max(dot(d, vers_soleil), 0.0);
		couleur += vec3(1.0, 0.93, 0.8) * (smoothstep(0.99990, 0.99994, cote) * 14.0 + pow(cote, 1800.0) * 1.2 + pow(cote, 60.0) * 0.06);
		// Un mince liseré d'air éclairé autour de la planète.
		if (milieu > 0.0) {
			vec3 frole = normalize(d * milieu - centre);
			couleur += vec3(0.95, 0.62, 0.35) * exp(-(ecart - 1.0) * 70.0) * smoothstep(-0.3, 0.6, dot(frole, vers_soleil)) * 0.35;
		}
	}

	// Les anneaux, devant ou derrière elle.
	float pente = dot(d, pole);
	float loin = abs(pente) > 1e-4 ? dot(centre, pole) / pente : -1.0;
	if (loin > 0.0 && loin < devant) {
		vec3 p = d * loin - centre;
		float r = length(p);
		float opacite = glace(r, pixel * loin / max(abs(pente), 0.05));
		float le_long = dot(p, vers_soleil);
		float nuit = le_long < 0.0 ? smoothstep(1.02, 0.96, length(p - vers_soleil * le_long)) : 0.0;
		couleur = mix(couleur, teinte_glace * force * 0.8 * (1.0 - 0.95 * nuit), opacite * 0.94);
	}
	ALBEDO = couleur;
}
