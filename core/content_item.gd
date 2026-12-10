class_name ContentItem
extends RefCounted
## Lecture du contenu déclaré par le schéma (voir docs/schema.md).
##
## Content.text("titre"), Content.image("ecrans.accueil")… passent par l'élément racine.
## Content.list("questions") renvoie un ContentItem par élément de la liste, qui se lit avec
## les mêmes fonctions : item.text("question").
##
## Un emplacement s'adresse par son chemin, avec des points, à travers les groupes. Lire un
## emplacement absent du schéma, ou avec la mauvaise fonction, est une erreur signalée. Une
## valeur traduite est donnée dans la langue active : la relire quand la langue change
## (NOTIFICATION_TRANSLATION_CHANGED). Un emplacement optionnel laissé vide renvoie une valeur
## neutre ("", 0, false, null) sans erreur ; has() permet de le tester.

## Identifiant de l'élément dans une liste à éléments fixes (`fixes`), vide sinon.
var id := ""

var _fields: Array = []
var _values: Dictionary = {}
var _where := ""


func _init(fields: Array = [], values: Dictionary = {}, where := "") -> void:
	_fields = fields
	_values = values
	_where = where
	id = str(values.get("id", ""))


## Valeurs brutes de l'élément, telles que dans content.json.
func get_values() -> Dictionary:
	return _values


## Vrai si l'emplacement est déclaré et rempli dans le pack.
func has(slot: String) -> bool:
	var found := _find(slot, "", false)
	return not found.is_empty() and found.value != null


func text(slot: String) -> String:
	var value: Variant = _value(slot, "texte")
	return str(value) if value is String else ""


func number(slot: String) -> float:
	var value: Variant = _value(slot, "nombre")
	return float(value) if value is float or value is int else 0.0


func flag(slot: String) -> bool:
	return _value(slot, "oui_non") == true


## Valeur (`valeur`) de l'option choisie.
func choice(slot: String) -> String:
	var value: Variant = _value(slot, "choix")
	return str(value) if value is String else ""


## Couleur, ou `fallback` si l'emplacement est vide ou mal écrit.
func color(slot: String, fallback := Color.WHITE) -> Color:
	var value: Variant = _value(slot, "couleur")
	return Color.html(value) if PackChecker.is_color(value) else fallback


func image(slot: String) -> Texture2D:
	var file := _file(slot, "image")
	return Content.load_texture(file) if not file.is_empty() else null


func sound(slot: String) -> AudioStream:
	var file := _file(slot, "son")
	return Content.load_audio(file) if not file.is_empty() else null


func video(slot: String) -> VideoStream:
	var file := _file(slot, "video")
	return Content.load_video(file) if not file.is_empty() else null


func font(slot: String) -> FontFile:
	var file := _file(slot, "police")
	return Content.load_font(file) if not file.is_empty() else null


## Fichier de sous-titres WebVTT d'un son ou d'une vidéo, dans la langue active : chemin
## complet, ou vide s'il n'y en a pas.
func subtitles(slot: String) -> String:
	var found := _find(slot, "", true)
	if found.is_empty() or found.value == null:
		return ""
	if found.field.type not in ["son", "video"] or not found.field.get("sous_titres", false):
		Content.report_error("%s : pas de sous-titres déclarés dans le schéma" % found.where)
		return ""
	var file: Variant = Content.localize(found.value.get("sous_titres", {}), found.where)
	return Content.file_path(str(file)) if file is String else ""


## Éléments d'une liste, dans l'ordre du pack.
func list(slot: String) -> Array[ContentItem]:
	var items: Array[ContentItem] = []
	var found := _find(slot, "liste", true)
	if found.is_empty() or not found.value is Array:
		return items
	var index := 0
	for value: Variant in found.value:
		index += 1
		if value is Dictionary:
			var where := "%s[%d]" % [found.where, index]
			items.append(ContentItem.new(found.field.champs, value, where))
	return items


## Chemin relatif au pack du média d'un emplacement, dans la langue active.
func _file(slot: String, type: String) -> String:
	var value: Variant = _value(slot, type)
	if value is Dictionary and value.has("fichier"):  # son ou vidéo avec sous-titres
		value = Content.localize(value.fichier, _join(_where, slot))
	return str(value) if value is String else ""


## Valeur d'un emplacement, traduite dans la langue active.
func _value(slot: String, type: String) -> Variant:
	var found := _find(slot, type, true)
	if found.is_empty() or found.value == null:
		return null
	var value: Variant = found.value
	if found.field.get("traduit", false) and not (value is Dictionary and value.has("fichier")):
		value = Content.localize(value, found.where)
	return value


## Cherche l'emplacement `slot` (chemin à points à travers les groupes).
## Renvoie { field, value, where }, ou {} (et signale l'erreur) s'il n'est pas déclaré ou
## n'a pas le type attendu (`type` vide : tout type).
func _find(slot: String, type: String, report: bool) -> Dictionary:
	var fields := _fields
	var values: Variant = _values
	var where := _where
	var field: Dictionary = {}
	for part: String in slot.split("."):
		where = _join(where, part)
		field = {}
		for candidate: Dictionary in fields:
			if candidate.get("id") == part:
				field = candidate
				break
		if field.is_empty():
			if report:
				Content.report_error("%s : emplacement absent du schéma" % where)
			return {}
		values = values.get(part) if values is Dictionary else null
		fields = field.get("champs", []) if field.type == "groupe" else []
	if not type.is_empty() and field.type != type:
		if report:
			Content.report_error(
				"%s : emplacement de type %s, lu comme %s" % [where, field.type, type]
			)
		return {}
	if values == null and report and not field.get("optionnel", false):
		Content.report_error("%s : manquant dans le pack" % where)
	return {"field": field, "value": values, "where": where}


static func _join(parent: String, slot: String) -> String:
	return slot if parent.is_empty() else "%s.%s" % [parent, slot]
