// Une nappe de flammes debout, toujours tournée vers l'œil autour de la verticale. Deux bruits montent à des vitesses
// différentes : le premier fait onduler la nappe, le second la déchire en langues, de plus en plus détachées vers le
// haut. La chaleur va du rouge sombre des pointes au jaune du cœur ; le pied reste clairsemé, comme un vrai feu.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform sampler2D profondeur : hint_depth_texture, repeat_disable, filter_nearest;
// Décale la nappe de ses voisines.
uniform float graine = 0.0;
uniform float allure = 1.0;
uniform float eclat = 0.8;
// 0 : la flamme couvre le fond ; 1 : elle ne fait que l'éclairer.
uniform float transparence : hint_range(0.0, 1.0) = 0.12;

varying float loin;
varying float hasard;

void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	hasard = fract(dot(NODE_POSITION_WORLD, vec3(0.731, 0.397, 0.553)) + graine);
	vec3 vers = CAMERA_POSITION_WORLD - centre;
	vec2 plan = normalize(vers.xz + vec2(0.0001));
	vec2 taille = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	vec3 droite = vec3(plan.y, 0.0, -plan.x);
	// Vue d'en haut, la nappe s'incline un peu vers l'œil : elle ne devient jamais un trait.
	float plongee = clamp(vers.y / max(length(vers), 0.001), 0.0, 0.8);
	vec3 haut = normalize(vec3(0.0, 1.0, 0.0) - vec3(plan.x, 0.0, plan.y) * plongee * 0.55);
	vec3 monde = centre + droite * VERTEX.x * taille.x + haut * VERTEX.y * taille.y;
	vec4 vue = VIEW_MATRIX * vec4(monde, 1.0);
	loin = -vue.z;
	POSITION = PROJECTION_MATRIX * vue;
}

void fragment() {
	float h = 1.0 - UV.y;
	float x = UV.x * 2.0 - 1.0;
	float t = TIME * allure + hasard * 37.0;
	float gros = texture(bruit, vec2(UV.x * 0.42 + hasard * 5.1, UV.y * 0.40 + t * 0.34)).r;
	// La nappe se balance, surtout en haut.
	float biais = (gros - 0.5) * 1.5 * h + 0.10 * sin(t * 2.3 + h * 4.0) * h;
	float moyen = texture(bruit, vec2((UV.x + biais * 0.3) * 0.95 - hasard * 3.7, UV.y * 0.62 + t * 0.62)).r;
	float fin = texture(bruit, vec2((UV.x + biais * 0.2) * 2.3 + hasard * 9.3, UV.y * 1.25 + t * 1.15)).r;
	float dechire = (gros * 0.35 + moyen * 0.45 + fin * 0.20 - 0.5) * 2.0;
	float large = mix(0.88, 0.16, pow(h, 0.85));
	float corps = 1.0 - abs(x + biais) / large;
	float feu = corps * 0.95 - h * 0.62 + dechire * (0.85 + 1.35 * h) + 0.10;
	float bords = smoothstep(1.0, 0.82, abs(x)) * smoothstep(1.0, 0.86, h) * smoothstep(0.0, 0.10, h);
	float alpha = smoothstep(0.02, 0.24, feu) * bords;
	float chaleur = clamp(feu * 1.05 - h * 0.38, 0.0, 1.0) * mix(0.55, 1.0, smoothstep(0.0, 0.22, h));
	vec3 teinte = mix(vec3(0.20, 0.012, 0.002), vec3(0.72, 0.075, 0.004), smoothstep(0.0, 0.22, chaleur));
	teinte = mix(teinte, vec3(1.0, 0.24, 0.010), smoothstep(0.22, 0.55, chaleur));
	teinte = mix(teinte, vec3(1.0, 0.52, 0.06), smoothstep(0.58, 1.0, chaleur));
	// Se fond au contact du sol, d'un mur, et juste devant l'œil.
	float fond = texture(profondeur, SCREEN_UV).r;
	vec4 vue = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, fond, 1.0);
	alpha *= clamp((-vue.z / vue.w - loin) / 0.18 + 0.1, 0.0, 1.0) * smoothstep(0.3, 0.8, loin);
	ALBEDO = teinte * alpha * eclat * mix(0.45, 1.45, chaleur * chaleur);
	ALPHA = alpha * (1.0 - transparence) * mix(0.75, 1.0, chaleur);
}
