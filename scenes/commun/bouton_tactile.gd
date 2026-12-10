class_name BoutonTactile
extends Control
## Bouton pour une table tactile : chaque bouton suit son propre doigt, donc plusieurs
## joueurs peuvent toucher en même temps (le Button de Godot ne suit qu'un doigt, émulé en
## souris). Le bouton suit la rotation de ses parents : un joueur assis en face le voit à
## l'endroit.
##
## Deux aspects, repris de l'ancien jeu :
## - bouton texte : pilule bleue en dégradé, texte en police digitale. Le texte est un
##   identifiant du groupe `interface` (traduit par Godot), sauf si `traduire` vaut false ;
## - bouton image : une icône (✓, ✗, ?, drapeau…), avec une variante quand il est choisi.

signal appuye

## Bouton mis en avant (vote choisi, langue active).
var selectionne := false:
	set(valeur):
		selectionne = valeur
		queue_redraw()
## Zone sensible agrandie autour du bouton (doigts sur une table : les icônes sont petites).
var marge_toucher := 0.0

var _label := Label.new()
var _doigt := -1
var _icone: Texture2D
var _icone_choisie: Texture2D
var _fond := StyleBoxTexture.new()


func _init(texte := "", taille_police := 30, traduire := true) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.text = texte
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.uppercase = true
	_label.add_theme_font_override("font", Interface.police_digitale())
	_label.add_theme_font_size_override("font_size", taille_police)
	_label.add_theme_color_override("font_color", Interface.BLANC_DIGITAL)
	if not traduire:
		_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(_label)
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fond.texture = Interface.image("bouton")
	_fond.set_texture_margin_all(30)
	_fond.texture_margin_left = 40
	_fond.texture_margin_right = 40


## Bouton image : `icone`, et `icone_choisie` quand il est sélectionné.
static func image(icone: Texture2D, icone_choisie: Texture2D = null) -> BoutonTactile:
	var bouton := BoutonTactile.new()
	bouton._icone = icone
	bouton._icone_choisie = icone_choisie
	bouton.marge_toucher = 14.0
	return bouton


func set_texte(texte: String) -> void:
	_label.text = texte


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
	var appui := Color(0.75, 0.75, 0.75) if _doigt >= 0 else Color.WHITE
	if _icone != null:
		var icone := _icone_choisie if selectionne and _icone_choisie != null else _icone
		draw_texture_rect(icone, _cadre_icone(icone.get_size()), false, appui)
		return
	draw_style_box(_fond, Rect2(Vector2.ZERO, size))
	if _doigt >= 0:
		var voile := StyleBoxFlat.new()
		voile.bg_color = Color(0, 0, 0, 0.3)
		voile.set_corner_radius_all(int(minf(size.y / 2.0, 20.0)))
		draw_style_box(voile, Rect2(Vector2.ZERO, size).grow(-3))


## L'icône garde ses proportions, centrée dans le bouton.
func _cadre_icone(taille_icone: Vector2) -> Rect2:
	var echelle := minf(size.x / taille_icone.x, size.y / taille_icone.y)
	var taille := taille_icone * echelle
	return Rect2((size - taille) / 2.0, taille)
