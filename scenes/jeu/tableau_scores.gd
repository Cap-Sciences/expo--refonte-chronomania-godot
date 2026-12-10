class_name TableauScores
extends Control
## Classement de fin de partie : un panneau translucide par côté de la table (tête-bêche),
## une ligne par joueur avec son rang, sa couleur et ses points ; les gagnants en or.

signal rejouer
signal accueil

const CADRE := Vector2(760, 520)
const LIGNE := 54.0
const HAUT_LISTE := 112.0

var _joueurs: Array[PlaceJoueur] = []
var _titres: Array[Label] = []
var _noms: Array[Label] = []
var _points: Array[Label] = []
var _rangs: Array[Label] = []


func _init(joueurs: Array[PlaceJoueur]) -> void:
	_joueurs = joueurs.duplicate()
	_joueurs.sort_custom(func(a: PlaceJoueur, b: PlaceJoueur) -> bool: return a.score > b.score)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Textes.placer(self, Rect2(0, 0, 1920, 1080))
	var voile := ColorRect.new()
	voile.color = Color(0.01, 0.02, 0.06, 0.7)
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
	var marge := (540.0 - CADRE.y) / 2.0
	Textes.placer(
		panneau, Rect2(Vector2(960 - CADRE.x / 2.0, marge + (0.0 if haut else 540.0)), CADRE)
	)
	panneau.pivot_offset = CADRE / 2.0
	panneau.rotation = PI if haut else 0.0
	panneau.draw.connect(_dessiner_panneau.bind(panneau))
	var titre := Style.titre(48, HORIZONTAL_ALIGNMENT_CENTER, Color.WHITE, 8)
	panneau.add_child(titre)
	Textes.placer(titre, Rect2(60, 24, CADRE.x - 120, 70))
	_titres.append(titre)
	for i: int in _joueurs.size():
		var y := HAUT_LISTE + i * LIGNE
		var rang := Style.titre(24, HORIZONTAL_ALIGNMENT_CENTER, Color("#06101f"), 0)
		var nom := Style.titre(28, HORIZONTAL_ALIGNMENT_LEFT)
		var points := Style.titre(28, HORIZONTAL_ALIGNMENT_RIGHT)
		for label: Label in [rang, nom, points]:
			panneau.add_child(label)
		Textes.placer(rang, Rect2(62, y + 7, 40, 40))
		Textes.placer(nom, Rect2(124, y, 340, LIGNE))
		Textes.placer(points, Rect2(470, y, 220, LIGNE))
		if _gagnant(i):
			for label: Label in [nom, points]:
				label.add_theme_color_override("font_color", Style.OR)
		_rangs.append(rang)
		_noms.append(nom)
		_points.append(points)
	var bouton_rejouer := BoutonTactile.new("rejouer", 30)
	panneau.add_child(bouton_rejouer)
	Textes.placer(bouton_rejouer, Rect2(CADRE.x / 2.0 - 160, CADRE.y - 96, 320, 72))
	bouton_rejouer.appuye.connect(func() -> void: rejouer.emit())
	var maison := BoutonTactile.symbole("maison", Color(1, 1, 1, 0.6))
	panneau.add_child(maison)
	Textes.placer(maison, Rect2(CADRE.x - 112, CADRE.y - 88, 56, 56))
	maison.appuye.connect(func() -> void: accueil.emit())
	return panneau


func _dessiner_panneau(panneau: Control) -> void:
	panneau.draw_style_box(Style.panneau(30), Rect2(Vector2.ZERO, CADRE))
	for i: int in _joueurs.size():
		var ligne := Rect2(44, HAUT_LISTE + i * LIGNE + 3, CADRE.x - 88, LIGNE - 6)
		var gagnant := _gagnant(i)
		var fond := Color(Style.OR, 0.14) if gagnant else Color(1, 1, 1, 0.05)
		var bord := Color(Style.OR, 0.6) if gagnant else Color(1, 1, 1, 0.08)
		panneau.draw_style_box(Style.boite(fond, 14, 2, bord), ligne)
		var couleur := Style.couleur_joueur(_joueurs[i].numero)
		panneau.draw_circle(Vector2(82, ligne.get_center().y), 20, couleur, true, -1, true)


func _gagnant(index: int) -> bool:
	return _joueurs[index].score == _joueurs[0].score


func _rafraichir() -> void:
	for titre: Label in _titres:
		titre.text = tr("scores")
		Textes.ajuster(titre, 48, 24)
	for i: int in _noms.size():
		var index := i % _joueurs.size()
		var joueur := _joueurs[index]
		# Classement avec ex aequo : 1, 1, 3…
		var place := 1
		while place - 1 < index and _joueurs[place - 1].score > joueur.score:
			place += 1
		_rangs[i].text = str(place)
		_noms[i].text = joueur.nom_affiche()
		_points[i].text = Textes.points(joueur.score)
		Textes.ajuster(_noms[i], 28, 14)
		Textes.ajuster(_points[i], 28, 14)
