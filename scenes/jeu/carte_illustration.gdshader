// Dessin d'une carte. Un dessin détouré passe tel quel ; une image pleine (photo) a ses
// coins et ses bords fondus dans le fond.
shader_type canvas_item;

// Distance au centre où le fondu commence et finit (0,5 : le milieu d'un bord).
uniform float debut : hint_range(0.0, 0.7) = 0.46;
uniform float fin : hint_range(0.0, 0.7) = 0.54;

void fragment() {
	// Forme entre le rond et le carré : ni halo carré, ni coins du sujet rognés.
	vec2 ecart = UV - vec2(0.5);
	float distance_centre = pow(pow(abs(ecart.x), 3.0) + pow(abs(ecart.y), 3.0), 1.0 / 3.0);
	vec4 couleur = texture(TEXTURE, UV);
	COLOR = vec4(couleur.rgb, couleur.a * (1.0 - smoothstep(debut, fin, distance_centre)));
}
