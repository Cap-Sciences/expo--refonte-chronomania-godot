class_name Style
extends RefCounted
## Style graphique du jeu : panneaux sombres translucides aux coins arrondis, une couleur par
## joueur, une police de titres moderne. Tout est dessiné en code ; seules les images du pack
## (fonds, illustrations, dos de carte) viennent du contenu.
##
## Les couleurs principales suivent la charte du pack (voir Couleurs) ; les autres sont des
## choix du jeu.

## Couleur des dates (pastilles des cartes) et des gagnants.
const OR := Color("#ffc857")
## Fond des panneaux (places, fenêtres, tableau des scores).
const PANNEAU := Color(0.03, 0.06, 0.13, 0.84)
## Bord discret des panneaux.
const BORD := Color(1, 1, 1, 0.16)
## Texte secondaire.
const TEXTE_DOUX := Color(1, 1, 1, 0.62)
## Une couleur par place, dans l'ordre des places de la table.
const COULEURS_JOUEURS: Array[Color] = [
	Color("#4cc9f0"),
	Color("#f72585"),
	Color("#ffd166"),
	Color("#06d6a0"),
	Color("#9b5de5"),
	Color("#ff8c42"),
]
## Polices de titres cherchées sur la machine, dans l'ordre ; à défaut, celle de Godot.
const POLICES_TITRES := [
	"Bahnschrift", "Segoe UI Variable Display", "Segoe UI", "Montserrat", "Inter", "Noto Sans"
]

## Liseré des cartes selon la difficulté, comme la rareté dans les jeux de cartes : argent,
## bleu, violet.
const RARETE := {
	"facile": Color("#b9c6d6"),
	"moyen": Color("#4ea8ff"),
	"difficile": Color("#c084fc"),
}

static var _titres: Font
static var _titres_espaces := {}
static var _texte: Font
static var _point: Texture2D
static var _reflet: Texture2D


static func accent() -> Color:
	return Couleurs.principale()


static func couleur_joueur(numero: int) -> Color:
	return COULEURS_JOUEURS[posmod(numero - 1, COULEURS_JOUEURS.size())]


static func couleur_rarete(difficulte: String) -> Color:
	return RARETE.get(difficulte, RARETE["facile"])


## Bande de reflet (dégradé transparent → blanc → transparent), pour l'effet « brillant ».
static func reflet() -> Texture2D:
	if _reflet == null:
		var degrade := Gradient.new()
		degrade.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		degrade.colors = PackedColorArray(
			[Color(1, 1, 1, 0), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)]
		)
		var texture := GradientTexture2D.new()
		texture.gradient = degrade
		texture.width = 64
		texture.height = 8
		_reflet = texture
	return _reflet


## Règle graduée horizontale centrée sur `centre` : un trait et `graduations` intervalles, avec
## des repères de part et d'autre (un sur cinq plus long). Elle se lit pareil retournée d'un
## demi-tour quand `graduations` est un multiple de 10.
static func dessiner_regle(
	item: CanvasItem,
	centre: Vector2,
	longueur: float,
	graduations: int,
	haut: float,
	couleur: Color
) -> void:
	var demi := Vector2(longueur / 2.0, 0.0)
	item.draw_line(centre - demi, centre + demi, couleur, 2.0, true)
	for i: int in graduations + 1:
		var x := -longueur / 2.0 + longueur * i / graduations
		var repere := haut if i % 5 == 0 else haut * 0.5
		item.draw_line(
			centre + Vector2(x, -repere), centre + Vector2(x, repere), couleur, 2.0, true
		)


## Dos de carte : panneau sombre et cadran (une règle graduée si le pack classe des grandeurs),
## identiques à l'endroit et à l'envers.
static func dessiner_dos(item: CanvasItem, rect: Rect2, rayon_coins: int) -> void:
	var accent_clair := accent().lightened(0.25)
	var corps := Couleurs.secondaire().darkened(0.45)
	item.draw_style_box(boite(corps, rayon_coins, 2, Color(accent_clair, 0.45), 10), rect)
	var centre := rect.position + rect.size / 2.0
	if not Evenement.est_chronologie():
		var longueur := rect.size.x * 0.7
		var ecart := rect.size.y * 0.2
		dessiner_regle(item, centre, longueur, 10, 14.0, Color(accent_clair, 0.6))
		for sens: float in [-1.0, 1.0]:
			var bord := centre + Vector2(0.0, ecart * sens)
			dessiner_regle(item, bord, longueur, 10, 7.0, Color(accent_clair, 0.3))
		item.draw_line(centre - Vector2(0, 24), centre + Vector2(0, 24), OR, 2.0, true)
		item.draw_circle(centre, 4.0, OR, true, -1, true)
		return
	var rayon := rect.size.x * 0.32
	item.draw_circle(centre, rayon, Color(accent_clair, 0.35), false, 2.0, true)
	for i: int in 12:
		var direction := Vector2.from_angle(TAU * i / 12.0)
		item.draw_line(
			centre + direction * (rayon - 3.0),
			centre + direction * (rayon - (9.0 if i % 3 == 0 else 5.0)),
			Color(accent_clair, 0.6),
			2.0,
			true
		)
	var arc := Color(accent_clair, 0.5)
	for demi_tour: float in [0.0, PI]:
		item.draw_arc(
			centre, rayon + 8.0, demi_tour - PI * 0.8, demi_tour - PI * 0.2, 32, arc, 3.0, true
		)
		var aiguille := Vector2(rayon * 0.5, -rayon * 0.35).rotated(demi_tour)
		item.draw_line(centre, centre + aiguille, OR, 2.0, true)
	item.draw_circle(centre, 3.5, OR, true, -1, true)


## Police des titres, boutons, noms et chiffres : celle de la charte, sinon une police
## système moderne, sinon celle de Godot.
static func police_titres() -> Font:
	if _titres == null:
		var charte := Couleurs.police_titres()
		if charte != null:
			_titres = charte
		else:
			var systeme := SystemFont.new()
			systeme.font_names = PackedStringArray(POLICES_TITRES)
			systeme.font_weight = 600
			systeme.fallbacks = [_police_godot()]
			_titres = systeme
	return _titres


## Police des titres avec des lettres espacées (grands titres, boutons).
static func police_titres_espacee(espacement: int) -> Font:
	if not _titres_espaces.has(espacement):
		var variation := FontVariation.new()
		variation.base_font = police_titres()
		variation.spacing_glyph = espacement
		_titres_espaces[espacement] = variation
	return _titres_espaces[espacement]


## Police des textes (cartes, consignes), en demi-gras.
static func police_texte() -> Font:
	if _texte == null:
		var variation := FontVariation.new()
		variation.base_font = _police_godot()
		variation.variation_embolden = 0.35
		_texte = variation
	return _texte


## Label de texte (contenu du pack, jamais traduit par Godot).
static func label(
	taille: int, alignement := HORIZONTAL_ALIGNMENT_CENTER, couleur := Color.WHITE
) -> Label:
	var resultat := Textes.label(taille, alignement)
	resultat.add_theme_font_override("font", police_texte())
	resultat.add_theme_color_override("font_color", couleur)
	return resultat


## Label de titre : une ligne, en majuscules, lettres espacées.
static func titre(
	taille: int, alignement := HORIZONTAL_ALIGNMENT_CENTER, couleur := Color.WHITE, espacement := 2
) -> Label:
	var resultat := Textes.label(taille, alignement)
	resultat.add_theme_font_override("font", police_titres_espacee(espacement))
	resultat.add_theme_color_override("font_color", couleur)
	resultat.uppercase = true
	resultat.autowrap_mode = TextServer.AUTOWRAP_OFF
	return resultat


## Boîte arrondie : fond, bord et ombre (ou halo coloré).
static func boite(
	fond: Color,
	rayon: int,
	epaisseur := 0,
	couleur_bord := BORD,
	ombre := 0,
	couleur_ombre := Color(0, 0, 0, 0.45)
) -> StyleBoxFlat:
	var resultat := StyleBoxFlat.new()
	resultat.bg_color = fond
	resultat.set_corner_radius_all(rayon)
	resultat.set_border_width_all(epaisseur)
	resultat.border_color = couleur_bord
	resultat.shadow_size = ombre
	resultat.shadow_color = couleur_ombre
	resultat.anti_aliasing = true
	resultat.corner_detail = 12
	return resultat


## Panneau standard : fond sombre translucide, bord discret, ombre douce.
static func panneau(rayon := 24) -> StyleBoxFlat:
	return boite(PANNEAU, rayon, 2, BORD, 22)


## Fond d'écran : l'image du pack, assombrie sur les bords pour faire ressortir le jeu.
static func ajouter_fond(parent: Control, emplacement: String) -> void:
	var image := TextureRect.new()
	image.texture = Content.image(emplacement)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(image)
	Textes.placer(image, Rect2(0, 0, 1920, 1080))
	var voile := TextureRect.new()
	var degrade := Gradient.new()
	degrade.set_color(0, Color(0.01, 0.02, 0.06, 0.35))
	degrade.set_color(1, Color(0.01, 0.02, 0.06, 0.85))
	var texture := GradientTexture2D.new()
	texture.gradient = degrade
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.05, 1.05)
	texture.width = 256
	texture.height = 144
	voile.texture = texture
	voile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	voile.stretch_mode = TextureRect.STRETCH_SCALE
	voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(voile)
	Textes.placer(voile, Rect2(0, 0, 1920, 1080))


## Point lumineux flou (particules, halos).
static func point_lumineux() -> Texture2D:
	if _point == null:
		var degrade := Gradient.new()
		degrade.set_color(0, Color(1, 1, 1, 1))
		degrade.set_color(1, Color(1, 1, 1, 0))
		var texture := GradientTexture2D.new()
		texture.gradient = degrade
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(1.0, 0.5)
		texture.width = 64
		texture.height = 64
		_point = texture
	return _point


## Dessine un pictogramme au trait dans `rect` : « valider », « refuser », « maison »,
## « plus », « retour ». Les traits ont des bouts arrondis.
static func dessiner_symbole(
	item: CanvasItem, nom: String, rect: Rect2, couleur: Color, epaisseur: float
) -> void:
	var points: Array[PackedVector2Array] = []
	match nom:
		"valider":
			points.append(
				_traits(rect, [Vector2(0.2, 0.52), Vector2(0.42, 0.74), Vector2(0.8, 0.3)])
			)
		"refuser":
			points.append(_traits(rect, [Vector2(0.24, 0.24), Vector2(0.76, 0.76)]))
			points.append(_traits(rect, [Vector2(0.76, 0.24), Vector2(0.24, 0.76)]))
		"plus":
			points.append(_traits(rect, [Vector2(0.5, 0.2), Vector2(0.5, 0.8)]))
			points.append(_traits(rect, [Vector2(0.2, 0.5), Vector2(0.8, 0.5)]))
		"maison":
			(
				points
				. append(
					_traits(
						rect,
						[
							Vector2(0.14, 0.5),
							Vector2(0.5, 0.16),
							Vector2(0.86, 0.5),
						]
					)
				)
			)
			(
				points
				. append(
					_traits(
						rect,
						[
							Vector2(0.26, 0.42),
							Vector2(0.26, 0.84),
							Vector2(0.74, 0.84),
							Vector2(0.74, 0.42),
						]
					)
				)
			)
		"retour":
			points.append(
				_traits(rect, [Vector2(0.62, 0.2), Vector2(0.32, 0.5), Vector2(0.62, 0.8)])
			)
	for ligne: PackedVector2Array in points:
		item.draw_polyline(ligne, couleur, epaisseur, true)
		for bout: Vector2 in [ligne[0], ligne[ligne.size() - 1]]:
			item.draw_circle(bout, epaisseur / 2.0, couleur, true, -1.0, true)


static func _traits(rect: Rect2, relatifs: Array[Vector2]) -> PackedVector2Array:
	var resultat := PackedVector2Array()
	for relatif: Vector2 in relatifs:
		resultat.append(rect.position + relatif * rect.size)
	return resultat


static func _police_godot() -> Font:
	var police := ThemeDB.get_default_theme().default_font
	return police if police != null else ThemeDB.fallback_font
