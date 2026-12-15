class_name PackChecker
extends RefCounted
## Vérifie un pack de contenu contre le schéma du programme (voir docs/schema.md), sans code
## propre au jeu.
##
## Deux sortes de problèmes :
##   - bloquants (`fatal`) : le jeu ne pourrait pas lire le contenu (autre programme, valeur
##     obligatoire absente, mauvais type, fichier introuvable…). Le pack est alors sauté ;
##   - signalés (`errors`) : le jeu sait faire avec (traduction manquante, texte trop long,
##     image aux mauvaises dimensions…). Le pack est utilisé, l'erreur s'affiche dans l'overlay
##     et dans --validate.
## Les contrôles qui lisent les médias (dimensions, durée, police lisible, sous-titres) sont
## coûteux : ils ne sont faits qu'avec `deep` (--validate).

const CONTENT_FILE := "content.json"

var schema: ContentSchema
var dir := ""
var locales := PackedStringArray()
var deep := false
## Problèmes bloquants.
var fatal := PackedStringArray()
## Problèmes signalés, le pack restant utilisable.
var errors := PackedStringArray()
## Contenu de content.json, s'il a pu être lu.
var content: Dictionary = {}


## Vérifie le pack du dossier `pack_dir`, dont le manifeste est déjà lu et bien formé.
static func check(
	pack_schema: ContentSchema, pack_dir: String, manifest: Dictionary, with_media := false
) -> PackChecker:
	var checker := PackChecker.new()
	checker.schema = pack_schema
	checker.dir = pack_dir
	checker.locales = PackedStringArray(manifest.get("locales", []))
	checker.deep = with_media
	checker._run(manifest)
	return checker


## Charge un média du pack : ressource importée pour res://, lecture directe sinon.
## `kind` : image, son, video ou police. Renvoie null si le fichier est illisible.
static func load_media(full: String, kind: String) -> Resource:
	if full.begins_with("res://"):
		return load(full) if ResourceLoader.exists(full) else null
	match kind:
		"image":
			var image := Image.load_from_file(full)
			return ImageTexture.create_from_image(image) if image else null
		"son":
			match full.get_extension().to_lower():
				"ogg":
					return AudioStreamOggVorbis.load_from_file(full)
				"mp3":
					return AudioStreamMP3.load_from_file(full)
				"wav":
					return AudioStreamWAV.load_from_file(full)
		"video":
			var stream := VideoStreamTheora.new()
			stream.file = full
			return stream if FileAccess.file_exists(full) else null
		"police":
			var font := FontFile.new()
			return font if font.load_dynamic_font(full) == OK else null
	return null


func _fatal(message: String) -> void:
	fatal.append(message)


func _error(message: String) -> void:
	errors.append(message)


func _run(manifest: Dictionary) -> void:
	var programme := str(manifest.get("programme", ""))
	if programme.is_empty():
		_fatal('manifest.json : "programme" manquant (attendu "%s")' % schema.get_programme())
		return
	if programme != schema.get_programme():
		_fatal(
			(
				'manifest.json : pack pour le programme "%s", celui-ci est "%s"'
				% [programme, schema.get_programme()]
			)
		)
		return
	var version: Variant = manifest.get("version_contenu")
	if not ContentSchema.is_int(version) or int(version) != schema.get_version_contenu():
		_fatal(
			(
				"manifest.json : version_contenu %s, ce programme attend %d"
				% [_num(version), schema.get_version_contenu()]
			)
		)
		return
	var full := dir.path_join(CONTENT_FILE)
	if not FileAccess.file_exists(full):
		_fatal("%s introuvable" % CONTENT_FILE)
		return
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(full)) != OK:
		_fatal("%s ligne %d : %s" % [CONTENT_FILE, json.get_error_line(), json.get_error_message()])
		return
	if not json.data is Dictionary:
		_fatal("%s doit être un objet JSON" % CONTENT_FILE)
		return
	content = json.data
	_check_fields(schema.get_emplacements(), content, "", ["charte"])
	if content.has("charte"):
		_check_charte(content.charte)


func _check_fields(fields: Array, values: Dictionary, parent: String, extra := []) -> void:
	var ids := extra.duplicate()
	for field: Dictionary in fields:
		var id := str(field.id)
		ids.append(id)
		var where := id if parent.is_empty() else "%s.%s" % [parent, id]
		if values.get(id) == null:
			if not field.get("optionnel", false):
				_fatal("%s : manquant" % where)
			continue
		_check_value(field, values[id], where)
	for key: Variant in values:
		if key not in ids:
			_error('%s : "%s" ne figure pas dans le schéma (ignoré)' % [_where(parent), key])


func _check_value(field: Dictionary, value: Variant, where: String) -> void:
	var type := str(field.type)
	if type in ["son", "video"] and field.get("sous_titres", false):
		if not value is Dictionary or not value.has("fichier"):
			_fatal('%s : attendu { "fichier": …, "sous_titres": { … } }' % where)
			return
		_check_translated(field, value.fichier, where)
		_check_subtitles(value.get("sous_titres"), where)
		return
	_check_translated(field, value, where)


func _check_translated(field: Dictionary, value: Variant, where: String) -> void:
	if not field.get("traduit", false):
		_check_single(field, value, where)
		return
	if not value is Dictionary:
		_fatal('%s : valeur traduite attendue, { "fr": …, "en": … }' % where)
		return
	var found := false
	for locale: String in locales:
		var translated: Variant = value.get(locale)
		if translated == null or (translated is String and str(translated).is_empty()):
			_error('%s : traduction "%s" manquante' % [where, locale])
			continue
		found = true
		_check_single(field, translated, "%s (%s)" % [where, locale])
	if not found:
		_fatal("%s : aucune traduction dans les langues du pack" % where)


func _check_single(field: Dictionary, value: Variant, where: String) -> void:
	match str(field.type):
		"texte":
			_check_text(field, value, where)
		"nombre":
			_check_number(field, value, where)
		"oui_non":
			if not value is bool:
				_fatal("%s : true ou false attendu" % where)
		"choix":
			var allowed: Array = field.options.map(
				func(option: Dictionary) -> Variant: return option.valeur
			)
			if value not in allowed:
				_fatal(
					'%s : "%s" n\'est pas une des options (%s)' % [where, value, ", ".join(allowed)]
				)
		"couleur":
			if not is_color(value):
				_fatal('%s : couleur attendue, "#RRGGBB" ou "#RRGGBBAA"' % where)
		"image", "son", "video", "police":
			_check_media(field, value, where)
		"groupe":
			if not value is Dictionary:
				_fatal("%s : groupe attendu (un objet)" % where)
				return
			_check_fields(field.champs, value, where)
		"liste":
			_check_list(field, value, where)


func _check_text(field: Dictionary, value: Variant, where: String) -> void:
	if not value is String:
		_fatal("%s : texte attendu" % where)
		return
	var text := str(value)
	if field.has("min") and text.length() < int(field.min):
		_error("%s : %d caractères, au moins %d" % [where, text.length(), field.min])
	if field.has("max") and text.length() > int(field.max):
		_error("%s : %d caractères, %d au plus" % [where, text.length(), field.max])
	if field.has("lignes") and text.count("\n") + 1 > int(field.lignes):
		_error("%s : %d lignes, %d au plus" % [where, text.count("\n") + 1, field.lignes])
	if field.has("reference") and text not in _reference_values(str(field.reference)):
		_error('%s : "%s" ne figure pas parmi les valeurs de %s' % [where, text, field.reference])


## Valeurs d'un champ de liste désigné par une `reference` (« liste.champ »).
func _reference_values(reference: String) -> Array:
	var parts := reference.split(".")
	var values := []
	var items: Variant = content.get(parts[0]) if parts.size() == 2 else null
	if items is Array:
		for item: Variant in items:
			if item is Dictionary and item.get(parts[1]) is String:
				values.append(item[parts[1]])
	return values


func _check_number(field: Dictionary, value: Variant, where: String) -> void:
	if not (value is float or value is int):
		_fatal("%s : nombre attendu" % where)
		return
	if field.get("entier", false) and not ContentSchema.is_int(value):
		_error("%s : nombre entier attendu" % where)
	if field.has("min") and value < field.min:
		_error("%s : %s, au moins %s" % [where, _num(value), _num(field.min)])
	if field.has("max") and value > field.max:
		_error("%s : %s, %s au plus" % [where, _num(value), _num(field.max)])


func _check_list(field: Dictionary, value: Variant, where: String) -> void:
	if not value is Array:
		_fatal("%s : liste attendue" % where)
		return
	var items: Array = value
	var fixes: Array = field.get("fixes", [])
	if not fixes.is_empty() and items.size() != fixes.size():
		_fatal("%s : %d éléments, %d attendus" % [where, items.size(), fixes.size()])
		return
	if field.has("min") and items.size() < int(field.min):
		_fatal("%s : %d éléments, au moins %d" % [where, items.size(), field.min])
	if field.has("max") and items.size() > int(field.max):
		_fatal("%s : %d éléments, %d au plus" % [where, items.size(), field.max])
	for index: int in items.size():
		var item: Variant = items[index]
		var item_where := "%s[%d]" % [where, index + 1]
		if not fixes.is_empty():
			item_where = "%s.%s" % [where, fixes[index].id]
		if not item is Dictionary:
			_fatal("%s : objet attendu" % item_where)
			continue
		if not fixes.is_empty():
			if item.get("id") != fixes[index].id:
				_fatal(
					(
						'%s : "id" attendu "%s", trouvé "%s"'
						% [item_where, fixes[index].id, item.get("id")]
					)
				)
				continue
			_check_fields(field.champs, item, item_where, ["id"])
		else:
			_check_fields(field.champs, item, item_where)


## Fichier d'un média : chemin sûr, format accepté, présent ; avec `deep`, lisible et conforme.
func _check_media(field: Dictionary, value: Variant, where: String) -> void:
	var type := str(field.type)
	var full := _check_file(value, field.get("formats", ContentSchema.FORMATS[type]), where)
	if full.is_empty() or not deep or type == "video":
		return  # Vidéo : Godot ne donne ni taille ni durée sans la lire.
	var media := load_media(full, type)
	if media == null:
		_error("%s : %s illisible" % [where, value])
		return
	if type == "image":
		_check_image_size(field, (media as Texture2D).get_size(), where)
	elif type == "son" and field.has("duree_max"):
		var length := (media as AudioStream).get_length()
		if length > float(field.duree_max) + 0.05:
			_error("%s : %.1f s, %s s au plus" % [where, length, _num(field.duree_max)])


func _check_image_size(field: Dictionary, size: Vector2, where: String) -> void:
	var text := "%d × %d" % [size.x, size.y]
	if field.has("taille") and size != Vector2(field.taille[0], field.taille[1]):
		_error("%s : %s, attendu %d × %d" % [where, text, field.taille[0], field.taille[1]])
	if field.has("taille_min") and (size.x < field.taille_min[0] or size.y < field.taille_min[1]):
		_error(
			"%s : %s, au moins %d × %d" % [where, text, field.taille_min[0], field.taille_min[1]]
		)
	if field.has("taille_max") and (size.x > field.taille_max[0] or size.y > field.taille_max[1]):
		_error("%s : %s, %d × %d au plus" % [where, text, field.taille_max[0], field.taille_max[1]])
	if field.has("ratio") and size.y > 0:
		var expected := float(field.ratio[0]) / float(field.ratio[1])
		if absf(size.x / size.y - expected) > expected * 0.01:
			_error(
				(
					"%s : %s, proportions %d:%d attendues"
					% [where, text, field.ratio[0], field.ratio[1]]
				)
			)


func _check_subtitles(subtitles: Variant, where: String) -> void:
	if not subtitles is Dictionary:
		_fatal('%s : "sous_titres" doit être { "fr": "….vtt", … }' % where)
		return
	for locale: String in locales:
		if subtitles.get(locale) == null:
			_error('%s : sous-titres "%s" manquants' % [where, locale])
			continue
		var full := _check_file(subtitles[locale], ["vtt"], "%s (sous-titres %s)" % [where, locale])
		if deep and not full.is_empty():
			for problem: String in WebVTT.load_file(full).errors:
				_error("%s : %s : %s" % [where, subtitles[locale], problem])


## Vérifie un chemin de fichier du pack. Renvoie le chemin complet, vide en cas de problème.
func _check_file(value: Variant, formats: Array, where: String) -> String:
	if not value is String or str(value).is_empty():
		_fatal("%s : chemin de fichier attendu" % where)
		return ""
	var relative := str(value)
	if relative.is_absolute_path() or ".." in relative.split("/") or "\\" in relative:
		_fatal('%s : "%s" doit être un chemin relatif au pack, avec des /' % [where, relative])
		return ""
	var extension := relative.get_extension().to_lower()
	if extension == "jpeg":
		extension = "jpg"
	if extension not in formats:
		_fatal('%s : "%s", format non accepté (%s)' % [where, relative, ", ".join(formats)])
		return ""
	var full := dir.path_join(relative)
	var exists := (
		FileAccess.file_exists(full) or (full.begins_with("res://") and ResourceLoader.exists(full))
	)
	if not exists:
		_fatal("%s : %s introuvable" % [where, relative])
		return ""
	return full


## La charte du pack : un rôle absent n'est jamais une erreur, le jeu garde sa valeur.
func _check_charte(charte: Variant) -> void:
	if not charte is Dictionary:
		_error("charte : objet attendu (ignorée)")
		return
	for kind: Variant in charte:
		if kind not in ContentSchema.CHARTE_ROLES:
			_error('charte : "%s" inconnu (ignoré)' % kind)
			continue
		if not charte[kind] is Dictionary:
			_error("charte.%s : objet { rôle: valeur } attendu (ignoré)" % kind)
			continue
		for role: Variant in charte[kind]:
			var where := "charte.%s.%s" % [kind, role]
			if role not in ContentSchema.CHARTE_ROLES[kind]:
				_error("%s : rôle inconnu (ignoré)" % where)
			elif kind == "couleurs" and not is_color(charte[kind][role]):
				_error('%s : couleur attendue, "#RRGGBB" ou "#RRGGBBAA" (ignorée)' % where)
			elif kind == "polices":
				_check_charte_font(charte[kind][role], where)


## Une police de charte défectueuse est signalée, jamais bloquante.
func _check_charte_font(value: Variant, where: String) -> void:
	var before := fatal.size()
	var full := _check_file(value, ContentSchema.FORMATS.police, where)
	for message: String in fatal.slice(before):
		_error(message + " (ignorée)")
	fatal.resize(before)
	if deep and not full.is_empty() and load_media(full, "police") == null:
		_error("%s : %s illisible (ignorée)" % [where, value])


static func is_color(value: Variant) -> bool:
	if not value is String:
		return false
	var text := str(value)
	if not text.begins_with("#") or text.length() not in [7, 9]:
		return false
	for character: String in text.substr(1).to_lower():
		if not character in "0123456789abcdef":
			return false
	return true


## Un nombre lisible : 90 plutôt que 90.0.
static func _num(value: Variant) -> String:
	return str(int(value)) if ContentSchema.is_int(value) else str(value)


static func _where(where: String) -> String:
	return where if not where.is_empty() else CONTENT_FILE
