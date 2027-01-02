// Poudre d'extincteur : des volutes tournées vers l'œil, rongées par un bruit qui roule dedans, et modelées par la lumière
// de la pièce comme de petites boules de coton. Elles se fondent contre les murs, le sol, et juste devant l'œil.
// Le rouge de la teinte donne l'âge, de 0 à 1.
shader_type spatial;
render_mode blend_mix, skip_vertex_transform, cull_disabled, depth_draw_never, shadows_disabled, diffuse_lambert_wrap, specular_disabled;

uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform sampler2D profondeur : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 clair : source_color = vec3(0.84, 0.85, 0.82);
uniform vec3 creux : source_color = vec3(0.50, 0.53, 0.54);
// 1 : une boule. Au-delà : étirée dans le sens où elle file.
uniform float etirement = 1.0;
uniform float densite = 0.5;
// 1.7 : rongée, comme une poudre. Moins : douce, comme une vapeur.
uniform float dechirure = 1.7;
// Distance à laquelle elle se fond dans ce qu'elle touche, en mètres.
uniform float fondu = 0.25;

varying float age;
varying float graine;
varying float loin;

void vertex() {
	age = COLOR.r;
	graine = fract(float(INSTANCE_ID) * 0.618034);
	float taille = length(MODEL_MATRIX[0].xyz);
	vec3 centre = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	vec3 vers = (VIEW_MATRIX * vec4(normalize(MODEL_MATRIX[1].xyz), 0.0)).xyz;
	float cote = length(vers.xy);
	vec2 axe = cote > 0.001 ? vers.xy / cote : vec2(0.0, 1.0);
	// Une volute ronde tourne lentement sur elle-même, chacune à son allure.
	float tour = (graine * 6.28 + age * (graine - 0.5) * 2.6) * (1.0 - step(1.05, etirement));
	axe = mat2(vec2(cos(tour), sin(tour)), vec2(-sin(tour), cos(tour))) * axe;
	vec2 p = VERTEX.xy * taille;
	VERTEX = centre + vec3(axe * p.y * mix(1.0, etirement, cote) + vec2(axe.y, -axe.x) * p.x, 0.0);
	loin = -VERTEX.z;
	NORMAL = vec3(0.0, 0.0, 1.0);
	TANGENT = vec3(axe.y, -axe.x, 0.0);
	BINORMAL = vec3(axe, 0.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 q = UV * 0.42 + vec2(graine * 7.3, graine * 3.1);
	// Le bruit se déforme lui-même : des volutes, pas des taches.
	float roule = texture(bruit, q * 0.8 + vec2(age * 0.16, -age * 0.10)).r - 0.5;
	float gros = texture(bruit, q + roule * 0.35 + vec2(0.0, age * 0.22)).r;
	float fin = texture(bruit, q * 2.7 - roule * 0.5 + vec2(age * 0.30, 0.0)).r;
	float relief = gros * 0.62 + fin * 0.38;
	float matiere = 1.0 - length(p) + (relief - 0.5) * dechirure;
	float seuil = mix(0.22, 0.92, age * age);
	float corps = smoothstep(seuil, seuil + 0.55, matiere) * smoothstep(1.0, 0.6, length(p));
	float fond = texture(profondeur, SCREEN_UV).r;
	vec4 vue = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, fond, 1.0);
	corps *= clamp((-vue.z / vue.w - loin) / fondu, 0.0, 1.0) * smoothstep(0.35, 1.1, loin);
	// Bombée au milieu, bosselée par le bruit.
	vec2 pente = p * 0.75 - vec2(dFdx(relief), dFdy(relief)) * 6.0;
	NORMAL = normalize(TANGENT * pente.x - BINORMAL * pente.y + vec3(0.0, 0.0, 0.8));
	ALBEDO = mix(creux, clair, smoothstep(0.30, 0.68, relief + (1.0 - length(p)) * 0.18));
	// Ce que la poudre se renvoie à elle-même : sans cela, son côté à l'ombre ferait une tache noire.
	EMISSION = ALBEDO * 0.045;
	ROUGHNESS = 1.0;
	ALPHA = corps * densite * smoothstep(0.0, 0.06, age);
}
