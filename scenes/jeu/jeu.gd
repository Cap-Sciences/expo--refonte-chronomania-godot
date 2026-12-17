extends Control
## La partie. Les joueurs prennent place autour de la table, puis chacun son tour pose une
## carte sur la frise ; les autres votent « bien placée ? ». Fin de partie quand la pioche
## est vide.
##
## Déroulé d'un tour (repris de Chronomania v1.17) : pose (Regles.TEMPS_JEU), vote des autres
## joueurs (Regles.TEMPS_VOTE), résultat et points, photo ou vidéo, carte remise à sa place.

const SCENE_JEU := "res://scenes/jeu/jeu.tscn"
## Les places d'une table à 4 places (six, dont deux fermées) : centre et rotation (vers le bord
## où se tient le joueur). Dans l'ordre de l'ancien jeu : en bas à droite, puis dans le sens
## inverse des aiguilles d'une montre. Les quatre places des grands côtés sont dans les coins,
## comme avant.
const PLACES := [
	[Vector2(1592, 871), 0.0],
	[Vector2(1700, 540), -PI / 2.0],
	[Vector2(1592, 209), PI],
	[Vector2(328, 209), PI],
	[Vector2(220, 540), PI / 2.0],
	[Vector2(328, 871), 0.0],
]
## Les six places d'une table à 6 places : trois par grand côté, car les petits côtés sont
## occupés par la frise. Même ordre de jeu (sens inverse des aiguilles d'une montre) ; les quatre
## coins sont à la même place que sur une table à 4 places.
const PLACES_A_6 := [
	[Vector2(1592, 871), 0.0],
	[Vector2(1592, 209), PI],
	[Vector2(960, 209), PI],
	[Vector2(328, 209), PI],
	[Vector2(328, 871), 0.0],
	[Vector2(960, 871), 0.0],
]
const FRISE := Rect2(110, 370, 1700, 340)
## Pastilles PASSÉ (bout gauche) et FUTUR (bout droit) de la frise, verticales.
const BULLES := [Vector2(44, 540), Vector2(1876, 540)]
const TAILLE_BULLE := Vector2(60, 220)

## Places utilisées sur une table à 4 places (même ordre que PLACES). Ancien réglage
## « PlayerPositions : 101101 » : les deux places des petits côtés sont fermées. Une table à 6
## places (emplacement `places` du pack) utilise PLACES_A_6, toutes ouvertes.
@export var places_actives: Array[bool] = [true, false, true, true, false, true]

var _bruitage := Bruitage.new()
var _frise := Frise.new()
var _couche := Control.new()
var _places: Array[PlaceJoueur] = []
var _joueurs: Array[PlaceJoueur] = []
var _commencer_partie := BoutonTactile.new("commencer", 46)
var _bulles: Array[Label] = []
var _video := VideoStreamPlayer.new()
var _attente := Timer.new()
var _pioche: Array[Evenement] = []
var _en_partie := false
var _terminee := false
## Joueurs arrivés en cours de partie : ils entrent au début du tour suivant.
var _arrivants: Array[PlaceJoueur] = []
var _carte: Carte
var _evenement: Evenement
var _courant: PlaceJoueur
var _index_pose := -1
var _tic := false
var _prochain_tic := 0.0


func _ready() -> void:
	add_child(_bruitage)
	_attente.one_shot = true
	add_child(_attente)
	Style.ajouter_fond(self, "ecrans.table")
	_creer_bouts_frise()
	add_child(_frise)
	Textes.placer(_frise, FRISE)
	var a_six := Regles.places() == 6
	var disposition: Array = PLACES_A_6 if a_six else PLACES
	for i: int in disposition.size():
		var place := PlaceJoueur.new()
		add_child(place)
		var centre: Vector2 = disposition[i][0]
		place.position = centre - PlaceJoueur.TAILLE / 2.0
		place.rotation = disposition[i][1]
		place.visible = a_six or (i < places_actives.size() and places_actives[i])
		place.rejoint.connect(_on_rejoint)
		place.indice_demande.connect(_on_indice_demande)
		place.a_vote.connect(_on_a_vote)
		_places.append(place)
	# Bouton unique, sur la frise, comme dans l'ancien jeu.
	add_child(_commencer_partie)
	Textes.placer(_commencer_partie, Rect2(730, 488, 460, 104))
	_commencer_partie.appuye.connect(_commencer)
	# Retour à l'accueil : petite maison, dans deux coins opposés de la table.
	for coin: Rect2 in [Rect2(1852, 1012, 52, 52), Rect2(16, 16, 52, 52)]:
		var maison := BoutonTactile.symbole("maison", Color(1, 1, 1, 0.55))
		add_child(maison)
		Textes.placer(maison, coin)
		maison.pivot_offset = coin.size / 2.0
		maison.rotation = 0.0 if coin.position.y > 540 else PI
		maison.appuye.connect(App.go_home)
	# La vidéo est décodée une fois, et son image montrée dans chaque place.
	_video.size = Vector2(4, 4)
	_video.modulate.a = 0.0
	_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_video)
	_couche.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_couche)
	Textes.placer(_couche, Rect2(0, 0, 1920, 1080))
	_maj_accueil_joueurs()
	_rafraichir()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_rafraichir()


func _process(delta: float) -> void:
	if _carte != null and _carte.est_tenue() and _index_pose < 0:
		var centre := _carte.centre_global()
		if _frise.survole(centre):
			_frise.defiler_vers(centre, delta)
			_frise.apercu(_frise.index_pour(centre))
		else:
			_frise.apercu(-1)
	if _tic and _attente.time_left > 0.0:
		var maintenant := Time.get_ticks_msec() / 1000.0
		if maintenant >= _prochain_tic:
			_bruitage.jouer("minuteur")
			var urgent := _attente.time_left < Regles.TEMPS_URGENT
			_prochain_tic = maintenant + (0.5 if urgent else 1.0)


# --- Avant la partie -------------------------------------------------------------------


## Trait lumineux de la frise, d'un bord à l'autre, avec des graduations, et pastilles
## PASSÉ / FUTUR à ses bouts.
func _creer_bouts_frise() -> void:
	var ligne := Control.new()
	ligne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ligne)
	Textes.placer(ligne, Rect2(0, 0, 1920, 1080))
	ligne.draw.connect(_dessiner_frise.bind(ligne))
	for i: int in BULLES.size():
		var label := Style.titre(24, HORIZONTAL_ALIGNMENT_CENTER, Color.WHITE, 4)
		add_child(label)
		var taille := Vector2(TAILLE_BULLE.y - 20, TAILLE_BULLE.x)
		Textes.placer(label, Rect2(BULLES[i] - taille / 2.0, taille))
		label.pivot_offset = taille / 2.0
		# PASSÉ se lit de bas en haut, FUTUR de haut en bas : chacun depuis son bout.
		label.rotation = -PI / 2.0 if i == 0 else PI / 2.0
		_bulles.append(label)


func _dessiner_frise(calque: Control) -> void:
	var accent := Style.accent().lightened(0.2)
	var debut := BULLES[0].x + TAILLE_BULLE.x / 2.0
	var fin := BULLES[1].x - TAILLE_BULLE.x / 2.0
	# Lueur large et douce, puis trait fin et net.
	for couche: Array in [[26.0, 0.05], [12.0, 0.12], [5.0, 0.3], [2.0, 0.95]]:
		calque.draw_line(
			Vector2(debut, 540), Vector2(fin, 540), Color(accent, couche[1]), couche[0], true
		)
	# Graduations, plus marquées toutes les cinq.
	var pas := 48.0
	var x := 960.0 - floorf((960.0 - debut) / pas) * pas
	while x <= fin:
		var grande := posmod(roundi((x - 960.0) / pas), 5) == 0
		var demi := 12.0 if grande else 6.0
		var couleur := Color(accent, 0.6 if grande else 0.3)
		calque.draw_line(Vector2(x, 540 - demi), Vector2(x, 540 + demi), couleur, 2.0, true)
		x += pas
	for centre: Vector2 in BULLES:
		var rect := Rect2(centre - TAILLE_BULLE / 2.0, TAILLE_BULLE)
		var boite := Style.boite(Color(Style.PANNEAU, 0.9), 30, 2, Color(accent, 0.7), 18)
		boite.shadow_color = Color(accent, 0.35)
		calque.draw_style_box(boite, rect)


## On peut rejoindre avant la partie, ou pendant : le nouveau joueur lit les règles, puis entre
## dans la partie au tour suivant (il ne vote pas à mi-chemin d'un vote). Plus de carte à
## piocher, plus d'arrivée : il ne jouerait pas.
func _on_rejoint(place: PlaceJoueur) -> void:
	if place.a_joueur or _terminee or (_en_partie and _pioche.is_empty()):
		return
	_bruitage.jouer("joueur_arrive")
	place.inscrire(_places.filter(func(p: PlaceJoueur) -> bool: return p.visible).find(place) + 1)
	if _en_partie:
		_arrivants.append(place)
		_maj_pioche()
	_maj_accueil_joueurs()


func _maj_accueil_joueurs() -> void:
	var inscrits := _places.any(func(p: PlaceJoueur) -> bool: return p.a_joueur)
	_commencer_partie.visible = inscrits and not _en_partie


func _rafraichir() -> void:
	_bulles[0].text = tr("bout_gauche")
	_bulles[1].text = tr("bout_droit")
	for bulle: Label in _bulles:
		Textes.ajuster(bulle, 30, 14)
	_maj_pioche()


## Le nombre de cartes restantes s'affiche sur la pioche de chaque joueur.
func _maj_pioche() -> void:
	for joueur: PlaceJoueur in _joueurs + _arrivants:
		joueur.montrer_pioche(_pioche.size() if _en_partie else -1)


# --- La partie -------------------------------------------------------------------------


func _commencer() -> void:
	if _en_partie:
		return
	_bruitage.jouer("clic")
	_en_partie = true
	_joueurs.clear()
	# Les places libres restent visibles : on peut encore rejoindre la partie.
	for place: PlaceJoueur in _places:
		if place.a_joueur:
			_joueurs.append(place)
	_maj_accueil_joueurs()
	_pioche = Pioche.tirer(
		Regles.difficulte, Regles.nombre_cartes(_joueurs.size(), Regles.difficulte)
	)
	if _pioche.is_empty():
		App.go_home()
		return
	var premiere := _nouvelle_carte(_pioche.pop_front())
	# Première carte : elle arrive face cachée au centre de la frise et se retourne.
	premiere.aller_vers(FRISE.get_center(), 0.0, 1.0, 0.0)
	premiere.montrer_dos()
	premiere.reveler_valeur()
	_frise.poser(premiere, 0)
	premiere.retourner(true, 0.35, 0.5)
	_maj_pioche()
	var index := 0
	while not _pioche.is_empty() and is_inside_tree():
		await _jouer_tour(_joueurs[index])
		index = (index + 1) % _joueurs.size()
	if is_inside_tree():
		_afficher_scores()


func _nouvelle_carte(evenement: Evenement) -> Carte:
	var carte := Carte.new(evenement)
	carte.couche = _couche
	_couche.add_child(carte)
	return carte


func _jouer_tour(place: PlaceJoueur) -> void:
	_joueurs.append_array(_arrivants)
	_arrivants.clear()
	_evenement = _pioche.pop_front()
	_maj_pioche()
	_courant = place
	_index_pose = -1
	for joueur: PlaceJoueur in _joueurs:
		if joueur == place:
			joueur.etat_tour(_evenement.texte())
		else:
			joueur.etat_spectateur(_evenement.texte())
	_carte = _nouvelle_carte(_evenement)
	_carte.piocher(place.centre_carte(), place.rotation)
	_carte.lachee.connect(_on_carte_lachee)
	_carte.deplacable = true
	place.demarrer_minuteur(Regles.TEMPS_JEU)
	await _attendre(Regles.TEMPS_JEU, true)
	# Temps écoulé alors que la carte est tenue au-dessus de la frise : elle compte comme posée.
	if _index_pose < 0 and _carte.est_tenue() and _frise.survole(_carte.centre_global()):
		_poser_carte()
	_carte.deplacable = false
	_frise.apercu(-1)
	for joueur: PlaceJoueur in _joueurs:
		joueur.etat_repos()
	if _index_pose < 0:
		await _temps_ecoule(place)
		return
	var bien_placee := _frise.est_bien_placee(_carte)
	if _joueurs.size() > 1:
		for joueur: PlaceJoueur in _joueurs:
			if joueur != place:
				joueur.vote = PlaceJoueur.Vote.AUCUN
				joueur.etat_vote()
				joueur.demarrer_minuteur(Regles.TEMPS_VOTE)
		await _attendre(Regles.TEMPS_VOTE, true)
		for joueur: PlaceJoueur in _joueurs:
			joueur.etat_repos()
	_montrer_resultat(place, bien_placee)
	await _attendre(Regles.TEMPS_RESULTAT)
	await _montrer_media(_evenement)
	for joueur: PlaceJoueur in _joueurs:
		joueur.cacher_resultat()
		joueur.cacher_media()
	_carte.cacher_resultat()
	_frise.ranger()
	_carte = null
	await _attendre(Regles.TEMPS_PLACER)


func _temps_ecoule(place: PlaceJoueur) -> void:
	place.montrer_resultat("temps_ecoule", Couleurs.erreur(), 0)
	_carte.disparaitre()
	_carte = null
	await _attendre(Regles.TEMPS_PLACER)
	place.cacher_resultat()


func _on_carte_lachee(carte: Carte) -> void:
	if carte != _carte or _index_pose >= 0:
		return
	if _frise.survole(carte.centre_global()):
		_poser_carte()
		_terminer_attente()
	else:
		_frise.apercu(-1)
		carte.aller_vers(_courant.centre_carte(), _courant.rotation, Carte.ECHELLE_MAIN)


func _poser_carte() -> void:
	_index_pose = _frise.index_pour(_carte.centre_global())
	_carte.deplacable = false
	_frise.poser(_carte, _index_pose)
	_courant.arreter_minuteur()
	_bruitage.jouer("carte_posee")


func _on_indice_demande(place: PlaceJoueur) -> void:
	if place != _courant or _index_pose >= 0 or _evenement == null:
		return
	_bruitage.jouer("clic")
	place.indice_utilise = true
	for joueur: PlaceJoueur in _joueurs:
		joueur.montrer_indice(_evenement.indice())


func _on_a_vote(_place: PlaceJoueur) -> void:
	_bruitage.jouer("clic")
	var restants := _joueurs.filter(
		func(p: PlaceJoueur) -> bool: return p != _courant and p.vote == PlaceJoueur.Vote.AUCUN
	)
	# Tout le monde a voté : on laisse une seconde pour changer d'avis.
	if restants.is_empty() and _attente.time_left > 1.0:
		_attente.start(1.0)


func _montrer_resultat(place: PlaceJoueur, bien_placee: bool) -> void:
	_carte.reveler_valeur()
	_carte.montrer_resultat(bien_placee)
	_bruitage.jouer("bonne_reponse" if bien_placee else "mauvaise_reponse")
	var bonne_reponse := PlaceJoueur.Vote.VRAI if bien_placee else PlaceJoueur.Vote.FAUX
	var cle := "bien_placee" if bien_placee else "mal_placee"
	var couleur := Couleurs.succes() if bien_placee else Couleurs.erreur()
	for joueur: PlaceJoueur in _joueurs:
		var gain := 0
		if joueur == place:
			if bien_placee:
				gain = (
					Regles.POINTS_AVEC_INDICE
					if joueur.indice_utilise
					else Regles.POINTS_BIEN_PLACEE
				)
			else:
				joueur.partie_parfaite = false
		elif joueur.vote == bonne_reponse:
			gain = Regles.POINTS_VOTE
		joueur.ajouter_points(gain)
		joueur.montrer_resultat(cle, couleur, gain)


## Photo ou vidéo de la carte, montrée dans chaque place.
func _montrer_media(evenement: Evenement) -> void:
	var video := evenement.video()
	if video != null:
		_video.stream = video
		_video.play()
		var image := _video.get_video_texture()
		for joueur: PlaceJoueur in _joueurs:
			joueur.montrer_image(image)
		var fin := Time.get_ticks_msec() + int(Regles.VIDEO_MAX * 1000.0)
		while is_inside_tree() and _video.is_playing() and Time.get_ticks_msec() < fin:
			App.register_activity()  # une vidéo n'est pas une absence de visiteur
			await get_tree().create_timer(0.25).timeout
		_video.stop()
		return
	var photo := evenement.photo()
	if photo != null:
		for joueur: PlaceJoueur in _joueurs:
			joueur.montrer_image(photo)
		await _attendre(Regles.TEMPS_PHOTO)


func _afficher_scores() -> void:
	_en_partie = false
	_terminee = true
	for joueur: PlaceJoueur in _joueurs:
		joueur.etat_repos()
	_bruitage.jouer("scores")
	var scores := TableauScores.new(_joueurs)
	add_child(scores)
	scores.rejouer.connect(func() -> void: SceneManager.change_scene(SCENE_JEU))
	scores.accueil.connect(App.go_home)


# --- Attentes --------------------------------------------------------------------------


## Attend `duree` secondes, ou moins si l'étape se termine avant (carte posée, votes).
func _attendre(duree: float, avec_tic := false) -> void:
	_tic = avec_tic
	_prochain_tic = 0.0
	_attente.start(duree)
	await _attente.timeout
	_tic = false


func _terminer_attente() -> void:
	if not _attente.is_stopped():
		_attente.stop()
		_attente.timeout.emit()
