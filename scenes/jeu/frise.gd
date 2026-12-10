class_name Frise
extends Control
## La frise chronologique, au centre de la table (le trait lumineux et les bulles PASSÉ /
## FUTUR sont dessinés par la table). Les cartes y sont alignées de gauche à droite ; on la
## fait défiler au doigt quand elles ne tiennent plus.

const ESPACE := Carte.TAILLE.x + 22.0
## Marge autour de la frise où une carte lâchée compte encore comme posée.
const MARGE_SURVOL := 50.0
## Bord de la frise où une carte tenue la fait défiler.
const BORD_DEFILEMENT := 90.0
const VITESSE_DEFILEMENT := 500.0

var _cartes: Array[Carte] = []
var _contenu := Control.new()
var _decalage := 0.0
var _trou := -1
var _doigt := -1


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_contenu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_contenu)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var toucher := event as InputEventScreenTouch
		if toucher.pressed and _doigt < 0:
			if Rect2(Vector2.ZERO, size).has_point(Textes.position_locale(self, event)):
				_doigt = toucher.index
		elif not toucher.pressed and toucher.index == _doigt:
			_doigt = -1
	elif event is InputEventScreenDrag and (event as InputEventScreenDrag).index == _doigt:
		defiler((event as InputEventScreenDrag).relative.x)


func vider() -> void:
	for carte: Carte in _cartes:
		carte.queue_free()
	_cartes.clear()
	_decalage = 0.0
	_trou = -1


func nombre() -> int:
	return _cartes.size()


## Pose une carte à l'index donné (elle quitte son calque en gardant sa place à l'écran).
func poser(carte: Carte, index: int) -> void:
	carte.reparent(_contenu, true)
	carte.mode_frise(true)
	_cartes.insert(clampi(index, 0, _cartes.size()), carte)
	_trou = -1
	centrer_sur(_cartes.find(carte))
	_disposer(0.35)
	carte.atterrir(0.3)


## Remet les cartes dans l'ordre chronologique (après le résultat d'une carte mal placée).
func ranger() -> void:
	_cartes.sort_custom(
		func(a: Carte, b: Carte) -> bool: return a.evenement.rang < b.evenement.rang
	)
	_disposer(0.6)


func est_bien_placee(carte: Carte) -> bool:
	var index := _cartes.find(carte)
	if index < 0:
		return false
	var rang := carte.evenement.rang
	var avant_ok := index == 0 or _cartes[index - 1].evenement.rang < rang
	var apres_ok := index == _cartes.size() - 1 or _cartes[index + 1].evenement.rang > rang
	return avant_ok and apres_ok


## Vrai si un point (global) est sur la frise ou tout près.
func survole(point: Vector2) -> bool:
	var local := get_global_transform().affine_inverse() * point
	return Rect2(Vector2.ZERO, size).grow(MARGE_SURVOL).has_point(local)


## Index où irait une carte lâchée au point (global) donné.
func index_pour(point: Vector2) -> int:
	var x := (get_global_transform().affine_inverse() * point).x
	var index := 0
	for i: int in _cartes.size():
		if _centre_x(i, false) < x:
			index = i + 1
	return index


## Ouvre une place à l'index donné pour la carte tenue (-1 : referme).
func apercu(index: int) -> void:
	if index != _trou:
		_trou = index
		_disposer(0.15)


## Fait défiler la frise quand une carte tenue approche d'un bord.
func defiler_vers(point: Vector2, delta: float) -> void:
	var x := (get_global_transform().affine_inverse() * point).x
	if x < BORD_DEFILEMENT:
		defiler(VITESSE_DEFILEMENT * delta)
	elif x > size.x - BORD_DEFILEMENT:
		defiler(-VITESSE_DEFILEMENT * delta)


func defiler(dx: float) -> void:
	var limite := maxf(0.0, ((_cartes.size() - 1) * ESPACE + Carte.TAILLE.x - size.x) / 2.0)
	limite += ESPACE if _trou >= 0 else 0.0
	_decalage = clampf(_decalage + dx, -limite, limite)
	_disposer(0.0)


func centrer_sur(index: int) -> void:
	_decalage = -(index - (_cartes.size() - 1) / 2.0) * ESPACE
	defiler(0.0)


func _centre_x(index: int, avec_trou := true) -> float:
	var x := size.x / 2.0 + (index - (_cartes.size() - 1) / 2.0) * ESPACE + _decalage
	if avec_trou and _trou >= 0:
		x += ESPACE / 2.0 if index >= _trou else -ESPACE / 2.0
	return x


func _disposer(duree: float) -> void:
	for i: int in _cartes.size():
		var centre := Vector2(_centre_x(i), size.y / 2.0)
		_cartes[i].aller_vers(centre, 0.0, 1.0, duree)
