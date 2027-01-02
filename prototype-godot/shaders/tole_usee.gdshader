// Tôle peinte qui a vécu : la peinture saute aux arêtes et aux vis, la tôle nue brille dessous, la rouille part des
// joints et coule sur les murs, et les rayures se concentrent là où l'on passe. Dessins : tools/toles.gd. Réglages :
// « metal_use » dans data/ambiance.json.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D tole : source_color, hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D usure : hint_default_black, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rayures : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap_anisotropic;
// Côté du carré que couvre chaque image, et son décalage : les mêmes que la tôle d'origine.
uniform float cote = 3.0;
uniform vec3 decalage = vec3(0.0);

uniform vec3 peinture : source_color = vec3(0.38, 0.385, 0.345);
uniform vec3 acier : source_color = vec3(0.56, 0.55, 0.52);
uniform vec3 appret : source_color = vec3(0.13, 0.075, 0.05);
uniform vec3 rouille : source_color = vec3(0.235, 0.112, 0.048);
uniform float ecailles : hint_range(0.0, 1.0) = 0.5;
uniform float oxyde : hint_range(0.0, 1.0) = 0.5;
uniform float raye : hint_range(0.0, 1.0) = 0.5;
uniform float mat : hint_range(0.0, 1.0) = 0.62;
// Plaques de gras et d'eau, où se reflètent les néons.
uniform float gras : hint_range(0.0, 1.0) = 0.3;
// 1 sur un mur : la rouille coule vers le bas, et les rayures restent à hauteur de chariot et d'épaule.
uniform float debout = 0.0;
// Le chemin des clients au sol, dans le repère de la pièce : milieu en x, demi-largeur, début et fin en z.
uniform vec4 passage = vec4(0.0);

varying vec3 ici;
varying vec3 monde;
varying vec3 face;

void vertex() {
	ici = VERTEX;
	// La place dans la station, vue dans le sens de la pièce : les taches passent d'une plaque à sa voisine, et ne
	// s'étirent pas sur un mur en biais.
	monde = transpose(mat3(MODEL_MATRIX)) * (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = NORMAL;
	// Comme les matières de Godot posées sur trois axes : le relief garde son sens sur chaque face.
	vec3 n = step(0.577, abs(NORMAL));
	TANGENT = normalize(vec3(0.0, 0.0, -1.0) * n.x + vec3(1.0, 0.0, 0.0) * max(n.y, n.z) + vec3(0.0001, 0.0, 0.0));
	BINORMAL = normalize(vec3(0.0, 1.0, 0.0) * max(n.x, n.z) + vec3(0.0, 0.0, -1.0) * n.y + vec3(0.0, 0.0001, 0.0));
}

vec2 plan(vec3 p, vec3 n) {
	if (n.z >= n.x && n.z >= n.y) {
		return p.xy;
	}
	return n.x > n.y ? p.zy * vec2(-1.0, 1.0) : p.xz;
}

// Le bruit reste groupé autour du gris moyen : on l'étale pour avoir de vraies taches.
float tache(vec2 p) {
	return smoothstep(0.24, 0.76, texture(bruit, p).r);
}

void fragment() {
	vec3 n = abs(normalize(face));
	vec2 t = plan((ici / cote + decalage) * vec3(1.0, -1.0, 1.0), n);
	// En mètres, v vers le bas.
	vec2 p = plan(monde * vec3(1.0, -1.0, 1.0), n);
	float vertical = 1.0 - smoothstep(0.4, 0.7, n.y);

	float dessin = texture(tole, t).r;
	vec2 bords = texture(usure, t).rg;
	float gros = tache(p * 0.17);
	float moyen = tache(p * 0.71 + 0.37);
	float fin = tache(p * 3.9 + 0.13);
	float coule = tache(p * vec2(2.3, 0.10) + 0.61) * vertical;
	// Les arêtes cassées des meubles n'ont pas de dessin : leur biais les trahit.
	float biais = smoothstep(0.985, 0.90, max(n.x, max(n.y, n.z)));

	float chemin = 0.0;
	if (passage.y > 0.0) {
		float loin = abs(ici.x - passage.x + (moyen - 0.5) * 0.8);
		chemin = smoothstep(passage.y, passage.y * 0.35, loin) * smoothstep(passage.w, passage.w + 0.9, ici.z) * smoothstep(passage.z, passage.z - 0.5, ici.z);
	}
	float bas = fract(t.y) * 3.0;
	float frotte = mix(0.45 + 0.55 * chemin, smoothstep(1.35, 1.75, bas) * smoothstep(2.75, 2.35, bas), debout);

	float film = smoothstep(0.30, 0.90, gros * 0.55 + moyen * 0.35 + fin * 0.10) * gras;

	// La peinture saute : d'abord aux arêtes, puis par plaques. Bord net, et l'apprêt sombre autour.
	float tient = bords.r * 0.36 + biais * 0.34 + chemin * (0.06 + 0.22 * bords.r) + (moyen - 0.5) * 0.52 + (fin - 0.5) * 0.34 + (gros - 0.5) * 0.34;
	float seuil = mix(0.72, 0.18, ecailles);
	float nu = smoothstep(seuil, seuil + 0.025, tient);
	float bord = smoothstep(seuil - 0.055, seuil - 0.01, tient) * (1.0 - nu);

	// Une rayure légère marque la peinture, une profonde va jusqu'à l'acier.
	float trait = max(texture(rayures, p * 0.83).r, texture(rayures, p.yx * 0.57 + 0.3).r * 0.7);
	trait *= frotte * smoothstep(0.25, 0.60, gros * 0.5 + moyen * 0.5) * raye * 1.9;
	float entaille = smoothstep(0.45, 0.75, trait);
	nu = max(nu, entaille);

	// La rouille : dans les joints, sur la tôle nue laissée tranquille, et en coulures sous elle.
	float attaque = bords.g * (0.30 + 0.9 * moyen) + nu * (fin * 0.8 + gros * 0.5 - 0.30) * (1.0 - 0.8 * chemin);
	float rouge = smoothstep(0.95 - 0.60 * oxyde, 1.25 - 0.60 * oxyde, attaque + 0.25 * gros) * (1.0 - 0.7 * entaille);
	float larme = smoothstep(0.58, 0.95, coule) * smoothstep(0.30, 0.75, moyen * 0.5 + gros * 0.5) * oxyde * (0.5 + 0.5 * fin);

	vec3 teinte = peinture * mix(0.80, 1.06, moyen) * mix(0.92, 1.05, fin);
	// Des années de ruissellement : de longues traînées sombres sur les murs.
	teinte *= mix(1.0, mix(1.08, 0.70, tache(p * vec2(0.42, 0.06) + 0.27) * mix(0.75, 1.0, moyen)), vertical * 0.9);
	teinte = mix(teinte, teinte * 1.35 + 0.02, clamp(trait, 0.0, 1.0) * 0.6);
	teinte = mix(teinte, rouille * 0.75, min(larme * 1.3, 0.85));
	teinte = mix(teinte, appret, bord * 0.85);
	teinte = mix(teinte, acier * mix(0.70, 1.05, fin), nu);
	teinte = mix(teinte, rouille * mix(0.45, 1.5, fin), rouge);
	// Le joint reste noir, mais la tôle nue garde son éclat.
	ALBEDO = teinte * mix(dessin, 1.0, 0.35 * nu) * mix(1.0, 0.72, film);
	METALLIC = nu * (1.0 - rouge) * 0.92;
	float rugueux = mix(mat * mix(0.95, 1.12, fin), 0.15, film);
	rugueux = mix(rugueux, min(rugueux, mix(0.26, 0.46, fin)), nu);
	ROUGHNESS = clamp(mix(rugueux, 0.93, max(rouge, max(larme * 0.6, bord * 0.8))), 0.06, 1.0);
	NORMAL_MAP = texture(relief, t).rgb;
	NORMAL_MAP_DEPTH = 1.0;
	AO = 1.0 - 0.45 * bords.g;
	AO_LIGHT_AFFECT = 0.25;
}
