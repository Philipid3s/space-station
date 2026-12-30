// Tenue et mains d'un personnage, teintées. Les images viennent de tools/personnages/tenues.py.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D couleur : filter_linear_mipmap_anisotropic;
// Rouge, la peau ; vert, le haut ; bleu, le bas.
uniform sampler2D masque : filter_linear_mipmap, hint_default_black;
uniform sampler2D relief : filter_linear_mipmap_anisotropic;
uniform vec3 teint = vec3(0.80, 0.60, 0.48);
uniform vec3 couleur_haut = vec3(0.35);
uniform vec3 couleur_bas = vec3(0.25);

void fragment() {
	vec3 base = texture(couleur, UV).rgb;
	vec3 m = texture(masque, UV).rgb;
	vec3 creux = texture(relief, UV).rgb;
	vec3 c = base;
	c = mix(c, base * 2.0 * couleur_haut, m.g);
	c = mix(c, base * 2.0 * couleur_bas, m.b);
	c = mix(c, base * 2.0 * teint, m.r);
	vec2 n = creux.rg * 2.0 - 1.0;
	NORMAL_MAP = vec3(creux.rg, sqrt(clamp(1.0 - dot(n, n), 0.0, 1.0)) * 0.5 + 0.5);
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = mix(max(creux.b, 0.4), 0.62, m.r);
	SPECULAR = 0.35;
}
