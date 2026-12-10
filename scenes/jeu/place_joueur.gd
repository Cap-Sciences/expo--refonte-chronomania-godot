class_name PlaceJoueur
extends Control
## Une place autour de la table, dans le cadre de l'ancien jeu. Tournée vers le bord où se
## tient le joueur : tout ce qu'elle affiche se lit depuis sa place.
##
## Libre : la pilule « rejoindre ». Prise : le cadre, avec le nom et le minuteur en haut, la
## fenêtre noire (textes, boutons ? ✓ ✗, photo ou vidéo), la pioche à droite (là où arrive la
## carte en main) et l'onglet des points en bas.

signal rejoint(place: PlaceJoueur)
signal indice_demande(place: PlaceJoueur)
signal a_vote(place: PlaceJoueur)

enum Vote { AUCUN, VRAI, FAUX }

## Taille du cadre d'origine.
const TAILLE := Vector2(536, 394)
## Centre de la carte en main, dans le repère de la place (zone quadrillée à droite).
const CENTRE_CARTE := Vector2(406, 204)
## Zones du cadre, relevées sur cadre_joueur.png.
const NOM := Rect2(50, 58, 132, 36)
const MINUTEUR := Rect2(236, 64, 240, 24)
const POINTS := Rect2(272, 330, 156, 40)
const FENETRE := Rect2(57, 101, 273, 215)
const TEXTE := Rect2(68, 108, 251, 104)
const BAS := Rect2(68, 218, 251, 92)
const BARRES := 25

var numero := 0
var a_joueur := false
var score := 0
var vote := Vote.AUCUN
var indice_utilise := false
var partie_parfaite := true

var _rejoindre := BoutonTactile.image(Interface.image("rejoindre"))
var _halo := Interface.texture("contour_joueur_actif", Rect2(-82, -53, 700, 500))
var _fond := Interface.texture("fond_cadre_joueur", Rect2(Vector2.ZERO, TAILLE))
var _cadre := Interface.texture("cadre_joueur", Rect2(Vector2.ZERO, TAILLE))
var _dos := TextureRect.new()
var _reste := Interface.label_digital(44)
var _nom := Interface.label_digital(28, HORIZONTAL_ALIGNMENT_LEFT)
var _score := Interface.label_digital(30)
var _texte := Interface.label_gras(20)
var _bas := Interface.label_digital(54)
var _indice := BoutonTactile.image(Interface.image("indice"))
var _vrai := BoutonTactile.image(Interface.image("vote_vrai"), Interface.image("vote_vrai_choisi"))
var _faux := BoutonTactile.image(Interface.image("vote_faux"), Interface.image("vote_faux_choisi"))
## Cache le trait de la fenêtre quand les règles l'occupent en entier.
var _fond_regles := ColorRect.new()
## Minuteur, dessiné par-dessus le cadre.
var _minuteur := Control.new()
var _media_fond := ColorRect.new()
var _media := TextureRect.new()
var _barres: Array[Texture2D] = []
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
	for couleur: String in ["blanc", "jaune_clair", "jaune", "orange", "rouge"]:
		_barres.append(Interface.image("timer_" + couleur))
	_dos.texture = Content.image("dos_carte")
	_dos.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# Le dos prend exactement la place de la face, même si ses proportions diffèrent un peu.
	_dos.stretch_mode = TextureRect.STRETCH_SCALE
	_media_fond.color = Color.BLACK
	_media.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_media.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_reste.add_theme_color_override("font_outline_color", Color.BLACK)
	_reste.add_theme_constant_override("outline_size", 8)
	var enfants: Array[Control] = [
		_halo,
		_fond,
		_cadre,
		_fond_regles,
		_minuteur,
		_dos,
		_reste,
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
	]
	for enfant: Control in enfants:
		enfant.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(enfant)
	_fond_regles.color = Color.BLACK
	Textes.placer(_fond_regles, FENETRE.grow(-3))
	Textes.placer(_minuteur, Rect2(Vector2.ZERO, TAILLE))
	_minuteur.draw.connect(_dessiner_minuteur)
	var taille_main := Carte.TAILLE * Carte.ECHELLE_MAIN
	var pioche := Rect2(CENTRE_CARTE - taille_main / 2.0, taille_main)
	Textes.placer(_dos, pioche)
	Textes.placer(_reste, Rect2(pioche.position.x, pioche.end.y - 62, pioche.size.x, 56))
	Textes.placer(_nom, NOM)
	Textes.placer(_score, POINTS)
	Textes.placer(_texte, TEXTE)
	Textes.placer(_bas, BAS)
	Textes.placer(_indice, Rect2(158, 226, 70, 73))
	Textes.placer(_vrai, Rect2(110, 226, 72, 76))
	Textes.placer(_faux, Rect2(206, 226, 74, 76))
	Textes.placer(_media_fond, FENETRE)
	Textes.placer(_media, FENETRE.grow(-2))
	Textes.placer(_rejoindre, Rect2(27, 78, 482, 237))
	_rejoindre.appuye.connect(func() -> void: rejoint.emit(self))
	_indice.appuye.connect(_on_indice)
	_vrai.appuye.connect(_voter.bind(Vote.VRAI))
	_faux.appuye.connect(_voter.bind(Vote.FAUX))
	liberer()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_rafraichir()


func _process(_delta: float) -> void:
	if _minuteur_duree > 0.0:
		_minuteur.queue_redraw()
	if _halo.visible:
		_halo.modulate.a = 0.65 + 0.35 * sin(Time.get_ticks_msec() / 220.0)


## Minuteur de l'ancien jeu : une rangée de barres (blanches, puis jaunes, orange, rouges) qui
## s'éteignent depuis la gauche. Dessiné par-dessus le cadre.
func _dessiner_minuteur() -> void:
	if not a_joueur or _minuteur_duree <= 0.0:
		return
	var ecoule := (Time.get_ticks_msec() - _minuteur_debut) / 1000.0
	var reste := clampf(1.0 - ecoule / _minuteur_duree, 0.0, 1.0)
	var allumees := ceili(reste * BARRES)
	var pas := MINUTEUR.size.x / BARRES
	for i: int in range(BARRES - allumees, BARRES):
		var couleur := 0 if i < 10 else (1 if i < 14 else (2 if i < 18 else (3 if i < 22 else 4)))
		var position_barre := MINUTEUR.position + Vector2(i * pas, 0)
		_minuteur.draw_texture_rect(_barres[couleur], Rect2(position_barre, Vector2(8, 24)), false)


## Place libre : propose de rejoindre la partie.
func liberer() -> void:
	a_joueur = false
	for enfant: Control in [
		_halo, _fond, _cadre, _fond_regles, _dos, _reste, _nom, _score, _texte, _bas
	]:
		enfant.visible = false
	_rejoindre.visible = true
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
	for enfant: Control in [_fond, _cadre, _dos, _nom, _score, _texte, _bas]:
		enfant.visible = true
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
	_halo.visible = true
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
	_bas.add_theme_color_override("font_color", Interface.BLANC_DIGITAL)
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
	_halo.visible = false
	_minuteur.queue_redraw()


func nom_affiche() -> String:
	return "%s %d" % [tr("joueur"), numero]


func _cacher_boutons() -> void:
	for bouton: BoutonTactile in [_indice, _vrai, _faux]:
		bouton.visible = false


func _repos() -> void:
	etat_repos()
	cacher_resultat()


func _rafraichir() -> void:
	_nom.text = nom_affiche()
	Textes.ajuster(_nom, 28, 14)
	_score.text = Textes.points(score)
	Textes.ajuster(_score, 30, 14)
	_reste.text = str(_cartes_restantes) if _cartes_restantes >= 0 else ""
	_reste.visible = a_joueur and _cartes_restantes >= 0
	var texte := ""
	var bas := ""
	var taille := 20
	if not _resultat.is_empty():
		texte = tr(_resultat)
		bas = "+%d" % _gain if _gain > 0 else ""
		taille = 28
	elif _etat == "regles":
		texte = (
			"%s\n\n%s\n\n%s\n\n%s"
			% [tr("regle_titre"), tr("regle_bien_placee"), tr("regle_indice"), tr("regle_vote")]
		)
	elif _etat == "vote":
		texte = tr("question_vote")
		taille = 24
	elif _etat == "carte":
		texte = _texte_carte
		if not _texte_indice.is_empty():
			texte += "\n[ %s ]" % _texte_indice
	# Les règles occupent toute la fenêtre ; sinon le texte est au-dessus du trait.
	var regles := _etat == "regles" and _resultat.is_empty()
	_fond_regles.visible = a_joueur and regles
	var zone := TEXTE.merge(BAS) if regles else TEXTE
	Textes.placer(_texte, zone)
	_texte.text = texte
	Textes.ajuster(_texte, taille if _etat != "regles" else 17, 10)
	_bas.text = bas
	Textes.ajuster(_bas, 54, 20)


func _on_indice() -> void:
	_indice.visible = false
	indice_demande.emit(self)


func _voter(choix: Vote) -> void:
	vote = choix
	_vrai.selectionne = choix == Vote.VRAI
	_faux.selectionne = choix == Vote.FAUX
	a_vote.emit(self)
