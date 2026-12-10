class_name PlaceJoueur
extends Control
## Une place autour de la table, tournée vers le bord où se tient le joueur : tout ce qu'elle
## affiche se lit depuis sa place.
##
## Libre : un grand « + » pour rejoindre. Prise : un panneau translucide avec, en haut, la
## pastille du joueur (à sa couleur), son nom et ses points, puis la barre de temps ; dessous,
## la fenêtre (textes, boutons ? ✓ ✗, photo ou vidéo) et, à droite, la pioche où arrive la
## carte en main.

signal rejoint(place: PlaceJoueur)
signal indice_demande(place: PlaceJoueur)
signal a_vote(place: PlaceJoueur)

enum Vote { AUCUN, VRAI, FAUX }

const TAILLE := Vector2(536, 394)
## Centre de la carte en main, dans le repère de la place.
const CENTRE_CARTE := Vector2(422, 237)
const PANNEAU := Rect2(14, 26, 508, 342)
const PASTILLE := Vector2(60, 72)
const NOM := Rect2(94, 50, 250, 44)
const POINTS := Rect2(360, 52, 146, 40)
const MINUTEUR := Rect2(34, 104, 472, 8)
const FENETRE := Rect2(34, 124, 290, 226)
const TEXTE := Rect2(46, 132, 266, 118)
const BAS := Rect2(46, 254, 266, 88)
const BOUTON := 76.0

var numero := 0
var a_joueur := false
var score := 0
var vote := Vote.AUCUN
var indice_utilise := false
var partie_parfaite := true

var _rejoindre := BoutonTactile.symbole("plus", Color.WHITE)
var _pioche := Control.new()
var _reste := Style.titre(40)
var _numero := Style.titre(24, HORIZONTAL_ALIGNMENT_CENTER, Color("#06101f"), 0)
var _nom := Style.titre(26, HORIZONTAL_ALIGNMENT_LEFT)
var _score := Style.titre(22)
var _texte := Style.label(20)
var _bas := Style.titre(56)
var _indice := BoutonTactile.symbole("indice", Color.WHITE)
var _vrai := BoutonTactile.symbole("valider", Color.WHITE)
var _faux := BoutonTactile.symbole("refuser", Color.WHITE)
var _media_fond := Panel.new()
var _media := TextureRect.new()
var _etat := ""
var _texte_carte := ""
var _texte_indice := ""
var _resultat := ""
var _gain := 0
var _minuteur_debut := 0
var _minuteur_duree := 0.0
var _tour := false
var _cartes_restantes := -1


func _ready() -> void:
	size = TAILLE
	pivot_offset = TAILLE / 2.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preparer_pioche()
	_media_fond.add_theme_stylebox_override("panel", Style.boite(Color.BLACK, 16))
	_media.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_media.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_reste.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_reste.add_theme_constant_override("outline_size", 8)
	for enfant: Control in [
		_pioche,
		_numero,
		_nom,
		_score,
		_texte,
		_bas,
		_indice,
		_vrai,
		_faux,
		_media_fond,
		_media,
		_rejoindre,
	]:
		enfant.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(enfant)
	Textes.placer(_numero, Rect2(PASTILLE - Vector2(22, 22), Vector2(44, 44)))
	Textes.placer(_nom, NOM)
	Textes.placer(_score, POINTS)
	Textes.placer(_texte, TEXTE)
	Textes.placer(_bas, BAS)
	var centre_boutons := Vector2(FENETRE.get_center().x, 298)
	var cote := Vector2(BOUTON, BOUTON)
	Textes.placer(_indice, Rect2(centre_boutons - cote / 2.0, cote))
	Textes.placer(_vrai, Rect2(centre_boutons - Vector2(BOUTON * 1.15, 0) - cote / 2.0, cote))
	Textes.placer(_faux, Rect2(centre_boutons + Vector2(BOUTON * 1.15, 0) - cote / 2.0, cote))
	Textes.placer(_media_fond, FENETRE)
	Textes.placer(_media, FENETRE.grow(-4))
	Textes.placer(_rejoindre, Rect2(TAILLE / 2.0 - Vector2(75, 75), Vector2(150, 150)))
	_rejoindre.appuye.connect(func() -> void: rejoint.emit(self))
	_indice.appuye.connect(_on_indice)
	_vrai.appuye.connect(_voter.bind(Vote.VRAI))
	_faux.appuye.connect(_voter.bind(Vote.FAUX))
	liberer()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_rafraichir()


func _process(_delta: float) -> void:
	# Le minuteur avance et le halo du joueur actif respire ; la place libre clignote doucement.
	if _minuteur_duree > 0.0 or _tour or not a_joueur:
		queue_redraw()
	if not a_joueur:
		_rejoindre.modulate.a = 0.75 + 0.25 * sin(Time.get_ticks_msec() / 400.0)


func _draw() -> void:
	if not a_joueur:
		# Place libre : contour discret autour du « + ».
		var respire := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 400.0)
		var bord := Color(1, 1, 1, 0.18 + 0.12 * respire)
		draw_style_box(Style.boite(Color(1, 1, 1, 0.04), 32, 2, bord), PANNEAU.grow(-20))
		return
	var couleur := Style.couleur_joueur(numero)
	# Panneau, avec un halo à la couleur du joueur quand c'est son tour.
	var panneau := Style.panneau(26)
	if _tour:
		var pulsation := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 220.0)
		panneau.border_color = couleur
		panneau.set_border_width_all(3)
		panneau.shadow_color = Color(couleur, 0.35 + 0.3 * pulsation)
		panneau.shadow_size = int(18 + 14 * pulsation)
	draw_style_box(panneau, PANNEAU)
	# Pastille du joueur et pastille des points.
	draw_circle(PASTILLE, 22, couleur, true, -1, true)
	draw_circle(PASTILLE, 27, Color(couleur, 0.35), false, 3.0, true)
	draw_style_box(Style.boite(Color(couleur, 0.18), 20, 2, Color(couleur, 0.6)), POINTS)
	_dessiner_minuteur()
	# Fenêtre des textes.
	draw_style_box(Style.boite(Color(0, 0, 0, 0.42), 16, 1, Color(1, 1, 1, 0.08)), FENETRE)


## Barre de temps : piste discrète, remplissage du vert à l'ambre puis au rouge.
func _dessiner_minuteur() -> void:
	draw_style_box(Style.boite(Color(1, 1, 1, 0.1), 4), MINUTEUR)
	if _minuteur_duree <= 0.0:
		return
	var ecoule := (Time.get_ticks_msec() - _minuteur_debut) / 1000.0
	var reste := clampf(1.0 - ecoule / _minuteur_duree, 0.0, 1.0)
	if reste <= 0.0:
		return
	var couleur := (
		Couleurs.succes().lerp(Style.OR, (1.0 - reste) * 2.0)
		if reste > 0.5
		else Style.OR.lerp(Couleurs.erreur(), (0.5 - reste) * 2.0)
	)
	var rempli := Rect2(MINUTEUR.position, Vector2(MINUTEUR.size.x * reste, MINUTEUR.size.y))
	draw_style_box(Style.boite(couleur, 4, 0, Color.TRANSPARENT, 8, Color(couleur, 0.5)), rempli)


## Place libre : propose de rejoindre la partie.
func liberer() -> void:
	a_joueur = false
	for enfant: Control in [_pioche, _numero, _nom, _score, _texte, _bas]:
		enfant.visible = false
	_rejoindre.visible = true
	_tour = false
	_cacher_boutons()
	cacher_media()
	queue_redraw()


## Le joueur a pris la place : avant la partie, la fenêtre rappelle comment on gagne des points.
func inscrire(numero_joueur: int) -> void:
	numero = numero_joueur
	a_joueur = true
	score = 0
	partie_parfaite = true
	_rejoindre.visible = false
	for enfant: Control in [_pioche, _numero, _nom, _score, _texte, _bas]:
		enfant.visible = true
	_couleurs_boutons()
	_etat = "regles"
	_rafraichir()
	queue_redraw()


## Centre de la carte en main, en coordonnées globales.
func centre_carte() -> Vector2:
	return get_global_transform() * CENTRE_CARTE


## Nombre de cartes de la pioche, affiché sur le dos de carte (-1 : rien).
func montrer_pioche(nombre: int) -> void:
	_cartes_restantes = nombre
	_rafraichir()


## Le joueur pose sa carte : texte de la carte, bouton indice, halo et minuteur.
func etat_tour(texte_carte: String) -> void:
	_repos()
	_tour = true
	indice_utilise = false
	_indice.visible = true
	_etat = "carte"
	_texte_carte = texte_carte
	_rafraichir()


## Un autre joueur pose : on montre le texte de sa carte.
func etat_spectateur(texte_carte: String) -> void:
	_repos()
	_etat = "carte"
	_texte_carte = texte_carte
	_rafraichir()


func etat_vote() -> void:
	vote = Vote.AUCUN
	_indice.visible = false
	_vrai.visible = true
	_faux.visible = true
	_vrai.selectionne = false
	_faux.selectionne = false
	_etat = "vote"
	_rafraichir()


## Fin d'une étape : plus de bouton, plus de minuteur.
func etat_repos() -> void:
	_cacher_boutons()
	arreter_minuteur()


## L'indice s'ajoute au texte de la carte (chez tous les joueurs).
func montrer_indice(texte_indice: String) -> void:
	_texte_indice = texte_indice
	_rafraichir()


## Résultat du tour pour ce joueur : message coloré et points gagnés.
func montrer_resultat(cle: String, couleur: Color, gain: int) -> void:
	_resultat = cle
	_gain = gain
	_texte.add_theme_color_override("font_color", couleur)
	_bas.add_theme_color_override("font_color", couleur)
	_rafraichir()


func cacher_resultat() -> void:
	_resultat = ""
	_gain = 0
	_texte.add_theme_color_override("font_color", Color.WHITE)
	_bas.add_theme_color_override("font_color", Color.WHITE)
	_etat = ""
	_texte_carte = ""
	_texte_indice = ""
	_rafraichir()


func ajouter_points(points: int) -> void:
	score += points
	_rafraichir()


func montrer_image(texture: Texture2D) -> void:
	_media.texture = texture
	_media.visible = texture != null
	_media_fond.visible = texture != null


func cacher_media() -> void:
	_media.texture = null
	_media.visible = false
	_media_fond.visible = false


func demarrer_minuteur(duree: float) -> void:
	_minuteur_debut = Time.get_ticks_msec()
	_minuteur_duree = duree


func arreter_minuteur() -> void:
	_minuteur_duree = 0.0
	_tour = false
	queue_redraw()


func nom_affiche() -> String:
	return "%s %d" % [tr("joueur"), numero]


## Pioche : dos de carte dessiné (panneau sombre et petit cadran), avec le nombre de cartes
## restantes.
func _preparer_pioche() -> void:
	var taille := Carte.TAILLE * Carte.ECHELLE_MAIN
	Textes.placer(_pioche, Rect2(CENTRE_CARTE - taille / 2.0, taille))
	_pioche.draw.connect(_dessiner_dos.bind(taille))
	_pioche.add_child(_reste)
	Textes.placer(_reste, Rect2(0, taille.y - 58, taille.x, 52))


func _dessiner_dos(taille: Vector2) -> void:
	var accent := Style.accent().lightened(0.25)
	var corps := Couleurs.secondaire().darkened(0.45)
	_pioche.draw_style_box(
		Style.boite(corps, 11, 2, Color(accent, 0.45), 10), Rect2(Vector2.ZERO, taille)
	)
	var centre := Vector2(taille.x / 2.0, taille.y * 0.4)
	var rayon := taille.x * 0.32
	_pioche.draw_circle(centre, rayon, Color(accent, 0.35), false, 2.0, true)
	for i: int in 12:
		var direction := Vector2.from_angle(TAU * i / 12.0)
		_pioche.draw_line(
			centre + direction * (rayon - 3.0),
			centre + direction * (rayon - (9.0 if i % 3 == 0 else 5.0)),
			Color(accent, 0.6),
			2.0,
			true
		)
	_pioche.draw_arc(centre, rayon + 8.0, -PI * 0.8, PI * 0.1, 32, Color(accent, 0.5), 3.0, true)
	_pioche.draw_line(centre, centre + Vector2(rayon * 0.5, -rayon * 0.35), Style.OR, 2.0, true)
	_pioche.draw_circle(centre, 3.5, Style.OR, true, -1, true)


## Boutons ronds : indice à la couleur d'accent, vote vert / rouge.
func _couleurs_boutons() -> void:
	_indice.colorer(Style.accent())
	_vrai.colorer(Couleurs.succes())
	_faux.colorer(Couleurs.erreur())


func _cacher_boutons() -> void:
	for bouton: BoutonTactile in [_indice, _vrai, _faux]:
		bouton.visible = false


func _repos() -> void:
	etat_repos()
	cacher_resultat()


func _rafraichir() -> void:
	_numero.text = str(numero)
	_nom.text = nom_affiche()
	Textes.ajuster(_nom, 26, 14)
	_score.text = Textes.points(score)
	Textes.ajuster(_score, 22, 12)
	_reste.text = str(_cartes_restantes) if _cartes_restantes >= 0 else ""
	_reste.visible = a_joueur and _cartes_restantes >= 0
	var texte := ""
	var bas := ""
	var taille := 21
	if not _resultat.is_empty():
		texte = tr(_resultat)
		bas = "+%d" % _gain if _gain > 0 else ""
		taille = 30
	elif _etat == "regles":
		texte = (
			"%s\n\n%s\n\n%s\n\n%s"
			% [tr("regle_titre"), tr("regle_bien_placee"), tr("regle_indice"), tr("regle_vote")]
		)
	elif _etat == "vote":
		texte = tr("question_vote")
		taille = 25
	elif _etat == "carte":
		texte = _texte_carte
		if not _texte_indice.is_empty():
			texte += "\n\n%s" % _texte_indice
	# Les règles occupent toute la fenêtre ; sinon le texte est au-dessus des boutons.
	var regles := _etat == "regles" and _resultat.is_empty()
	var zone := TEXTE.merge(BAS) if regles else TEXTE
	Textes.placer(_texte, zone)
	_texte.text = texte
	Textes.ajuster(_texte, taille if not regles else 17, 10)
	_bas.text = bas
	Textes.ajuster(_bas, 56, 20)
	queue_redraw()


func _on_indice() -> void:
	_indice.visible = false
	indice_demande.emit(self)


func _voter(choix: Vote) -> void:
	vote = choix
	_vrai.selectionne = choix == Vote.VRAI
	_faux.selectionne = choix == Vote.FAUX
	a_vote.emit(self)
