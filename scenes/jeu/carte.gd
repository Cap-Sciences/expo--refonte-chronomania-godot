class_name Carte
extends Control
## Une carte événement, dessinée comme une carte à jouer : elle est la même à l'endroit et à
## l'envers, pour se lire des deux côtés de la table.
## - le fond prend la couleur de sa famille au centre et s'assombrit vers les deux bouts ;
## - le dessin est répété tête-bêche ;
## - le nom de la famille, la date et l'événement sont écrits des deux côtés ;
## - le liseret dit la difficulté, comme la rareté dans les jeux de cartes (argent, bleu,
##   violet) ;
## - un reflet brillant la traverse quand on la prend, qu'elle se retourne ou qu'elle se pose.
##
## Animation : la carte se dessine dans un « visuel » séparé de sa position. Il s'incline
## selon la vitesse (la carte traîne un peu derrière le doigt), se soulève quand on la tient
## (plus grande, ombre plus loin), respire doucement en main, se retourne quand on la pioche
## et rebondit quand elle se pose.

signal lachee(carte: Carte)

const TAILLE := Vector2(186, 318)
## Carte en main : à sa taille réelle, comme sur la frise (la place lui réserve sa hauteur).
const ECHELLE_MAIN := 1.0
const RAYON := 18
## Zones de la carte, symétriques par rapport à son centre.
const TEXTE_HAUT := Rect2(12, 8, 162, 54)
const DATE_HAUT := Rect2(14, 64, 158, 28)
const FAMILLE_HAUT := Rect2(24, 94, 138, 15)
## Les deux exemplaires du dessin, côte à côte et décalés, entre les deux noms de famille.
const DESSIN_HAUT := Rect2(12, 109, 84, 84)
const DESSIN_BAS := Rect2(90, 125, 84, 84)
const FAMILLE_BAS := Rect2(24, 209, 138, 15)
const DATE_BAS := Rect2(14, 226, 158, 28)
const TEXTE_BAS := Rect2(12, 256, 162, 54)
## La plaque de date s'élargit avec le texte, de cette largeur à celle de DATE_HAUT ; le texte
## reste à DATE_MARGE de ses bouts en pointe.
const PLAQUE_MIN := 114.0
const DATE_MARGE := 16.0
## Inclinaison selon la vitesse (radians par pixel/seconde) et inclinaison maximale.
const INCLINAISON := 0.00042
const INCLINAISON_MAX := 0.32
const SHADER := preload("res://scenes/jeu/carte_illustration.gdshader")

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
var _date_visible := false
var _largeur_plaque := PLAQUE_MIN
var _bien_placee := false
var _face_visible := true
var _rarete := Color.WHITE
## Soulèvement (0 : posée, 1 : tenue) et vitesse lissée, pour l'inclinaison.
var _hauteur := 0.0
var _vitesse := Vector2.ZERO
var _position_avant := Vector2.ZERO
var _retournement := 1.0
var _rebond := 1.0
var _secousse := 0.0

var _ombre := Control.new()
var _visuel := Control.new()
var _face := Control.new()
var _corps := Control.new()
var _degrade := TextureRect.new()
var _filigrane := Control.new()
var _dessin_haut := TextureRect.new()
var _dessin_bas := TextureRect.new()
var _reflet := TextureRect.new()
var _cadre := Control.new()
var _dos := Control.new()
var _texte_haut := Style.label(15)
var _texte_bas := Style.label(15)
var _date_haut := Style.titre(20, HORIZONTAL_ALIGNMENT_CENTER, Color("#241a00"), 1)
var _date_bas := Style.titre(20, HORIZONTAL_ALIGNMENT_CENTER, Color("#241a00"), 1)
var _famille_haut := Style.label(11)
var _famille_bas := Style.label(11)
var _resultat := Control.new()
var _lueurs := CPUParticles2D.new()
var _eclat := CPUParticles2D.new()


func _init(carte: Evenement) -> void:
	evenement = carte
	size = TAILLE
	pivot_offset = TAILLE / 2.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rarete = Style.couleur_rarete(evenement.difficulte())
	_construire()
	_preparer_particules()


func _ready() -> void:
	var dessin := evenement.illustration()
	_dessin_haut.texture = dessin
	_dessin_bas.texture = dessin
	_degrade.texture = _degrade_vertical(evenement.couleur(Couleurs.principale()))
	_position_avant = global_position
	_rafraichir()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_rafraichir()


func _process(delta: float) -> void:
	_animer(delta)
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
				_lueurs.emitting = true
				_briller()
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


## Date révélée : les plaques deviennent dorées et les chiffres apparaissent en grossissant.
func reveler_valeur(montrer := true) -> void:
	var avant := _date_visible
	_date_visible = montrer
	_rafraichir()
	if montrer and not avant and is_inside_tree():
		for label: Label in [_date_haut, _date_bas]:
			label.scale = Vector2.ONE * 1.6
			label.modulate.a = 0.0
			var apparition := create_tween().set_parallel().set_trans(Tween.TRANS_BACK)
			apparition.set_ease(Tween.EASE_OUT)
			apparition.tween_property(label, "scale", Vector2.ONE, 0.4)
			apparition.tween_property(label, "modulate:a", 1.0, 0.2)


## Résultat : pastille ✓ verte avec une gerbe d'étincelles, ou ✗ rouge et la carte secouée.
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
	if bien_placee:
		_eclat.global_position = centre_global()
		_eclat.restart()
		_eclat.emitting = true
		_briller()
		_rebondir(1.12)
	else:
		var secousse := create_tween()
		secousse.tween_method(func(t: float) -> void: _secousse = t, 1.0, 0.0, 0.5)


func cacher_resultat() -> void:
	_resultat.visible = false


## Montre le dos sans animation (carte pas encore piochée).
func montrer_dos() -> void:
	_face_visible = false
	_face.visible = false
	_dos.visible = true


## Retourne la carte (face ou dos), après `delai` secondes : elle s'aplatit, change de côté,
## puis se redéploie, soulevée.
func retourner(face := true, delai := 0.0, duree := 0.42) -> void:
	var animation := create_tween()
	if delai > 0.0:
		animation.tween_interval(delai)
	animation.tween_method(_regler_retournement, 1.0, 0.0, duree / 2.0).set_trans(Tween.TRANS_SINE)
	animation.tween_callback(_changer_cote.bind(face))
	animation.tween_method(_regler_retournement, 0.0, 1.0, duree / 2.0).set_trans(Tween.TRANS_BACK)
	animation.set_ease(Tween.EASE_OUT)


## Tirage depuis la pioche d'une place (centre et angle de la carte en main) : la carte,
## face cachée, se soulève vers le milieu de la table, se retourne, puis revient en main.
func piocher(centre: Vector2, angle: float) -> void:
	aller_vers(centre, angle, ECHELLE_MAIN, 0.0)
	montrer_dos()
	var main := position
	var vers_table := Vector2.UP.rotated(angle) * 70.0
	_tween = create_tween().set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "position", main + vers_table, 0.3)
	_tween.parallel().tween_property(self, "scale", Vector2.ONE * 0.82, 0.3)
	_tween.tween_callback(retourner.bind(true, 0.0, 0.45))
	_tween.tween_interval(0.5)
	_tween.tween_property(self, "position", main, 0.35).set_trans(Tween.TRANS_BACK)
	_tween.parallel().tween_property(self, "scale", Vector2.ONE * ECHELLE_MAIN, 0.35)


## La carte vient de se poser : petit rebond et reflet, une fois arrivée.
func atterrir(delai := 0.3) -> void:
	var animation := create_tween()
	animation.tween_interval(delai)
	animation.tween_callback(
		func() -> void:
			_rebondir(1.07)
			_briller()
	)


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
		_position_avant = global_position
		return
	# Départ vif, arrivée douce : la carte file puis se pose.
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_QUINT)
	_tween.set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "position", cible, duree)
	_tween.tween_property(self, "rotation", angle, duree)
	_tween.tween_property(self, "scale", Vector2.ONE * echelle, duree)


func disparaitre() -> void:
	deplacable = false
	_arreter_tween()
	_tween = create_tween().set_parallel()
	_tween.tween_property(self, "modulate:a", 0.0, 0.4)
	_tween.tween_property(_visuel, "scale", Vector2.ONE * 0.7, 0.4)
	_tween.chain().tween_callback(queue_free)


# --- Animation -------------------------------------------------------------------------


## Inclinaison selon la vitesse, soulèvement, respiration en main, retournement, rebond.
func _animer(delta: float) -> void:
	if delta <= 0.0:
		return
	var deplacement := (global_position - _position_avant) / delta
	_position_avant = global_position
	_vitesse = _vitesse.lerp(deplacement, 1.0 - exp(-14.0 * delta))
	# Vitesse dans le repère de la carte : elle penche du côté où elle va.
	var locale := _vitesse.rotated(-get_global_transform().get_rotation())
	var vitesse_ecran := _vitesse.length() / maxf(scale.x, 0.01)
	var cible_angle := clampf(locale.x * INCLINAISON, -INCLINAISON_MAX, INCLINAISON_MAX)
	var tenue := _doigt >= 0
	var cible_hauteur := 1.0 if tenue else clampf(vitesse_ecran / 2500.0, 0.0, 0.6)
	_hauteur = lerpf(_hauteur, cible_hauteur, 1.0 - exp(-12.0 * delta))
	_visuel.rotation = lerpf(_visuel.rotation, cible_angle, 1.0 - exp(-10.0 * delta))
	var temps := Time.get_ticks_msec() / 1000.0
	var respiration := 0.0
	if deplacable and not tenue:
		respiration = sin(temps * 2.2) * 3.0
	var secousse := sin(temps * 60.0) * 9.0 * _secousse
	_visuel.position = Vector2(secousse, -8.0 * _hauteur + respiration)
	var agrandi := (1.0 + 0.08 * _hauteur) * _rebond
	_visuel.scale = Vector2(agrandi * _retournement, agrandi)
	_ombre.position = Vector2(6.0, 8.0 + 18.0 * _hauteur)
	_ombre.scale = Vector2(_retournement, 1.0) * (1.0 + 0.05 * _hauteur)
	_ombre.modulate.a = 0.55 + 0.25 * _hauteur
	if tenue and _reflet.modulate.a <= 0.0:
		_briller()


func _regler_retournement(valeur: float) -> void:
	_retournement = maxf(valeur, 0.001)
	_hauteur = maxf(_hauteur, 1.0 - valeur)


func _changer_cote(face: bool) -> void:
	_face_visible = face
	_face.visible = face
	_dos.visible = not face
	if face:
		_briller()


func _rebondir(force: float) -> void:
	var animation := create_tween()
	animation.tween_method(func(v: float) -> void: _rebond = v, 1.0, force, 0.09)
	(
		animation
		. tween_method(func(v: float) -> void: _rebond = v, force, 1.0, 0.35)
		. set_trans(Tween.TRANS_ELASTIC)
		. set_ease(Tween.EASE_OUT)
	)


## Reflet qui traverse la carte en diagonale.
func _briller() -> void:
	var animation := create_tween()
	_reflet.position = Vector2(-160, -60)
	_reflet.modulate.a = 1.0
	animation.tween_property(_reflet, "position", Vector2(TAILLE.x + 40, -60), 0.6).set_trans(
		Tween.TRANS_SINE
	)
	animation.tween_property(_reflet, "modulate:a", 0.0, 0.01)


func _lacher_doigt() -> void:
	_doigt = -1
	_lueurs.emitting = false


func _arreter_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


# --- Construction et dessin ------------------------------------------------------------


func _construire() -> void:
	for noeud: Control in [_ombre, _visuel, _face, _corps, _cadre, _dos, _resultat, _filigrane]:
		noeud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for image: TextureRect in [_degrade, _dessin_haut, _dessin_bas, _reflet]:
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(_ombre)
	Textes.placer(_ombre, Rect2(Vector2.ZERO, TAILLE))
	_ombre.pivot_offset = TAILLE / 2.0
	_ombre.draw.connect(_dessiner_ombre)
	add_child(_visuel)
	Textes.placer(_visuel, Rect2(Vector2.ZERO, TAILLE))
	_visuel.pivot_offset = TAILLE / 2.0
	_visuel.add_child(_face)
	Textes.placer(_face, Rect2(Vector2.ZERO, TAILLE))
	# Corps : tout ce qu'il contient est découpé à ses coins arrondis.
	_corps.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_corps.draw.connect(_dessiner_corps)
	_face.add_child(_corps)
	Textes.placer(_corps, Rect2(Vector2.ZERO, TAILLE))
	_degrade.stretch_mode = TextureRect.STRETCH_SCALE
	_corps.add_child(_degrade)
	Textes.placer(_degrade, Rect2(Vector2.ZERO, TAILLE))
	_filigrane.draw.connect(_dessiner_filigrane)
	_corps.add_child(_filigrane)
	Textes.placer(_filigrane, Rect2(Vector2.ZERO, TAILLE))
	var matiere := ShaderMaterial.new()
	matiere.shader = SHADER
	for dessin: TextureRect in [_dessin_haut, _dessin_bas]:
		dessin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		dessin.material = matiere
		_corps.add_child(dessin)
	Textes.placer(_dessin_haut, DESSIN_HAUT)
	Textes.placer(_dessin_bas, DESSIN_BAS)
	_dessin_haut.pivot_offset = DESSIN_HAUT.size / 2.0
	_dessin_haut.rotation = PI
	# Reflet : bande claire, en diagonale, ajoutée à la lumière de la carte.
	_reflet.texture = Style.reflet()
	_reflet.stretch_mode = TextureRect.STRETCH_SCALE
	_reflet.size = Vector2(90, 460)
	_reflet.rotation = 0.42
	_reflet.modulate.a = 0.0
	var additif := CanvasItemMaterial.new()
	additif.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_reflet.material = additif
	_corps.add_child(_reflet)
	_cadre.draw.connect(_dessiner_cadre)
	_face.add_child(_cadre)
	Textes.placer(_cadre, Rect2(Vector2.ZERO, TAILLE))
	var labels := [_texte_haut, _texte_bas, _date_haut, _date_bas, _famille_haut, _famille_bas]
	for label: Label in labels:
		_face.add_child(label)
	for label: Label in [_famille_haut, _famille_bas]:
		label.uppercase = true
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for label: Label in [_texte_haut, _texte_bas]:
		label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
		label.add_theme_constant_override("shadow_offset_x", 0)
		label.add_theme_constant_override("shadow_offset_y", 1)
		label.add_theme_constant_override("shadow_outline_size", 4)
	Textes.placer(_texte_haut, TEXTE_HAUT)
	Textes.placer(_texte_bas, TEXTE_BAS)
	var marge := Vector2(DATE_MARGE, 0)
	Textes.placer(_date_haut, Rect2(DATE_HAUT.position + marge, DATE_HAUT.size - marge * 2))
	Textes.placer(_date_bas, Rect2(DATE_BAS.position + marge, DATE_BAS.size - marge * 2))
	for label: Label in [_date_haut, _date_bas]:
		label.add_theme_constant_override("line_spacing", -3)
	Textes.placer(_famille_haut, FAMILLE_HAUT)
	Textes.placer(_famille_bas, FAMILLE_BAS)
	# Ce qui est en haut de la carte se lit depuis l'autre côté de la table.
	for haut: Label in [_texte_haut, _date_haut, _famille_haut]:
		haut.pivot_offset = haut.size / 2.0
		haut.rotation = PI
	_date_bas.pivot_offset = _date_bas.size / 2.0
	_dos.visible = false
	_dos.draw.connect(func() -> void: Style.dessiner_dos(_dos, Rect2(Vector2.ZERO, TAILLE), RAYON))
	_visuel.add_child(_dos)
	Textes.placer(_dos, Rect2(Vector2.ZERO, TAILLE))
	_resultat.visible = false
	_resultat.draw.connect(_dessiner_resultat)
	_visuel.add_child(_resultat)
	Textes.placer(_resultat, Rect2(TAILLE / 2.0 - Vector2(70, 70), Vector2(140, 140)))
	_resultat.pivot_offset = Vector2(70, 70)


func _rafraichir() -> void:
	var texte := evenement.texte()
	_texte_haut.text = texte
	_texte_bas.text = texte
	# Date cachée : la plaque reste, avec un point d'interrogation discret.
	var date := evenement.valeur_affichee() if _date_visible else "?"
	for label: Label in [_date_haut, _date_bas]:
		label.text = date
		label.add_theme_color_override(
			"font_color", Color("#241a00") if _date_visible else Color(_rarete, 0.9)
		)
		_ajuster_date(label)
	for label: Label in [_texte_haut, _texte_bas]:
		Textes.ajuster(label, 17, 9)
	var famille := evenement.nom_famille()
	for label: Label in [_famille_haut, _famille_bas]:
		label.text = famille
		Textes.ajuster(label, 11, 8)
	_cadre.queue_redraw()


## La date tient sur une ligne tant qu'elle reste lisible, sinon sur deux ; la plaque suit.
func _ajuster_date(label: Label) -> void:
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	Textes.ajuster(label, 20, 13)
	var police := label.get_theme_font("font")
	var taille := label.get_theme_font_size("font_size")
	var largeur := police.get_string_size(label.text.to_upper(), 0, -1, taille).x
	_largeur_plaque = clampf(largeur + DATE_MARGE * 2.5, PLAQUE_MIN, DATE_BAS.size.x)
	if largeur > label.size.x:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		Textes.ajuster(label, 13, 9)
		_largeur_plaque = DATE_BAS.size.x


func _dessiner_ombre() -> void:
	var ombre := Style.boite(Color(0, 0, 0, 0.35), RAYON, 0, Color.TRANSPARENT, 14)
	ombre.shadow_color = Color(0, 0, 0, 0.5)
	_ombre.draw_style_box(ombre, Rect2(Vector2.ZERO, TAILLE).grow(-4))


func _dessiner_corps() -> void:
	_corps.draw_style_box(Style.boite(Color("#070c1a"), RAYON), Rect2(Vector2.ZERO, TAILLE))


## Cadrans (ou règles graduées, en grandeur) en filigrane, dans deux coins opposés, pour la
## texture du fond.
func _dessiner_filigrane() -> void:
	var coin := Vector2(TAILLE.x * 0.85, TAILLE.y * 0.12)
	var couleur := Color(1, 1, 1, 0.07)
	if not Evenement.est_chronologie():
		for centre: Vector2 in [coin, TAILLE - coin]:
			for decalage: float in [-18.0, 0.0, 18.0]:
				Style.dessiner_regle(
					_filigrane, centre + Vector2(0.0, decalage), 100.0, 10, 8.0, couleur
				)
		return
	for centre: Vector2 in [coin, TAILLE - coin]:
		for rayon: float in [60.0, 84.0, 108.0]:
			_filigrane.draw_arc(centre, rayon, 0.0, TAU, 64, couleur, 1.5, true)
		for i: int in 24:
			var direction := Vector2.from_angle(TAU * i / 24.0)
			_filigrane.draw_line(
				centre + direction * 64.0, centre + direction * 72.0, couleur, 1.5, true
			)


## Liseré de rareté, plaques de date.
func _dessiner_cadre() -> void:
	var rect := Rect2(Vector2.ZERO, TAILLE)
	var tenue := _doigt >= 0
	var liseret := Style.boite(Color.TRANSPARENT, RAYON, 3, _rarete)
	if tenue:
		liseret.shadow_color = Color(_rarete, 0.6)
		liseret.shadow_size = 14
	_cadre.draw_style_box(liseret, rect)
	# Fin filet clair à l'intérieur, comme un biseau.
	_cadre.draw_style_box(
		Style.boite(Color.TRANSPARENT, RAYON - 4, 1, Color(1, 1, 1, 0.18)), rect.grow(-5)
	)
	if not _famille_bas.text.is_empty():
		var etiquette := Style.boite(Color(0.03, 0.05, 0.12, 0.72), 8)
		_cadre.draw_style_box(etiquette, FAMILLE_BAS)
		_cadre.draw_style_box(etiquette, FAMILLE_HAUT)
	for plaque: Rect2 in [DATE_HAUT, DATE_BAS]:
		var retrait := (plaque.size.x - _largeur_plaque) / 2.0
		_dessiner_plaque(plaque.grow_individual(-retrait, 0, -retrait, 0))


## Plaque de date en forme d'étiquette (bouts en pointe) : dorée si la date est révélée.
func _dessiner_plaque(rect: Rect2) -> void:
	var demi := rect.size.y / 2.0
	var points := PackedVector2Array(
		[
			rect.position + Vector2(demi, 0),
			rect.position + Vector2(rect.size.x - demi, 0),
			rect.position + Vector2(rect.size.x, demi),
			rect.position + Vector2(rect.size.x - demi, rect.size.y),
			rect.position + Vector2(demi, rect.size.y),
			rect.position + Vector2(0, demi),
		]
	)
	var fond := Style.OR if _date_visible else Color(0.03, 0.05, 0.12, 0.95)
	var contour := Style.OR.lightened(0.45) if _date_visible else _rarete
	_cadre.draw_colored_polygon(points, fond)
	var ferme := points.duplicate()
	ferme.append(points[0])
	_cadre.draw_polyline(ferme, contour, 2.0, true)
	# Petites pierres aux bouts de la plaque, à la couleur de la rareté.
	for bout: Vector2 in [points[5], points[2]]:
		_cadre.draw_circle(bout, 3.5, _rarete, true, -1, true)


## Pastille du résultat : disque coloré, anneau blanc, pictogramme ✓ ou ✗.
func _dessiner_resultat() -> void:
	var centre := Vector2(70, 70)
	var couleur := Couleurs.succes() if _bien_placee else Couleurs.erreur()
	_resultat.draw_circle(centre, 68, Color(couleur, 0.35), true, -1, true)
	_resultat.draw_circle(centre, 56, couleur, true, -1, true)
	_resultat.draw_circle(centre, 56, Color.WHITE, false, 4.0, true)
	var symbole := "valider" if _bien_placee else "refuser"
	Style.dessiner_symbole(_resultat, symbole, Rect2(36, 36, 68, 68), Color.WHITE, 10.0)


## Fond de la carte : couleur de la famille au centre, nuit aux deux bouts.
func _degrade_vertical(teinte: Color) -> Texture2D:
	var degrade := Gradient.new()
	degrade.offsets = PackedFloat32Array([0.0, 0.22, 0.5, 0.78, 1.0])
	var nuit := Color("#070c1a")
	var bord := teinte.darkened(0.55)
	degrade.colors = PackedColorArray([nuit, bord, teinte.lightened(0.12), bord, nuit])
	var texture := GradientTexture2D.new()
	texture.gradient = degrade
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)
	texture.width = 8
	texture.height = 128
	return texture


## Lueurs qui suivent la carte tenue, et gerbe d'étincelles quand elle est bien placée.
func _preparer_particules() -> void:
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
	fondu.set_color(0, Color(_rarete.lightened(0.4), 0.9))
	fondu.set_color(1, Color(_rarete, 0.0))
	_lueurs.color_ramp = fondu
	_lueurs.show_behind_parent = true
	add_child(_lueurs)
	_eclat.texture = Style.point_lumineux()
	_eclat.emitting = false
	_eclat.one_shot = true
	_eclat.explosiveness = 1.0
	_eclat.amount = 48
	_eclat.lifetime = 1.0
	_eclat.local_coords = false
	_eclat.direction = Vector2.UP
	_eclat.spread = 180.0
	_eclat.gravity = Vector2(0, 260)
	_eclat.initial_velocity_min = 180.0
	_eclat.initial_velocity_max = 420.0
	_eclat.damping_min = 60.0
	_eclat.damping_max = 120.0
	_eclat.scale_amount_min = 0.12
	_eclat.scale_amount_max = 0.45
	var etincelles := Gradient.new()
	etincelles.set_color(0, Color(1, 1, 1, 1))
	etincelles.add_point(0.3, Style.OR)
	etincelles.set_color(etincelles.get_point_count() - 1, Color(Couleurs.succes(), 0.0))
	_eclat.color_ramp = etincelles
	add_child(_eclat)
