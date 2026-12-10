extends Control
## Accueil, en trois écrans comme l'ancien jeu : l'écran titre (logo, on touche pour jouer),
## le choix de la langue (drapeaux), le choix de la difficulté (qui lance la partie).
## La table se regarde des deux côtés : chaque intitulé est écrit deux fois, tête-bêche.

const SCENE_JEU := "res://scenes/jeu/jeu.tscn"
## Fenêtre de choix d'origine (450 × 258), agrandie au centre de l'écran.
const FENETRE := Rect2(501, 277, 918, 526)
const ICONE := Vector2(220, 228)
## Drapeaux de l'ancien jeu ; une autre langue a un bouton texte.
const DRAPEAUX := {"fr": "langue_fr", "en": "langue_en", "es": "langue_es"}
## Dans l'image titre d'origine, le logo est à y = 468 (au-dessus des boutons de thème de
## l'ancien jeu) : on la descend pour le centrer, la table se regardant des deux côtés.
const DECALAGE_TITRE := 72.0
## Sur l'écran titre, les langues défilent : durée de chacune et du fondu, en secondes.
const DUREE_LANGUE := 4.0
const FONDU_LANGUE := 0.4

var _bruitage := Bruitage.new()
var _titre := Control.new()
var _langue := Control.new()
var _difficulte := Control.new()
## Labels à remplir à chaque changement de langue : [label, clé ou texte, traduire].
var _intitules: Array[Array] = []
var _textes_titre: Array[Label] = []
var _touchez: Array[Label] = []
var _chrono_langue := 0.0


func _ready() -> void:
	Pioche.verifier()
	add_child(_bruitage)
	_creer_titre()
	_creer_choix(_langue, _options_langue(), _afficher.bind(_titre))
	var difficultes: Array[Dictionary] = []
	for niveau: String in Regles.DIFFICULTES:
		(
			difficultes
			. append(
				{
					"icone": "difficulte_" + niveau,
					"cle": niveau,
					"action": _choisir_difficulte.bind(niveau),
				}
			)
		)
	_creer_choix(_difficulte, difficultes, _afficher.bind(_langue))
	_afficher(_titre)
	_rafraichir()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_rafraichir()


func _process(delta: float) -> void:
	# Écran titre : les textes passent d'une langue à l'autre, avec un fondu.
	var opacite := 1.0
	if _titre.visible and Localization.get_locales().size() > 1:
		_chrono_langue += delta
		if _chrono_langue >= DUREE_LANGUE:
			_chrono_langue = 0.0
			Localization.next_locale()
		opacite = clampf(minf(_chrono_langue, DUREE_LANGUE - _chrono_langue) / FONDU_LANGUE, 0, 1)
	for label: Label in _textes_titre:
		label.modulate.a = opacite
	for label: Label in _touchez:
		label.modulate.a = opacite * (0.55 + 0.45 * sin(Time.get_ticks_msec() / 300.0))


# --- Écran titre -----------------------------------------------------------------------


func _creer_titre() -> void:
	_ajouter_ecran(_titre, "ecrans.accueil", DECALAGE_TITRE)
	for haut: bool in [false, true]:
		var moitie := _moitie(_titre, haut)
		var nom := Interface.label_digital(54)
		moitie.add_child(nom)
		Textes.placer(nom, Rect2(260, 270, 1400, 70))
		var accroche := Interface.label_gras(26)
		moitie.add_child(accroche)
		Textes.placer(accroche, Rect2(360, 346, 1200, 76))
		_textes_titre.append_array([nom, accroche])
		var touchez := Interface.label_digital(36)
		moitie.add_child(touchez)
		Textes.placer(touchez, Rect2(260, 452, 1400, 60))
		_touchez.append(touchez)
		_intitules.append([touchez, "toucher_ecran", true])
	# Tout l'écran est un bouton : on touche n'importe où pour commencer.
	var partout := BoutonTactile.new()
	partout.modulate.a = 0.0
	_titre.add_child(partout)
	Textes.placer(partout, Rect2(0, 0, 1920, 1080))
	partout.appuye.connect(
		func() -> void:
			_bruitage.jouer("clic")
			_afficher(_langue)
	)


# --- Écrans de choix (langue, difficulté) ------------------------------------------------


func _options_langue() -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	for locale: String in Localization.get_locales():
		(
			options
			. append(
				{
					"icone": DRAPEAUX.get(locale, ""),
					"texte": Localization.get_language_name(locale),
					"action": _choisir_langue.bind(locale),
				}
			)
		)
	return options


## Écran de choix : fond de la table, trait de la frise, fenêtre d'origine avec une icône par
## option ; l'intitulé est sous l'icône, et au-dessus à l'envers pour l'autre côté.
func _creer_choix(ecran: Control, options: Array[Dictionary], retour: Callable) -> void:
	_ajouter_ecran(ecran, "ecrans.table")
	ecran.add_child(Interface.texture("frise", Rect2(0, 540 - 63.5, 1920, 127)))
	ecran.add_child(Interface.texture("fenetre_choix", FENETRE))
	var pas := minf(270.0, 820.0 / options.size())
	var debut := 960.0 - pas * (options.size() - 1) / 2.0
	for i: int in options.size():
		var option := options[i]
		var centre := Vector2(debut + i * pas, 540)
		var icone: String = option.get("icone", "")
		var bouton: BoutonTactile
		if icone.is_empty():
			bouton = BoutonTactile.new(option.get("texte", ""), 30, false)
		else:
			bouton = BoutonTactile.image(Interface.image(icone))
		var taille := ICONE * minf(1.0, (pas - 20.0) / ICONE.x)
		ecran.add_child(bouton)
		Textes.placer(bouton, Rect2(centre - taille / 2.0, taille))
		bouton.appuye.connect(option.action)
		for haut: bool in [false, true]:
			# Police grasse : la police digitale n'a pas toutes les lettres (le « Ç »).
			var intitule := Interface.label_gras(32)
			intitule.uppercase = true
			ecran.add_child(intitule)
			var y := centre.y - taille.y / 2.0 - 62.0 if haut else centre.y + taille.y / 2.0 + 14.0
			Textes.placer(intitule, Rect2(centre.x - pas / 2.0, y, pas, 48))
			intitule.pivot_offset = intitule.size / 2.0
			intitule.rotation = PI if haut else 0.0
			if option.has("cle"):
				_intitules.append([intitule, option.cle, true])
			else:
				_intitules.append([intitule, option.texte, false])
	# « Précédent », dans deux coins opposés.
	for haut: bool in [false, true]:
		var precedent := BoutonTactile.new("precedent", 26)
		ecran.add_child(precedent)
		var rect := Rect2(1676, 12, 232, 60) if haut else Rect2(12, 1008, 232, 60)
		Textes.placer(precedent, rect)
		precedent.pivot_offset = rect.size / 2.0
		precedent.rotation = PI if haut else 0.0
		precedent.appuye.connect(
			func() -> void:
				_bruitage.jouer("clic")
				retour.call()
		)


# --- Outils ----------------------------------------------------------------------------


## Écran plein, avec son image de fond. Si l'image est décalée vers le bas, la bande
## découverte en haut prend la couleur du coin de l'image.
func _ajouter_ecran(ecran: Control, image: String, decalage := 0.0) -> void:
	ecran.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ecran)
	Textes.placer(ecran, Rect2(0, 0, 1920, 1080))
	var texture := Content.image(image) if Content.has(image) else Content.image("ecrans.table")
	if decalage > 0.0 and texture != null:
		var bande := ColorRect.new()
		bande.color = texture.get_image().get_pixel(0, 0)
		bande.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ecran.add_child(bande)
		Textes.placer(bande, Rect2(0, 0, 1920, decalage + 2))
	var fond := TextureRect.new()
	fond.texture = texture
	fond.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fond.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ecran.add_child(fond)
	Textes.placer(fond, Rect2(0, decalage, 1920, 1080))


## Moitié d'écran (540 px de haut) ; celle du haut est retournée pour l'autre côté.
func _moitie(ecran: Control, haut: bool) -> Control:
	var moitie := Control.new()
	moitie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ecran.add_child(moitie)
	Textes.placer(moitie, Rect2(0, 0 if haut else 540, 1920, 540))
	moitie.pivot_offset = Vector2(960, 270)
	moitie.rotation = PI if haut else 0.0
	return moitie


func _afficher(ecran: Control) -> void:
	_chrono_langue = 0.0
	for autre: Control in [_titre, _langue, _difficulte]:
		autre.visible = autre == ecran


func _rafraichir() -> void:
	for i: int in range(0, _textes_titre.size(), 2):
		_textes_titre[i].text = Content.text("titre")
		_textes_titre[i + 1].text = Content.text("accroche")
		Textes.ajuster(_textes_titre[i], 54, 24)
		Textes.ajuster(_textes_titre[i + 1], 26, 14)
	for intitule: Array in _intitules:
		var label: Label = intitule[0]
		label.text = tr(intitule[1]) if intitule[2] else intitule[1]
		Textes.ajuster(label, 32 if label.uppercase else 36, 14)


func _choisir_langue(locale: String) -> void:
	_bruitage.jouer("clic")
	Localization.set_locale(locale)
	_afficher(_difficulte)


func _choisir_difficulte(niveau: String) -> void:
	_bruitage.jouer("clic")
	Regles.difficulte = niveau
	SceneManager.change_scene(SCENE_JEU)
