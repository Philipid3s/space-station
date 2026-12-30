// Mèches et cils découpés dans la transparence, teintés comme les cheveux de shaders/personnage_tete.gdshader.
shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform sampler2D meches : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 couleur_cheveux = vec3(0.16, 0.11, 0.08);
uniform float gris = 0.0;

#include "res://shaders/poils.gdshaderinc"

varying float cil;

void vertex() {
	// Les cils sont rangés une image plus loin (tools/personnages/modeles.py).
	cil = step(1.0, UV.x);
}

void fragment() {
	vec4 m = texture(meches, UV);
	vec3 couleur = mix(poil(couleur_cheveux, gris, m.r, UV), vec3(0.07, 0.055, 0.05), cil);
	ALBEDO = pow(clamp(couleur, 0.0, 1.0), vec3(2.2));
	ALPHA = m.a;
	ALPHA_SCISSOR_THRESHOLD = 0.32;
	// Éclairées comme le dessus de la tête, même vues par-dessous.
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 0.7;
	SPECULAR = mix(0.18, 0.0, cil);
}
