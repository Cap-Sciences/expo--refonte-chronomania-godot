class_name Evenement
extends RefCounted
## Une carte du pack (élément de la liste `evenements`). Les textes sont relus à chaque appel,
## donc dans la langue active.

## Place dans l'ordre chronologique : la position dans la liste du pack.
var rang := 0

var _item: ContentItem


func _init(item: ContentItem, rang_chronologique: int) -> void:
	_item = item
	rang = rang_chronologique


func date() -> String:
	return _item.text("date")


func texte() -> String:
	return _item.text("evenement")


func indice() -> String:
	return _item.text("indice")


func difficulte() -> String:
	return _item.choice("difficulte")


func categorie() -> int:
	return int(_item.number("categorie"))


## Illustration de la catégorie de la carte, ou null.
func illustration() -> Texture2D:
	var categories := Content.list("categories")
	var index := categorie() - 1
	if index < 0 or index >= categories.size():
		return null
	return categories[index].image("image")


func photo() -> Texture2D:
	return _item.image("photo") if _item.has("photo") else null


func video() -> VideoStream:
	return _item.video("video") if _item.has("video") else null


func a_photo() -> bool:
	return _item.has("photo")


func a_video() -> bool:
	return _item.has("video")
