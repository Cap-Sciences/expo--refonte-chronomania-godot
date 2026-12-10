class_name BoutonTactile
extends Control
## Bouton pour une table tactile : chaque bouton suit son propre doigt, donc plusieurs
## joueurs peuvent toucher en même temps (le Button de Godot ne suit qu'un doigt, émulé en
## souris). Le bouton suit la rotation de ses parents : un joueur assis en face le voit à
## l'endroit.
##
## Aspects :
## - « plein » : pilule de la couleur d'accent, texte en police de titres ;
## - « discret » : pilule translucide (Précédent…) ;
## - « carte » : grande carte translucide (choix de la langue, de la difficulté) ;
## - rond avec un pictogramme (✓, ✗, ?, maison, +), voir symbole().
## Le texte est un identifiant du groupe `interface` (traduit par Godot), sauf si `traduire`
## vaut false.

signal appuye

## Bouton mis en avant (vote choisi).
var selectionne := false:
	set(valeur):
		selectionne = valeur
		queue_redraw()
## Zone sensible agrandie autour du bouton (doigts sur une table : les boutons sont petits).
var marge_toucher := 0.0
## « plein », « discret » ou « carte ».
var aspect := "plein":
	set(valeur):
		aspect = valeur
		queue_redraw()

var _label := Label.new()
var _doigt := -1
var _symbole := ""
var _couleur_symbole := Color.WHITE


func _init(texte := "", taille_police := 30, traduire := true) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.text = texte
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.uppercase = true
	_label.clip_text = true
	_label.add_theme_font_override("font", Style.police_titres_espacee(3))
	_label.add_theme_font_size_override("font_size", taille_police)
	_label.add_theme_color_override("font_color", Color.WHITE)
	if not traduire:
		_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(_label)
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Bouton rond avec un pictogramme dessiné (voir Style.dessiner_symbole), ou « ? » pour
## l'indice.
static func symbole(nom: String, couleur: Color) -> BoutonTactile:
	var bouton := BoutonTactile.new("?" if nom == "indice" else "", 44, false)
	bouton._symbole = nom
	bouton._couleur_symbole = couleur
	bouton.marge_toucher = 14.0
	return bouton


func set_texte(texte: String) -> void:
	_label.text = texte


## Couleur d'un bouton rond.
func colorer(couleur: Color) -> void:
	_couleur_symbole = couleur
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventScreenTouch:
		return
	var toucher := event as InputEventScreenTouch
	var zone := Rect2(Vector2.ZERO, size).grow(marge_toucher)
	var dedans := zone.has_point(Textes.position_locale(self, event))
	if toucher.pressed and dedans and _doigt < 0:
		_doigt = toucher.index
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif not toucher.pressed and toucher.index == _doigt:
		_doigt = -1
		queue_redraw()
		get_viewport().set_input_as_handled()
		if dedans:
			appuye.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_doigt = -1


func _draw() -> void:
	var appui := _doigt >= 0
	# Bouton enfoncé : légèrement plus petit.
	if appui:
		draw_set_transform(size * 0.025, 0.0, Vector2.ONE * 0.95)
	if not _symbole.is_empty():
		_dessiner_rond(appui)
		return
	var rect := Rect2(Vector2.ZERO, size)
	match aspect:
		"discret":
			var fond := Color(1, 1, 1, 0.16 if appui else 0.08)
			draw_style_box(Style.boite(fond, int(size.y / 2.0), 2, Color(1, 1, 1, 0.3)), rect)
		"carte":
			var bord := Style.accent() if selectionne else Color(1, 1, 1, 0.22)
			var fond := Color(1, 1, 1, 0.14 if appui else 0.07)
			draw_style_box(Style.boite(fond, 28, 2, bord, 18), rect)
		_:
			var couleur := Style.accent().darkened(0.25) if appui else Style.accent()
			var halo := Color(Style.accent(), 0.45)
			draw_style_box(
				Style.boite(couleur, int(size.y / 2.0), 2, couleur.lightened(0.35), 18, halo), rect
			)


## Bouton rond : anneau et fond teinté, plein quand il est choisi ; pictogramme blanc.
func _dessiner_rond(appui: bool) -> void:
	var centre := size / 2.0
	var rayon := minf(size.x, size.y) / 2.0
	var plein := selectionne or appui
	draw_circle(centre, rayon, Color(_couleur_symbole, 0.95 if plein else 0.16), true, -1, true)
	draw_circle(centre, rayon - 1.5, _couleur_symbole, false, 3.0, true)
	if _symbole == "indice":
		return
	var cote := rayon * 1.1
	var zone := Rect2(centre - Vector2(cote, cote) / 2.0, Vector2(cote, cote))
	Style.dessiner_symbole(self, _symbole, zone, Color.WHITE, maxf(3.0, rayon * 0.14))
