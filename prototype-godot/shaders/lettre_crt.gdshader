// Un vieil écran cathodique vu de face, qui remplit la vue : tube bombé dans son cadre de plastique, lignes de
// balayage, halo du phosphore, reflet sur le verre. L'image s'ouvre depuis une ligne quand il s'allume.
shader_type canvas_item;

uniform sampler2D image : source_color, filter_linear;
uniform vec3 lueur : source_color = vec3(0.35, 1.0, 0.5);
uniform float balayage = 270.0;
uniform float bombe = 0.055;
uniform float allume : hint_range(0.0, 1.0) = 1.0;
// Largeur sur hauteur de la vue, et part de la demi-hauteur prise par le cadre.
uniform float format = 1.5;
uniform float cadre = 0.085;

float boite(vec2 p, vec2 demi, float rayon) {
	vec2 q = abs(p) - demi + rayon;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - rayon;
}

vec3 lire(vec2 p) {
	vec2 dedans = step(vec2(0.0), p) * step(p, vec2(1.0));
	return textureLod(image, p, 0.0).rgb * dedans.x * dedans.y;
}

void fragment() {
	vec2 c = (UV * 2.0 - 1.0) * vec2(format, 1.0);
	vec2 tube = vec2(format, 1.0) - cadre;
	float bord = boite(c, tube, 0.16);
	// Le verre : l'image suit sa courbe.
	vec2 v = c / tube;
	v *= 1.0 + bombe * v.yx * v.yx;
	vec2 ouvert = vec2(smoothstep(0.0, 0.35, allume), max(0.004, smoothstep(0.3, 1.0, allume)));
	vec2 p = v / ouvert * 0.5 + 0.5;
	vec2 pas = 1.0 / vec2(textureSize(image, 0));
	float baveux = 0.4 + 0.5 * dot(v, v);
	float tour = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) * 6.2832;
	vec3 trait = vec3(lire(p + vec2(pas.x * baveux, 0.0)).r, lire(p).g, lire(p - vec2(pas.x * baveux, 0.0)).b);
	vec3 halo = vec3(0.0);
	for (int i = 0; i < 16; i++) {
		float angle = float(i) * 2.399963 + tour;
		halo += lire(p + vec2(cos(angle), sin(angle)) * pas * (2.0 + float(i) * 1.6));
	}
	float force = dot(trait, vec3(0.34, 0.33, 0.33)) * 1.45 + dot(halo, vec3(0.34, 0.33, 0.33)) * 0.05;
	force *= 0.86 + 0.14 * sin(p.y * 6.2832 * balayage);
	// Une bande claire descend lentement ; l'image respire à peine.
	float bande = fract(p.y - TIME * 0.07);
	force *= 1.0 + 0.10 * smoothstep(0.86, 1.0, bande) + 0.012 * sin(TIME * 9.0);
	float grain = fract(sin(dot(floor(p * 480.0) + floor(TIME * 20.0), vec2(12.9898, 78.233))) * 43758.5453);
	float vignette = 1.0 - 0.45 * pow(length(v) * 0.75, 2.5);
	vec3 verre = lueur * (force + 0.020 * grain + 0.030) * vignette;
	verre += vec3(0.75, 0.9, 0.8) * pow(max(force - 0.75, 0.0), 1.5) * 0.5;
	verre += lueur * (1.0 - allume) * step(0.02, allume) * exp(-abs(v.y) * 40.0) * step(abs(v.x), ouvert.x) * 1.5;
	// Le reflet d'une lampe, en haut à gauche.
	float reflet = smoothstep(0.55, 0.0, length((v - vec2(-0.55, -0.72)) * vec2(0.8, 2.6)));
	verre += vec3(0.55, 0.65, 0.6) * reflet * 0.035;
	verre *= smoothstep(0.0, -0.05, bord);
	// Le cadre : plastique crème sali, chanfrein sombre vers le verre, éclairé d'en haut et par l'écran.
	float dehors = boite(c, vec2(format, 1.0) - 0.004, 0.10);
	vec2 sens = normalize(vec2(dFdx(bord), dFdy(bord)) + 1e-5);
	float creux = smoothstep(0.035, 0.0, bord);
	float bruit = fract(sin(dot(floor(UV * vec2(900.0, 600.0)), vec2(41.3, 289.1))) * 9871.13);
	vec3 plastique = vec3(0.20, 0.185, 0.145) * (0.85 + 0.12 * bruit) * (1.0 - 0.35 * sens.y);
	plastique = mix(plastique, vec3(0.018), creux);
	plastique += lueur * 0.10 * allume * exp(-max(bord, 0.0) * 28.0) * (0.6 + 0.4 * sens.y);
	vec3 couleur = mix(verre, plastique, smoothstep(-0.003, 0.003, bord));
	COLOR = vec4(couleur, 1.0) * vec4(1.0, 1.0, 1.0, smoothstep(0.004, -0.004, dehors));
}
