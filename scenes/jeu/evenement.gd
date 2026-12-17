class_name Evenement
extends RefCounted
## Une carte du pack (élément de la liste `evenements`). Les textes sont relus à chaque appel,
## donc dans la langue active.

## Place dans le classement, de la plus petite valeur à la plus grande ; deux cartes de même
## valeur ont le même rang (voir Pioche.evenements).
var rang := 0
## Numéro de la carte dans la liste du pack, à partir de 1 (messages d'erreur).
var numero := 0

var _item: ContentItem


func _init(item: ContentItem, position: int) -> void:
	_item = item
	rang = position
	numero = position + 1


## Valeur telle qu'on la lit (« 21.07.1969 », « 1,70 m »), révélée une fois la carte posée.
func valeur_affichee() -> String:
	return _item.text("valeur_affichee")


func texte() -> String:
	return _item.text("evenement")


func indice() -> String:
	return _item.text("indice")


func difficulte() -> String:
	return _item.choice("difficulte")


func a_valeur() -> bool:
	return _item.has("valeur")


## Vrai si le pack classe des événements datés, faux s'il classe des grandeurs (longueur,
## vitesse, volume…). Sans réponse, c'est la chronologie.
static func est_chronologie() -> bool:
	return Content.choice("classement") != "grandeur"


## Valeur de classement. En chronologie, c'est l'année, et avant J.-C. le jour s'ajoute à
## l'année : -44,0315 (15 mars) se range après -44,0101 (1er janvier), pas avant. En grandeur,
## c'est la mesure telle quelle.
func valeur() -> float:
	var nombre := _item.number("valeur")
	if not est_chronologie():
		return nombre
	var entiere := float(int(nombre))
	return entiere + absf(nombre - entiere)


## Code de la famille de la carte.
func categorie() -> String:
	return _item.text("categorie")


## Famille de la carte (élément de la liste `categories`), ou null.
func famille() -> ContentItem:
	var code := categorie()
	for item: ContentItem in Content.list("categories"):
		if item.text("code") == code:
			return item
	return null


func nom_famille() -> String:
	var item := famille()
	return item.text("nom") if item != null else ""


## Couleur de fond de la famille, ou `repli`.
func couleur(repli: Color) -> Color:
	var item := famille()
	return item.color("couleur", repli) if item != null else repli


## Illustration propre à la carte, sinon celle de sa famille, ou null.
func illustration() -> Texture2D:
	if _item.has("illustration"):
		return _item.image("illustration")
	var item := famille()
	return item.image("image") if item != null else null


func photo() -> Texture2D:
	return _item.image("photo") if _item.has("photo") else null


func video() -> VideoStream:
	return _item.video("video") if _item.has("video") else null


func a_photo() -> bool:
	return _item.has("photo")


func a_video() -> bool:
	return _item.has("video")
