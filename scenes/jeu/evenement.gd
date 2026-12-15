class_name Evenement
extends RefCounted
## Une carte du pack (élément de la liste `evenements`). Les textes sont relus à chaque appel,
## donc dans la langue active.

## Place dans l'ordre chronologique (voir Pioche.evenements).
var rang := 0
## Numéro de la carte dans la liste du pack, à partir de 1 (messages d'erreur).
var numero := 0

var _item: ContentItem


func _init(item: ContentItem, position: int) -> void:
	_item = item
	rang = position
	numero = position + 1


func date() -> String:
	return _item.text("date")


func texte() -> String:
	return _item.text("evenement")


func indice() -> String:
	return _item.text("indice")


func difficulte() -> String:
	return _item.choice("difficulte")


func a_annee() -> bool:
	return _item.has("annee")


## Année de classement. Avant J.-C., le jour s'ajoute à l'année : -44,0315 (15 mars) se range
## après -44,0101 (1er janvier), pas avant.
func annee() -> float:
	var valeur := _item.number("annee")
	var entiere := float(int(valeur))
	return entiere + absf(valeur - entiere)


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
