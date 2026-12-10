class_name Carte
extends Control
## Une carte événement, au format de l'ancien jeu : la face de la catégorie (debout), un bord
## blanc arrondi, l'événement écrit en haut (tête-bêche) et en bas, la date dans les deux
## bandes blanches. En main, elle se lit depuis la place du joueur et se déplace au doigt ;
## sur la frise, elle se lit des deux côtés de la table.

signal lachee(carte: Carte)

## Proportions de la face d'origine (360 × 614).
const TAILLE := Vector2(186, 318)
## Carte en main : 213 px de haut, comme dans l'ancien jeu (sous le minuteur).
const ECHELLE_MAIN := 0.67
const ECHELLE_TENUE := 1.05
const BORD := 4.0
const RAYON := 12
## Zones de la face (repère de la carte), relevées sur les textures de l'ancien jeu.
const TEXTE_HAUT := Rect2(9, 5, 168, 51)
const DATE_HAUT := Rect2(10, 57, 98, 21)
const DATE_BAS := Rect2(78, 240, 98, 21)
const TEXTE_BAS := Rect2(9, 262, 168, 51)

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
var _masque := Control.new()
var _image := TextureRect.new()
var _bord := Control.new()
var _texte_haut := Interface.label_gras(15)
var _texte_bas := Interface.label_gras(15)
var _date_haut := Interface.label_digital(20, HORIZONTAL_ALIGNMENT_LEFT)
var _date_bas := Interface.label_digital(20, HORIZONTAL_ALIGNMENT_RIGHT)
var _resultat := TextureRect.new()
var _etoiles := CPUParticles2D.new()


func _init(carte: Evenement) -> void:
	evenement = carte
	size = TAILLE
	pivot_offset = TAILLE / 2.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# La face est découpée aux coins arrondis du bord blanc.
	_masque.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	_masque.draw.connect(_dessiner_masque)
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bord.draw.connect(_dessiner_bord)
	for date: Label in [_date_haut, _date_bas]:
		date.uppercase = false
		date.add_theme_color_override("font_color", Color("#111111"))
	_resultat.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_resultat.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_resultat.visible = false
	for enfant: Control in [_masque, _bord, _texte_haut, _texte_bas, _date_haut, _date_bas]:
		enfant.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(enfant)
	_masque.add_child(_image)
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_resultat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_resultat)
	Textes.placer(_masque, Rect2(Vector2.ZERO, TAILLE))
	Textes.placer(_image, Rect2(Vector2.ZERO, TAILLE))
	Textes.placer(_bord, Rect2(Vector2.ZERO, TAILLE))
	Textes.placer(_texte_haut, TEXTE_HAUT)
	Textes.placer(_texte_bas, TEXTE_BAS)
	Textes.placer(_date_haut, DATE_HAUT)
	Textes.placer(_date_bas, DATE_BAS)
	Textes.placer(_resultat, Rect2(TAILLE / 2.0 - Vector2(85, 85), Vector2(170, 170)))
	_resultat.pivot_offset = Vector2(85, 85)
	# Ce qui est en haut de la carte se lit depuis l'autre côté de la table.
	for haut: Label in [_texte_haut, _date_haut]:
		haut.pivot_offset = haut.size / 2.0
		haut.rotation = PI
	_preparer_etoiles()


func _ready() -> void:
	_image.texture = evenement.illustration()
	_disposer()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_rafraichir()


func _process(_delta: float) -> void:
	_etoiles.global_position = centre_global()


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
				_etoiles.emitting = true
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


## Grand rond vert (bien placée) ou orange (mal placée), comme dans l'ancien jeu.
func montrer_resultat(bien_placee: bool) -> void:
	_resultat.texture = Interface.image("resultat_vrai" if bien_placee else "resultat_faux")
	_resultat.visible = true
	_resultat.scale = Vector2.ONE * 0.3
	_resultat.modulate.a = 0.0
	var apparition := create_tween().set_parallel().set_trans(Tween.TRANS_BACK)
	apparition.set_ease(Tween.EASE_OUT)
	apparition.tween_property(_resultat, "scale", Vector2.ONE, 0.35)
	apparition.tween_property(_resultat, "modulate:a", 0.95, 0.2)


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
	_etoiles.emitting = false


func _arreter_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


func _disposer() -> void:
	# En main, l'événement n'est écrit qu'en bas : le joueur le lit depuis sa place.
	_texte_haut.visible = _sur_frise
	_rafraichir()


func _rafraichir() -> void:
	var texte := evenement.texte()
	_texte_haut.text = texte
	_texte_bas.text = texte
	var date := evenement.date() if _date_visible else ""
	_date_haut.text = date
	_date_bas.text = date
	for label: Label in [_texte_haut, _texte_bas]:
		Textes.ajuster(label, 15, 9)
	for label: Label in [_date_haut, _date_bas]:
		Textes.ajuster(label, 20, 11)


func _dessiner_masque() -> void:
	var forme := StyleBoxFlat.new()
	forme.bg_color = Color.WHITE
	forme.set_corner_radius_all(RAYON)
	_masque.draw_style_box(forme, Rect2(Vector2.ZERO, TAILLE))


func _dessiner_bord() -> void:
	var bord := StyleBoxFlat.new()
	bord.draw_center = false
	bord.set_corner_radius_all(RAYON)
	bord.set_border_width_all(int(BORD))
	bord.border_color = Color.WHITE
	bord.anti_aliasing = true
	_bord.draw_style_box(bord, Rect2(Vector2.ZERO, TAILLE))


## Étoiles lumineuses qui suivent la carte tenue (effet de l'ancien jeu).
func _preparer_etoiles() -> void:
	_etoiles.texture = Interface.image("etoile")
	_etoiles.emitting = false
	_etoiles.amount = 18
	_etoiles.lifetime = 0.8
	_etoiles.local_coords = false
	_etoiles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_etoiles.emission_rect_extents = TAILLE / 2.0
	_etoiles.direction = Vector2.ZERO
	_etoiles.spread = 180.0
	_etoiles.gravity = Vector2.ZERO
	_etoiles.initial_velocity_min = 10.0
	_etoiles.initial_velocity_max = 40.0
	_etoiles.scale_amount_min = 0.25
	_etoiles.scale_amount_max = 0.6
	var fondu := Gradient.new()
	fondu.set_color(0, Color(1, 1, 1, 0.9))
	fondu.set_color(1, Color(1, 1, 1, 0.0))
	_etoiles.color_ramp = fondu
	_etoiles.show_behind_parent = true
	add_child(_etoiles)
