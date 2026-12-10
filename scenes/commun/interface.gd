class_name Interface
extends RefCounted
## Images et polices de l'interface d'origine (Chronomania v1.17), communes à tous les thèmes.
## Elles font partie du jeu, pas du contenu : tools/extraire_interface.py les a reprises du
## projet Unity. Aucune ne contient de texte : les textes viennent du pack.

const DOSSIER := "res://scenes/commun/interface/"
const POLICE_DIGITALE := "res://scenes/commun/polices/open24_display.ttf"
## Couleur des textes « digitaux » (noms, points, dates) de l'ancien jeu.
const BLANC_DIGITAL := Color("#e8f1ff")

static var _digitale: Font
static var _grasse: Font


static func image(nom: String) -> Texture2D:
	return load(DOSSIER + nom + ".png") as Texture2D


## Police d'afficheur digital : noms, points, dates, boutons. Les lettres qu'elle n'a pas
## (¿, ¡…) sont prises dans la police du texte.
static func police_digitale() -> Font:
	if _digitale == null:
		var police := load(POLICE_DIGITALE) as FontFile
		if police == null:
			return police_grasse()
		police.fallbacks = [_police_texte()]
		_digitale = police
	return _digitale


## Police du texte en gras : textes des cartes et des places.
static func police_grasse() -> Font:
	if _grasse == null:
		var variation := FontVariation.new()
		variation.base_font = _police_texte()
		variation.variation_embolden = 0.7
		_grasse = variation
	return _grasse


## Label en police digitale, en majuscules (comme les textes de l'ancien jeu).
static func label_digital(taille: int, alignement := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var resultat := Textes.label(taille, alignement)
	resultat.add_theme_font_override("font", police_digitale())
	resultat.add_theme_color_override("font_color", BLANC_DIGITAL)
	resultat.uppercase = true
	resultat.autowrap_mode = TextServer.AUTOWRAP_OFF
	return resultat


## Label en police grasse, blanc avec une ombre légère.
static func label_gras(taille: int, alignement := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var resultat := Textes.label(taille, alignement)
	resultat.add_theme_font_override("font", police_grasse())
	resultat.add_theme_color_override("font_color", Color.WHITE)
	resultat.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	resultat.add_theme_constant_override("shadow_offset_x", 1)
	resultat.add_theme_constant_override("shadow_offset_y", 1)
	return resultat


## Image posée dans un rectangle, sans capter le toucher.
static func texture(nom: String, rect: Rect2, garder_proportions := false) -> TextureRect:
	var resultat := TextureRect.new()
	resultat.texture = image(nom)
	resultat.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	resultat.stretch_mode = (
		TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if garder_proportions
		else TextureRect.STRETCH_SCALE
	)
	resultat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Textes.placer(resultat, rect)
	return resultat


static func _police_texte() -> Font:
	var police := ThemeDB.get_default_theme().default_font
	return police if police != null else ThemeDB.fallback_font
