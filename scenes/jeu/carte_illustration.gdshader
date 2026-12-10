// Illustration d'une carte : les bords se fondent dans le fond de la carte, et un léger
// vignettage rond attire l'œil au centre.
shader_type canvas_item;

// Zone de l'image utilisée, dans l'image entière (x, y, largeur, hauteur, de 0 à 1).
uniform vec4 zone = vec4(0.0, 0.0, 1.0, 1.0);
// Largeur du fondu sur les bords (part de la zone).
uniform float fondu : hint_range(0.0, 0.5) = 0.18;

void fragment() {
	vec2 uv = (UV - zone.xy) / zone.zw;
	float bords = smoothstep(0.0, fondu, uv.x) * smoothstep(0.0, fondu, 1.0 - uv.x);
	bords *= smoothstep(0.0, fondu, uv.y) * smoothstep(0.0, fondu, 1.0 - uv.y);
	float rond = 1.0 - smoothstep(0.35, 0.72, distance(uv, vec2(0.5)));
	vec4 couleur = texture(TEXTURE, UV);
	COLOR = vec4(couleur.rgb, couleur.a * bords * mix(0.55, 1.0, rond));
}
