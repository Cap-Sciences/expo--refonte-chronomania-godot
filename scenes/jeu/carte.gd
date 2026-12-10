class_name Carte
extends Control
## Une carte événement : panneau sombre arrondi, l'illustration de la catégorie au centre,
## la date dans deux pastilles dorées (une par côté de la table) et l'événement écrit en bas,
## et en haut tête-bêche quand la carte est sur la frise. En main, elle se lit depuis la place
## du joueur et se déplace au doigt.

signal lachee(carte: Carte)

const TAILLE := Vector2(186, 318)
## Carte en main : 213 px de haut (elle tient sous le minuteur de la place).
const ECHELLE_MAIN := 0.67
const ECHELLE_TENUE := 1.05
const RAYON := 16
## Zones de la carte. Les pastilles de date chevauchent les bords de l'illustration.
const TEXTE_HAUT := Rect2(10, 6, 166, 54)
const DATE_HAUT := Rect2(46, 62, 94, 26)
const IMAGE := Rect2(10, 74, 166, 170)
const DATE_BAS := Rect2(46, 230, 94, 26)
const TEXTE_BAS := Rect2(10, 258, 166, 54)
## Motif central des faces de catégorie (format du schéma : 360 × 614), sans les bandes.
const MOTIF := Rect2(23, 151, 314, 314)

var evenement: Evenement
## Calque où la carte se déplace (plein écran, sans rotation).
var couche: Control
var deplacable := false:
	set(valeur):
		deplacable = valeur
		if not valeur:
			_lacher_doigt()

var _doigt := -1
var _prise := Vector2.ZERO
var _tween: Tween
var _sur_frise := false
var _date_visible := false
var _bien_placee := false
var _masque := Control.new()
## Pastilles des dates, par-dessus l'illustration.
var _pastilles := Control.new()
var _image := TextureRect.new()
var _texte_haut := Style.label(15)
var _texte_bas := Style.label(15)
var _date_haut := Style.titre(19, HORIZONTAL_ALIGNMENT_CENTER, Color("#241a00"), 1)
var _date_bas := Style.titre(19, HORIZONTAL_ALIGNMENT_CENTER, Color("#241a00"), 1)
var _resultat := Control.new()
var _lueurs := CPUParticles2D.new()


func _init(carte: Evenement) -> void:
	evenement = carte
	size = TAILLE
	pivot_offset = TAILLE / 2.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# L'illustration est découpée aux coins arrondis de son cadre.
	_masque.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_masque.draw.connect(_dessiner_masque)
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_resultat.visible = false
	_resultat.draw.connect(_dessiner_resultat)
	_pastilles.draw.connect(_dessiner_pastilles)
	for enfant: Control in [
		_masque, _pastilles, _texte_haut, _texte_bas, _date_haut, _date_bas, _resultat
	]:
		enfant.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(enfant)
	_masque.add_child(_image)
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Textes.placer(_masque, IMAGE)
	Textes.placer(_pastilles, Rect2(Vector2.ZERO, TAILLE))
	Textes.placer(_image, Rect2(Vector2.ZERO, IMAGE.size))
	Textes.placer(_texte_haut, TEXTE_HAUT)
	Textes.placer(_texte_bas, TEXTE_BAS)
	Textes.placer(_date_haut, DATE_HAUT)
	Textes.placer(_date_bas, DATE_BAS)
	Textes.placer(_resultat, Rect2(TAILLE / 2.0 - Vector2(70, 70), Vector2(140, 140)))
	_resultat.pivot_offset = Vector2(70, 70)
	# Ce qui est en haut de la carte se lit depuis l'autre côté de la table.
	for haut: Label in [_texte_haut, _date_haut]:
		haut.pivot_offset = haut.size / 2.0
		haut.rotation = PI
	_preparer_lueurs()


func _ready() -> void:
	_image.texture = _motif(evenement.illustration())
	_disposer()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_rafraichir()


func _process(_delta: float) -> void:
	_lueurs.global_position = centre_global()


func _input(event: InputEvent) -> void:
	if not deplacable or couche == null:
		return
	if event is InputEventScreenTouch:
		var toucher := event as InputEventScreenTouch
		if toucher.pressed and _doigt < 0:
			var local := Textes.position_locale(self, event)
			if Rect2(Vector2.ZERO, size).grow(24).has_point(local):
				_doigt = toucher.index
				_arreter_tween()
				_prise = Textes.position_locale(couche, event) - position
				scale = Vector2.ONE * ECHELLE_TENUE
				_lueurs.emitting = true
				queue_redraw()
				get_viewport().set_input_as_handled()
		elif not toucher.pressed and toucher.index == _doigt:
			_lacher_doigt()
			get_viewport().set_input_as_handled()
			lachee.emit(self)
	elif event is InputEventScreenDrag and (event as InputEventScreenDrag).index == _doigt:
		position = Textes.position_locale(couche, event) - _prise
		get_viewport().set_input_as_handled()


## Vrai tant qu'un doigt tient la carte.
func est_tenue() -> bool:
	return _doigt >= 0


## Centre de la carte, en coordonnées globales.
func centre_global() -> Vector2:
	return get_global_transform() * (TAILLE / 2.0)


## Carte en main (lue depuis la place du joueur) ou sur la frise (lue des deux côtés).
func mode_frise(sur_frise: bool) -> void:
	_sur_frise = sur_frise
	if is_node_ready():
		_disposer()


func reveler_date(montrer := true) -> void:
	_date_visible = montrer
	_rafraichir()


## Grande pastille verte ✓ (bien placée) ou rouge ✗ (mal placée), qui apparaît en rebond.
func montrer_resultat(bien_placee: bool) -> void:
	_bien_placee = bien_placee
	_resultat.queue_redraw()
	_resultat.visible = true
	_resultat.scale = Vector2.ONE * 0.3
	_resultat.modulate.a = 0.0
	var apparition := create_tween().set_parallel().set_trans(Tween.TRANS_BACK)
	apparition.set_ease(Tween.EASE_OUT)
	apparition.tween_property(_resultat, "scale", Vector2.ONE, 0.35)
	apparition.tween_property(_resultat, "modulate:a", 1.0, 0.2)


func cacher_resultat() -> void:
	_resultat.visible = false


## Place la carte au centre `centre` (coordonnées de son parent), avec animation si `duree` > 0.
func aller_vers(centre: Vector2, angle: float, echelle: float, duree := 0.3) -> void:
	aller_a(centre - TAILLE / 2.0, angle, echelle, duree)


## Place le coin de la carte en `cible` (coordonnées de son parent).
func aller_a(cible: Vector2, angle: float, echelle: float, duree := 0.3) -> void:
	_arreter_tween()
	if duree <= 0.0:
		position = cible
		rotation = angle
		scale = Vector2.ONE * echelle
		return
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC)
	_tween.set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "position", cible, duree)
	_tween.tween_property(self, "rotation", angle, duree)
	_tween.tween_property(self, "scale", Vector2.ONE * echelle, duree)


func disparaitre() -> void:
	deplacable = false
	_arreter_tween()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, 0.4)
	_tween.tween_callback(queue_free)


func _lacher_doigt() -> void:
	_doigt = -1
	_lueurs.emitting = false
	queue_redraw()


func _arreter_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


func _disposer() -> void:
	# En main, l'événement n'est écrit qu'en bas : le joueur le lit depuis sa place.
	_texte_haut.visible = _sur_frise
	_date_haut.visible = _sur_frise
	_rafraichir()


func _rafraichir() -> void:
	var texte := evenement.texte()
	_texte_haut.text = texte
	_texte_bas.text = texte
	# Date cachée : la pastille reste, avec un point d'interrogation discret.
	var date := evenement.date() if _date_visible else "?"
	for label: Label in [_date_haut, _date_bas]:
		label.text = date
		label.add_theme_color_override(
			"font_color", Color("#241a00") if _date_visible else Style.TEXTE_DOUX
		)
		Textes.ajuster(label, 19, 10)
	for label: Label in [_texte_haut, _texte_bas]:
		Textes.ajuster(label, 15, 9)
	queue_redraw()
	_pastilles.queue_redraw()


## Corps de la carte : ombre, panneau, liseré lumineux quand elle est tenue.
func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, TAILLE)
	var tenue := _doigt >= 0
	var corps := Couleurs.secondaire().darkened(0.45)
	var bord := Color(Style.accent(), 0.9) if tenue else Color(1, 1, 1, 0.2)
	var ombre := Color(Style.accent(), 0.5) if tenue else Color(0, 0, 0, 0.5)
	draw_style_box(Style.boite(corps, RAYON, 2, bord, 16 if tenue else 10, ombre), rect)
	# Reflet en haut de la carte.
	var reflet := Style.boite(Color(1, 1, 1, 0.04), RAYON)
	reflet.corner_radius_bottom_left = 0
	reflet.corner_radius_bottom_right = 0
	draw_style_box(reflet, Rect2(2, 2, TAILLE.x - 4, TAILLE.y * 0.4))


## Pastilles des dates : dorées quand la date est révélée, sombres sinon.
func _dessiner_pastilles() -> void:
	for pastille: Rect2 in [DATE_HAUT, DATE_BAS]:
		if pastille == DATE_HAUT and not _sur_frise:
			continue
		var fond := Style.OR if _date_visible else Couleurs.secondaire().darkened(0.2)
		var contour := Style.OR.lightened(0.3) if _date_visible else Color(1, 1, 1, 0.25)
		_pastilles.draw_style_box(Style.boite(fond, 13, 2, contour, 6), pastille)


func _dessiner_masque() -> void:
	var forme := Style.boite(Color.WHITE, 12)
	_masque.draw_style_box(forme, Rect2(Vector2.ZERO, IMAGE.size))


## Pastille du résultat : disque coloré, anneau blanc, pictogramme ✓ ou ✗.
func _dessiner_resultat() -> void:
	var centre := Vector2(70, 70)
	var couleur := Couleurs.succes() if _bien_placee else Couleurs.erreur()
	_resultat.draw_circle(centre, 68, Color(couleur, 0.35), true, -1, true)
	_resultat.draw_circle(centre, 56, couleur, true, -1, true)
	_resultat.draw_circle(centre, 56, Color.WHITE, false, 4.0, true)
	var symbole := "valider" if _bien_placee else "refuser"
	Style.dessiner_symbole(_resultat, symbole, Rect2(36, 36, 68, 68), Color.WHITE, 10.0)


## Motif central de la face de catégorie (sans les bandes de l'ancien format).
func _motif(face: Texture2D) -> Texture2D:
	if face == null:
		return null
	var echelle := face.get_size() / Vector2(360, 614)
	var decoupe := AtlasTexture.new()
	decoupe.atlas = face
	decoupe.region = Rect2(MOTIF.position * echelle, MOTIF.size * echelle)
	return decoupe


## Lueurs qui suivent la carte tenue.
func _preparer_lueurs() -> void:
	_lueurs.texture = Style.point_lumineux()
	_lueurs.emitting = false
	_lueurs.amount = 24
	_lueurs.lifetime = 0.9
	_lueurs.local_coords = false
	_lueurs.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_lueurs.emission_rect_extents = TAILLE / 2.0
	_lueurs.direction = Vector2.ZERO
	_lueurs.spread = 180.0
	_lueurs.gravity = Vector2.ZERO
	_lueurs.initial_velocity_min = 10.0
	_lueurs.initial_velocity_max = 40.0
	_lueurs.scale_amount_min = 0.15
	_lueurs.scale_amount_max = 0.4
	var fondu := Gradient.new()
	fondu.set_color(0, Color(Style.accent().lightened(0.4), 0.9))
	fondu.set_color(1, Color(Style.accent(), 0.0))
	_lueurs.color_ramp = fondu
	_lueurs.show_behind_parent = true
	add_child(_lueurs)
