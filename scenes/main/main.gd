extends Control
## Accueil, en trois écrans : l'écran titre (on touche pour jouer), le choix de la langue,
## le choix de la difficulté (qui lance la partie). La table se regarde des deux côtés :
## chaque intitulé est écrit deux fois, tête-bêche.

const SCENE_JEU := "res://scenes/jeu/jeu.tscn"
## Panneau des choix, au centre de l'écran.
const FENETRE := Rect2(470, 290, 980, 500)
const OPTION := Vector2(210, 210)
## Nom du jeu quand le pack n'en donne pas (emplacement `nom_du_jeu`).
const NOM_DU_JEU := "Chronomania"
## Rayon du cadran animé de l'écran titre.
const RAYON_CADRAN := 190.0
## Sur l'écran titre et l'écran des langues, les langues défilent : durée de chacune et du
## fondu, en secondes.
const DUREE_LANGUE := 4.0
const FONDU_LANGUE := 0.4

var _bruitage := Bruitage.new()
var _titre := Control.new()
var _langue := Control.new()
var _difficulte := Control.new()
var _cadran := Control.new()
## Labels à remplir à chaque changement de langue : [label, clé ou texte, traduire].
var _intitules: Array[Array] = []
var _textes_titre: Array[Label] = []
var _noms_jeu: Array[Label] = []
var _touchez: Array[Control] = []
## « Précédent » de l'écran des langues : il défile dans les langues, avec un fondu.
var _precedents_langue: Array[Control] = []
var _chrono_langue := 0.0


func _ready() -> void:
	Pioche.verifier()
	add_child(_bruitage)
	_creer_titre()
	_creer_choix(_langue, _options_langue(), _afficher.bind(_titre))
	var difficultes: Array[Dictionary] = []
	for i: int in Regles.DIFFICULTES.size():
		var niveau: String = Regles.DIFFICULTES[i]
		difficultes.append(
			{"niveau": i + 1, "cle": niveau, "action": _choisir_difficulte.bind(niveau)}
		)
	_creer_choix(_difficulte, difficultes, _afficher.bind(_langue))
	_afficher(_titre)
	_rafraichir()
	# Les trois écrans de l'accueil sont une seule scène : le socle ne la recharge pas à la
	# veille. Sans visiteur, on revient donc nous-mêmes à l'écran titre.
	Events.idle_timeout.connect(_afficher.bind(_titre))


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_rafraichir()


func _process(delta: float) -> void:
	# Écran titre et écran des langues (tant que le visiteur n'a pas choisi) : les textes
	# passent d'une langue à l'autre, avec un fondu.
	var opacite := 1.0
	var defile := _titre.visible or _langue.visible
	if defile and Localization.get_locales().size() > 1:
		_chrono_langue += delta
		if _chrono_langue >= DUREE_LANGUE:
			_chrono_langue = 0.0
			Localization.next_locale()
		opacite = clampf(minf(_chrono_langue, DUREE_LANGUE - _chrono_langue) / FONDU_LANGUE, 0, 1)
	for label: Label in _textes_titre:
		label.modulate.a = opacite
	for precedent: Control in _precedents_langue:
		precedent.modulate.a = opacite
	for touchez: Control in _touchez:
		touchez.modulate.a = opacite * (0.6 + 0.4 * sin(Time.get_ticks_msec() / 300.0))
	if _titre.visible:
		_cadran.queue_redraw()


# --- Écran titre -----------------------------------------------------------------------


## Cadran animé au centre ; dans chaque moitié (celle du haut retournée) : le nom du jeu, le
## sous-titre, l'accroche et l'invitation à toucher l'écran.
func _creer_titre() -> void:
	_ajouter_ecran(_titre)
	_titre.add_child(_cadran)
	_cadran.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Textes.placer(_cadran, Rect2(0, 0, 1920, 1080))
	_cadran.draw.connect(_dessiner_cadran)
	for haut: bool in [false, true]:
		var moitie := _moitie(_titre, haut)
		var jeu := Style.titre(96, HORIZONTAL_ALIGNMENT_CENTER, Color.WHITE, 24)
		jeu.text = NOM_DU_JEU
		_noms_jeu.append(jeu)
		jeu.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		jeu.add_theme_color_override("font_shadow_color", Color(Style.accent(), 0.35))
		jeu.add_theme_constant_override("shadow_offset_x", 0)
		jeu.add_theme_constant_override("shadow_offset_y", 4)
		moitie.add_child(jeu)
		Textes.placer(jeu, Rect2(160, 206, 1600, 104))
		var sous_titre := Style.titre(
			34, HORIZONTAL_ALIGNMENT_CENTER, Style.accent().lightened(0.35), 8
		)
		moitie.add_child(sous_titre)
		Textes.placer(sous_titre, Rect2(260, 312, 1400, 48))
		var accroche := Style.label(24, HORIZONTAL_ALIGNMENT_CENTER, Style.TEXTE_DOUX)
		moitie.add_child(accroche)
		Textes.placer(accroche, Rect2(360, 364, 1200, 64))
		_textes_titre.append_array([sous_titre, accroche])
		var touchez := BoutonTactile.new("toucher_ecran", 22)
		touchez.aspect = "discret"
		moitie.add_child(touchez)
		Textes.placer(touchez, Rect2(660, 446, 600, 60))
		_touchez.append(touchez)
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


## Règle graduée qui défile sous une aiguille fixe, pour un pack qui classe des grandeurs.
func _dessiner_regle() -> void:
	var centre := Vector2(960, 540)
	var accent := Style.accent().lightened(0.25)
	var pas := 48.0
	var portee := 620.0
	var decalage := Time.get_ticks_msec() / 1000.0 * 24.0
	var cran := int(decalage / pas)
	var reste := decalage - cran * pas
	_cadran.draw_circle(centre, RAYON_CADRAN * 0.62, Color(accent, 0.06), true, -1, true)
	for k: int in range(-14, 15):
		var x := k * pas + reste
		var fondu := clampf(1.0 - absf(x) / portee, 0.0, 1.0)
		var long := posmod(k - cran, 5) == 0
		var haut := 34.0 if long else 16.0
		_cadran.draw_line(
			centre + Vector2(x, -haut),
			centre + Vector2(x, haut),
			Color(accent, (0.7 if long else 0.35) * fondu),
			2.0,
			true
		)
		_cadran.draw_line(
			centre + Vector2(x, 0.0),
			centre + Vector2(x + pas, 0.0),
			Color(accent, 0.5 * fondu),
			2.0,
			true
		)
	_cadran.draw_line(
		centre - Vector2(0, 64), centre + Vector2(0, 64), Color(Style.OR, 0.9), 3.0, true
	)
	_cadran.draw_circle(centre, 7.0, Style.OR, true, -1, true)


## Cadran d'horloge : graduations, arcs qui tournent en sens inverse, lueur au centre.
func _dessiner_cadran() -> void:
	if not Evenement.est_chronologie():
		_dessiner_regle()
		return
	var centre := Vector2(960, 540)
	var temps := Time.get_ticks_msec() / 1000.0
	var accent := Style.accent().lightened(0.25)
	_cadran.draw_circle(centre, RAYON_CADRAN * 0.62, Color(accent, 0.06), true, -1, true)
	_cadran.draw_circle(centre, RAYON_CADRAN, Color(accent, 0.25), false, 2.0, true)
	for i: int in 60:
		var angle := TAU * i / 60.0
		var direction := Vector2.from_angle(angle)
		var longueur := 18.0 if i % 5 == 0 else 8.0
		var couleur := Color(accent, 0.7 if i % 5 == 0 else 0.3)
		_cadran.draw_line(
			centre + direction * (RAYON_CADRAN - 6.0),
			centre + direction * (RAYON_CADRAN - 6.0 - longueur),
			couleur,
			2.0,
			true
		)
	for arc: Array in [
		[RAYON_CADRAN + 22.0, temps * 0.35, 1.6, 4.0, 0.8],
		[RAYON_CADRAN + 22.0, temps * 0.35 + PI, 0.9, 4.0, 0.5],
		[RAYON_CADRAN * 0.78, -temps * 0.6, 2.4, 3.0, 0.6],
		[RAYON_CADRAN * 0.55, temps * 0.9, 1.2, 6.0, 0.45],
	]:
		_cadran.draw_arc(
			centre, arc[0], arc[1], arc[1] + arc[2], 64, Color(accent, arc[4]), arc[3], true
		)
	# Aiguille des secondes, qui fait le tour en une minute.
	var aiguille := Vector2.from_angle(temps / 60.0 * TAU - PI / 2.0)
	_cadran.draw_line(
		centre, centre + aiguille * RAYON_CADRAN * 0.7, Color(Style.OR, 0.9), 3.0, true
	)
	_cadran.draw_circle(centre, 7.0, Style.OR, true, -1, true)


# --- Écrans de choix (langue, difficulté) ------------------------------------------------


func _options_langue() -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	for locale: String in Localization.get_locales():
		(
			options
			. append(
				{
					"code": locale.get_slice("_", 0).to_upper(),
					"texte": Localization.get_language_name(locale),
					"action": _choisir_langue.bind(locale),
				}
			)
		)
	return options


## Écran de choix : panneau central avec une carte par option ; l'intitulé est sous la carte,
## et au-dessus à l'envers pour l'autre côté de la table.
func _creer_choix(ecran: Control, options: Array[Dictionary], retour: Callable) -> void:
	_ajouter_ecran(ecran)
	var panneau := Control.new()
	panneau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ecran.add_child(panneau)
	Textes.placer(panneau, FENETRE)
	panneau.draw.connect(
		func() -> void: panneau.draw_style_box(Style.panneau(34), Rect2(Vector2.ZERO, FENETRE.size))
	)
	var pas := minf(280.0, 900.0 / options.size())
	var debut := 960.0 - pas * (options.size() - 1) / 2.0
	for i: int in options.size():
		var option := options[i]
		var centre := Vector2(debut + i * pas, 540)
		var taille := OPTION * minf(1.0, (pas - 30.0) / OPTION.x)
		var bouton := BoutonTactile.new(option.get("code", ""), 76, false)
		bouton.aspect = "carte"
		ecran.add_child(bouton)
		Textes.placer(bouton, Rect2(centre - taille / 2.0, taille))
		bouton.appuye.connect(option.action)
		if option.has("niveau"):
			_ajouter_jauge(bouton, option.niveau)
		for haut: bool in [false, true]:
			var intitule := Style.titre(28, HORIZONTAL_ALIGNMENT_CENTER, Color.WHITE, 3)
			ecran.add_child(intitule)
			var y := centre.y - taille.y / 2.0 - 58.0 if haut else centre.y + taille.y / 2.0 + 14.0
			Textes.placer(intitule, Rect2(centre.x - pas / 2.0, y, pas, 44))
			intitule.pivot_offset = intitule.size / 2.0
			intitule.rotation = PI if haut else 0.0
			if option.has("cle"):
				_intitules.append([intitule, option.cle, true])
			else:
				_intitules.append([intitule, option.texte, false])
	# « Précédent », dans deux coins opposés.
	for haut: bool in [false, true]:
		var precedent := BoutonTactile.new("precedent", 22)
		precedent.aspect = "discret"
		ecran.add_child(precedent)
		var rect := Rect2(1654, 16, 250, 60) if haut else Rect2(16, 1004, 250, 60)
		Textes.placer(precedent, rect)
		precedent.pivot_offset = rect.size / 2.0
		precedent.rotation = PI if haut else 0.0
		if ecran == _langue:
			_precedents_langue.append(precedent)
		precedent.appuye.connect(
			func() -> void:
				_bruitage.jouer("clic")
				retour.call()
		)


## Jauge de difficulté : trois barres, dont `niveau` allumées (vert, ambre, rouge).
func _ajouter_jauge(bouton: BoutonTactile, niveau: int) -> void:
	var jauge := Control.new()
	jauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bouton.add_child(jauge)
	jauge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var couleurs: Array[Color] = [Couleurs.succes(), Style.OR, Couleurs.erreur()]
	jauge.draw.connect(
		func() -> void:
			var largeur := jauge.size.x * 0.16
			var ecart := largeur * 0.5
			var total := largeur * 3 + ecart * 2
			var x0 := (jauge.size.x - total) / 2.0
			for i: int in 3:
				var hauteur := jauge.size.y * (0.28 + 0.16 * i)
				var rect := Rect2(
					x0 + i * (largeur + ecart), jauge.size.y * 0.74 - hauteur, largeur, hauteur
				)
				var allumee := i < niveau
				var couleur := couleurs[niveau - 1] if allumee else Color(1, 1, 1, 0.12)
				jauge.draw_style_box(Style.boite(couleur, 8), rect)
	)


# --- Outils ----------------------------------------------------------------------------


## Écran plein, sur le fond de la table.
func _ajouter_ecran(ecran: Control) -> void:
	ecran.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ecran)
	Textes.placer(ecran, Rect2(0, 0, 1920, 1080))
	Style.ajouter_fond(ecran, "ecrans.table")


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
	var nom := Content.text("nom_du_jeu")
	for jeu: Label in _noms_jeu:
		jeu.text = nom if not nom.is_empty() else NOM_DU_JEU
		Textes.ajuster(jeu, 96, 40)
	for i: int in range(0, _textes_titre.size(), 2):
		_textes_titre[i].text = Content.text("titre")
		_textes_titre[i + 1].text = Content.text("accroche")
		Textes.ajuster(_textes_titre[i], 34, 18)
		Textes.ajuster(_textes_titre[i + 1], 24, 14)
	for intitule: Array in _intitules:
		var label: Label = intitule[0]
		label.text = tr(intitule[1]) if intitule[2] else intitule[1]
		Textes.ajuster(label, 28, 14)


func _choisir_langue(locale: String) -> void:
	_bruitage.jouer("clic")
	Localization.set_locale(locale)
	_afficher(_difficulte)


func _choisir_difficulte(niveau: String) -> void:
	_bruitage.jouer("clic")
	Regles.difficulte = niveau
	SceneManager.change_scene(SCENE_JEU)
