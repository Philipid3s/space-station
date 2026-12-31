// Eau en mouvement : un trait ou une goutte tournés vers l'œil, étirés dans le sens où ils filent. Bombés, presque
// transparents, ils accrochent la lumière de la pièce au lieu de briller seuls. La teinte porte la crasse, l'opacité l'âge.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, diffuse_lambert_wrap, specular_schlick_ggx;

uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
// 1 : une goutte ronde. Au-delà : un filet, d'autant plus long qu'on le voit de côté.
uniform float etirement = 6.0;
// 0 : goutte pleine et nette. 1 : filet déchiré en brins.
uniform float brins : hint_range(0.0, 1.0) = 1.0;

varying float graine;

void vertex() {
	graine = fract(float(INSTANCE_ID) * 0.618);
	float taille = length(MODEL_MATRIX[0].xyz);
	vec3 centre = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	vec3 vers = (VIEW_MATRIX * vec4(normalize(MODEL_MATRIX[1].xyz), 0.0)).xyz;
	float cote = length(vers.xy);
	vec2 axe = cote > 0.001 ? vers.xy / cote : vec2(0.0, 1.0);
	vec2 p = VERTEX.xy * taille;
	vec3 point = centre + vec3(axe * p.y * mix(1.0, etirement, cote) + vec2(axe.y, -axe.x) * p.x, 0.0);
	VERTEX = (INV_VIEW_MATRIX * vec4(point, 1.0)).xyz;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[2].xyz, 0.0)).xyz);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n = texture(bruit, vec2(UV.x * 0.9 + graine * 5.0, UV.y * 0.12 + graine * 3.0 - TIME * 2.5)).r;
	float rond = 1.0 - smoothstep(0.55, 1.0, length(p));
	float filet = smoothstep(0.52, 0.72, n + 0.28 * (1.0 - abs(p.x))) * rond;
	// Une goutte s'effile derrière elle.
	float goutte = 1.0 - smoothstep(0.45, 1.0, length(p * vec2(1.0 + 1.1 * UV.y, 1.0)));
	float corps = mix(goutte, filet, brins);
	// Bombée : le bord réfléchit, le milieu laisse voir au travers.
	float bombe = clamp(length(p * vec2(1.0, 0.35)), 0.0, 1.0);
	vec3 creux = vec3(p.x * 0.8 + (n - 0.5) * brins * 1.4, -p.y * 0.35, 0.55);
	NORMAL = normalize(creux);
	ALBEDO = COLOR.rgb * vec3(0.17, 0.22, 0.25);
	// Un peu de clarté, pour la voir dans une pièce sombre.
	EMISSION = COLOR.rgb * vec3(0.022, 0.028, 0.032);
	ROUGHNESS = 0.16;
	SPECULAR = 0.7;
	BACKLIGHT = vec3(0.10) * COLOR.rgb;
	ALPHA = COLOR.a * corps * mix(0.40, 1.0, bombe * bombe);
}
