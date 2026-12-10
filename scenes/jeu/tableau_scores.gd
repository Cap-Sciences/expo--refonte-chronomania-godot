class_name TableauScores
extends Control
## Classement de fin de partie, dans le cadre de l'ancien jeu, affiché deux fois tête-bêche
## pour les deux côtés de la table.

signal rejouer
signal accueil

## Taille du cadre d'origine (tableau_score_fin.png).
const CADRE := Vector2(742, 540)
const LIGNE := 50.0

var _joueurs: Array[PlaceJoueur] = []
var _titres: Array[Label] = []
var _noms: Array[Label] = []
var _points: Array[Label] = []


func _init(joueurs: Array[PlaceJoueur]) -> void:
	_joueurs = joueurs.duplicate()
	_joueurs.sort_custom(func(a: PlaceJoueur, b: PlaceJoueur) -> bool: return a.score > b.score)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Textes.placer(self, Rect2(0, 0, 1920, 1080))
	var voile := ColorRect.new()
	voile.color = Color(0, 0, 0, 0.6)
	voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(voile)
	Textes.placer(voile, Rect2(0, 0, 1920, 1080))
	for haut: bool in [false, true]:
		add_child(_panneau(haut))
	_rafraichir()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_rafraichir()


func _panneau(haut: bool) -> Control:
	var panneau := Control.new()
	panneau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Textes.placer(panneau, Rect2(Vector2(960 - CADRE.x / 2.0, 0 if haut else 540), CADRE))
	panneau.pivot_offset = CADRE / 2.0
	panneau.rotation = PI if haut else 0.0
	panneau.add_child(Interface.texture("tableau_scores", Rect2(Vector2.ZERO, CADRE)))
	var titre := Interface.label_digital(60)
	panneau.add_child(titre)
	Textes.placer(titre, Rect2(60, 40, 622, 80))
	_titres.append(titre)
	var haut_liste := 140.0
	for i: int in _joueurs.size():
		var nom := Interface.label_digital(32, HORIZONTAL_ALIGNMENT_LEFT)
		var points := Interface.label_digital(32, HORIZONTAL_ALIGNMENT_RIGHT)
		panneau.add_child(nom)
		panneau.add_child(points)
		Textes.placer(nom, Rect2(110, haut_liste + i * LIGNE, 300, LIGNE))
		Textes.placer(points, Rect2(410, haut_liste + i * LIGNE, 222, LIGNE))
		if _joueurs[i].score == _joueurs[0].score:
			for label: Label in [nom, points]:
				label.add_theme_color_override("font_color", Color("#ffd75e"))
		_noms.append(nom)
		_points.append(points)
	var bouton_rejouer := BoutonTactile.new("rejouer", 34)
	panneau.add_child(bouton_rejouer)
	Textes.placer(bouton_rejouer, Rect2(221, 438, 300, 72))
	bouton_rejouer.appuye.connect(func() -> void: rejouer.emit())
	var maison := BoutonTactile.image(Interface.image("accueil"))
	panneau.add_child(maison)
	Textes.placer(maison, Rect2(560, 450, 48, 48))
	maison.appuye.connect(func() -> void: accueil.emit())
	return panneau


func _rafraichir() -> void:
	for titre: Label in _titres:
		titre.text = tr("scores")
		Textes.ajuster(titre, 60, 24)
	for i: int in _noms.size():
		var index := i % _joueurs.size()
		var joueur := _joueurs[index]
		# Classement avec ex aequo : 1, 1, 3…
		var place := 1
		while place - 1 < index and _joueurs[place - 1].score > joueur.score:
			place += 1
		_noms[i].text = "%d. %s" % [place, joueur.nom_affiche()]
		_points[i].text = Textes.points(joueur.score)
		Textes.ajuster(_noms[i], 32, 16)
		Textes.ajuster(_points[i], 32, 16)
