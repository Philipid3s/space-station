// Langue de feu : une image toujours tournée vers l'œil, étirée dans le sens où elle file. Son bord est déchiré par un
// bruit qui remonte la flamme, et la chaleur va du blanc au rouge sombre. Le rouge de la teinte donne l'âge, de 0 à 1.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform sampler2D profondeur : hint_depth_texture, repeat_disable, filter_nearest;
// 1 : une boule. Au-delà : une langue, d'autant plus longue qu'on la voit de côté.
uniform float etirement = 2.4;
// 1 : reste blanche et jaune, comme à la bouche. 0 : rougit vite.
uniform float ardeur : hint_range(0.0, 1.0) = 0.35;
uniform float eclat = 2.2;
// Teinte du plus chaud.
uniform vec3 coeur = vec3(1.0, 0.90, 0.62);

varying float age;
varying float graine;
varying float loin;

void vertex() {
	age = COLOR.r;
	graine = fract(float(INSTANCE_ID) * 0.618);
	float taille = length(MODEL_MATRIX[0].xyz);
	vec3 centre = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	vec3 vers = (VIEW_MATRIX * vec4(normalize(MODEL_MATRIX[1].xyz), 0.0)).xyz;
	float cote = length(vers.xy);
	vec2 axe = cote > 0.001 ? vers.xy / cote : vec2(0.0, 1.0);
	float longueur = mix(1.0, etirement, cote);
	vec2 p = VERTEX.xy * taille;
	vec3 point = centre + vec3(axe * p.y * longueur + vec2(axe.y, -axe.x) * p.x, 0.0);
	loin = -point.z;
	POSITION = PROJECTION_MATRIX * vec4(point, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 q = UV * vec2(0.55, 0.38) + vec2(graine * 7.3, graine * 3.1);
	float gros = texture(bruit, q + vec2(0.0, TIME * 1.1)).r;
	float fin = texture(bruit, q * 2.3 + vec2(TIME * 0.35, TIME * 2.0)).r;
	float matiere = 1.0 - length(p * vec2(1.0, 0.92)) + (gros * 0.65 + fin * 0.35 - 0.5) * 1.5;
	float seuil = mix(0.12, 0.95, age * age);
	float corps = smoothstep(seuil, seuil + 0.16, matiere) * smoothstep(1.0, 0.72, max(abs(p.x), abs(p.y)));
	float chaleur = clamp((matiere - seuil) * 1.15 + ardeur * 0.7 - age * 0.55, 0.0, 1.0);
	vec3 teinte = mix(vec3(0.34, 0.025, 0.004), vec3(1.0, 0.20, 0.015), smoothstep(0.0, 0.35, chaleur));
	teinte = mix(teinte, vec3(1.0, 0.56, 0.10), smoothstep(0.32, 0.72, chaleur));
	teinte = mix(teinte, coeur, smoothstep(0.78, 1.0, chaleur));
	// Se fond au contact d'un mur, et juste devant l'œil.
	float fond = texture(profondeur, SCREEN_UV).r;
	vec4 vue = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, fond, 1.0);
	corps *= clamp((-vue.z / vue.w - loin) / 0.12 + 0.15, 0.0, 1.0) * smoothstep(0.25, 0.6, loin);
	ALBEDO = teinte * corps * mix(0.8, eclat, chaleur * chaleur);
	ALPHA = corps * mix(0.45, 0.92, chaleur);
}
