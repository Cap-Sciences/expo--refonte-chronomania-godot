class_name ContentSchema
extends RefCounted
## Schéma de contenu du programme : la liste de ce qui est modifiable sans toucher au programme
## (les « emplacements »), écrite à la main dans res://content.schema.json.
## Le format est décrit dans docs/schema.md.
##
## Ce fichier lit le schéma et vérifie qu'il est bien formé : types connus, identifiants
## uniques, contraintes cohérentes, aucune clé inconnue (une faute de frappe dans une clé est
## signalée au lieu d'être ignorée). Un projet sans schéma reste valide : `exists` est faux.

const PATH := "res://content.schema.json"
## Version du format de schéma comprise par ce template.
const FORMAT := 1

## Rôles de la charte graphique fournis par le template.
const CHARTE_ROLES := {
	"couleurs": ["fond", "texte", "principale", "secondaire", "accent", "succes", "erreur"],
	"polices": ["titres", "texte"],
}

## Formats de fichier acceptés par type de média (valeur de `formats` par défaut).
const FORMATS := {
	"image": ["png", "jpg", "webp"],
	"son": ["ogg", "mp3", "wav"],
	"video": ["ogv"],
	"police": ["ttf", "otf", "woff", "woff2"],
}

## Clés du bloc `jeu` : le jeu décrit, en lecture seule, à qui rédige ou génère un contenu.
const JEU_KEYS := ["principe", "public", "ton", "regles", "contenu"]
## Clés communes à tous les emplacements. `consignes` et `exemple` guident celui qui remplit
## l'emplacement (la médiation ou un générateur) : le jeu ne les lit pas.
const COMMON_KEYS := [
	"id", "type", "libelle", "aide", "consignes", "exemple", "traduit", "optionnel"
]
## Types dont `exemple` est une valeur simple, vérifiée comme une valeur du pack.
const EXAMPLE_TYPES := ["texte", "nombre", "oui_non", "choix", "couleur"]
## Clés propres à chaque type.
const TYPE_KEYS := {
	"texte": ["min", "max", "lignes", "reference"],
	"nombre": ["min", "max", "entier", "unite"],
	"oui_non": [],
	"choix": ["options"],
	"couleur": [],
	"image": ["formats", "taille", "taille_min", "taille_max", "ratio"],
	"son": ["formats", "duree_max", "sous_titres"],
	"video": ["formats", "taille_max", "duree_max", "sous_titres"],
	"police": ["formats"],
	"groupe": ["champs"],
	"liste": ["champs", "min", "max", "fixes", "cible"],
}
## Types qui acceptent `traduit` : un texte, une voix off, une image dont le texte est dessiné
## (une image par langue, voir docs/schema.md « Le texte dessiné dans une image »).
const TRANSLATABLE := ["texte", "image", "son", "video"]
## Groupe réservé des textes de l'interface, versés dans la traduction de Godot (Localization).
const INTERFACE := "interface"

var path := PATH
## Vrai si le fichier existe.
var exists := false
## Contenu du fichier, tel que lu.
var data: Dictionary = {}
## Problèmes trouvés dans le schéma (vide si le schéma est bien formé).
var errors := PackedStringArray()


## Lit et vérifie un schéma. Sans fichier, renvoie un schéma vide, sans erreur.
static func load_from(schema_path := PATH) -> ContentSchema:
	var schema := ContentSchema.new()
	schema.path = schema_path
	if not FileAccess.file_exists(schema_path):
		return schema
	schema.exists = true
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(schema_path)) != OK:
		schema._error("ligne %d : %s" % [json.get_error_line(), json.get_error_message()])
		return schema
	if not json.data is Dictionary:
		schema._error("doit être un objet JSON")
		return schema
	schema.data = json.data
	schema._check()
	return schema


func get_programme() -> String:
	return str(data.get("programme", ""))


func get_version_contenu() -> int:
	return int(data.get("version_contenu", 0))


## Emplacements de premier niveau.
func get_emplacements() -> Array:
	var fields: Variant = data.get("emplacements", [])
	return fields if fields is Array else []


func _error(message: String) -> void:
	errors.append("%s : %s" % [path.get_file(), message])


func _check() -> void:
	_check_keys(
		data, ["schema", "programme", "version_contenu", "jeu", "charte", "emplacements"], ""
	)
	if not is_int(data.get("schema")) or int(data.get("schema")) != FORMAT:
		_error('"schema" doit valoir %d (format compris par ce template)' % FORMAT)
	if not data.get("programme") is String or str(data.get("programme")).is_empty():
		_error('"programme" manquant')
	if not is_int(data.get("version_contenu")) or int(data.get("version_contenu")) < 1:
		_error('"version_contenu" doit être un entier positif')
	if data.has("jeu"):
		_check_jeu(data.jeu)
	if data.has("charte"):
		_check_charte(data.charte)
	if not data.get("emplacements") is Array:
		_error('"emplacements" doit être une liste')
		return
	_check_fields(data.emplacements, "")
	_check_interface(data.emplacements)
	_check_references(data.emplacements, "")


## Le groupe réservé `interface` : seulement des textes traduits, dont l'identifiant sert de clé
## de traduction.
func _check_interface(fields: Array) -> void:
	for field: Variant in fields:
		if not field is Dictionary or field.get("id") != INTERFACE:
			continue
		if field.get("type") != "groupe":
			_error('%s : réservé aux textes de l\'interface, doit être un "groupe"' % INTERFACE)
			return
		for child: Variant in field.get("champs", []):
			if not child is Dictionary:
				continue
			if child.get("type") != "texte" or child.get("traduit") != true:
				_error(
					(
						"%s.%s : le groupe interface ne contient que des textes traduits"
						% [INTERFACE, child.get("id")]
					)
				)


## Le bloc `jeu` : un objet de textes (et une liste de règles), dont `principe` est obligatoire.
func _check_jeu(jeu: Variant) -> void:
	if not jeu is Dictionary:
		_error('"jeu" doit être un objet')
		return
	_check_keys(jeu, JEU_KEYS, "jeu")
	if not jeu.get("principe") is String or str(jeu.get("principe")).strip_edges().is_empty():
		_error('jeu : "principe" manquant')
	for key: String in ["public", "ton", "contenu"]:
		if jeu.has(key) and (not jeu[key] is String or str(jeu[key]).strip_edges().is_empty()):
			_error('jeu : "%s" doit être un texte non vide' % key)
	if jeu.has("regles"):
		var rules: Variant = jeu.regles
		if not rules is Array or (rules as Array).is_empty():
			_error('jeu : "regles" doit être une liste non vide de textes')
		else:
			for rule: Variant in rules:
				if not rule is String or str(rule).strip_edges().is_empty():
					_error('jeu : chaque règle de "regles" doit être un texte non vide')


func _check_charte(charte: Variant) -> void:
	if not charte is Dictionary:
		_error('"charte" doit être un objet')
		return
	_check_keys(charte, CHARTE_ROLES.keys(), "charte")
	for kind: String in CHARTE_ROLES:
		if not charte.has(kind):
			continue
		if not charte[kind] is Array:
			_error("charte.%s doit être une liste de rôles" % kind)
			continue
		for role: Variant in charte[kind]:
			if role not in CHARTE_ROLES[kind]:
				_error(
					(
						'charte.%s : rôle "%s" inconnu (rôles : %s)'
						% [kind, role, ", ".join(CHARTE_ROLES[kind])]
					)
				)


func _check_fields(fields: Array, parent: String) -> void:
	var seen: Dictionary[String, bool] = {}
	for index: int in fields.size():
		var field: Variant = fields[index]
		if not field is Dictionary:
			_error("%s : l'élément %d doit être un objet" % [_where(parent), index + 1])
			continue
		var id := str(field.get("id", ""))
		var where := _join(parent, id if not id.is_empty() else "#%d" % (index + 1))
		if not _is_id(field.get("id")):
			_error('%s : "id" doit être fait de minuscules, chiffres et _' % where)
		elif seen.has(id):
			_error("%s : identifiant en double" % where)
		seen[id] = true
		_check_field(field, where)


func _check_field(field: Dictionary, where: String) -> void:
	var type := str(field.get("type", ""))
	if not TYPE_KEYS.has(type):
		_error('%s : type "%s" inconnu (types : %s)' % [where, type, ", ".join(TYPE_KEYS.keys())])
		return
	_check_keys(field, COMMON_KEYS + TYPE_KEYS[type], where)
	if not field.get("libelle") is String or str(field.get("libelle")).strip_edges().is_empty():
		_error('%s : "libelle" manquant' % where)
	_check_type(field, "aide", TYPE_STRING, where)
	if (
		field.has("consignes")
		and (not field.consignes is String or str(field.consignes).strip_edges().is_empty())
	):
		_error('%s : "consignes" doit être un texte non vide' % where)
	_check_type(field, "traduit", TYPE_BOOL, where)
	_check_type(field, "optionnel", TYPE_BOOL, where)
	if field.get("traduit") == true and type not in TRANSLATABLE:
		_error(
			(
				"%s : un emplacement %s ne peut pas être traduit (texte, image, son ou vidéo)"
				% [where, type]
			)
		)
	if field.has("exemple"):
		_check_example(field, type, where)
	match type:
		"texte":
			_check_range(field, where, true)
			_check_count(field, "lignes", where)
			if field.has("reference") and not field.reference is String:
				_error('%s : "reference" doit valoir "liste.champ"' % where)
		"nombre":
			_check_type(field, "min", TYPE_FLOAT, where)
			_check_type(field, "max", TYPE_FLOAT, where)
			_check_type(field, "entier", TYPE_BOOL, where)
			_check_type(field, "unite", TYPE_STRING, where)
			if field.get("min") is float and field.get("max") is float and field.min > field.max:
				_error('%s : "min" plus grand que "max"' % where)
		"choix":
			_check_options(field.get("options"), where)
		"image":
			_check_formats(field, type, where)
			for key: String in ["taille", "taille_min", "taille_max", "ratio"]:
				_check_size(field, key, where)
		"son", "video":
			_check_formats(field, type, where)
			_check_type(field, "sous_titres", TYPE_BOOL, where)
			if field.has("duree_max") and not (_is_number(field.duree_max) and field.duree_max > 0):
				_error('%s : "duree_max" doit être un nombre de secondes positif' % where)
			_check_size(field, "taille_max", where)
		"police":
			_check_formats(field, type, where)
		"groupe":
			_check_children(field, where)
		"liste":
			_check_children(field, where)
			_check_range(field, where, false)
			if field.has("fixes"):
				_check_fixes(field, where)
			if field.has("cible"):
				_check_target(field, where)


## `exemple` : une valeur du pack, d'un seul exemplaire (pas par langue), du type de l'emplacement.
func _check_example(field: Dictionary, type: String, where: String) -> void:
	if type not in EXAMPLE_TYPES:
		_error('%s : pas d\'"exemple" pour un emplacement %s' % [where, type])
		return
	var example: Variant = field.exemple
	var valid := false
	match type:
		"texte":
			valid = example is String
		"nombre":
			valid = _is_number(example)
		"oui_non":
			valid = example is bool
		"couleur":
			valid = PackChecker.is_color(example)
		"choix":
			var options: Variant = field.get("options")
			if options is Array:
				for option: Variant in options:
					if option is Dictionary and option.get("valeur") == example:
						valid = true
			else:
				valid = true  # Les options mal formées sont déjà signalées.
	if not valid:
		_error('%s : "exemple" n\'est pas une valeur valide pour ce type' % where)


## `cible` : le nombre d'éléments visé pour une liste, dans ses bornes.
func _check_target(field: Dictionary, where: String) -> void:
	if field.has("fixes"):
		_error('%s : "fixes" impose déjà le nombre d\'éléments (retirer "cible")' % where)
		return
	_check_count(field, "cible", where)
	if not is_int(field.cible):
		return
	if is_int(field.get("min")) and field.cible < field.min:
		_error('%s : "cible" plus petite que "min"' % where)
	if is_int(field.get("max")) and field.cible > field.max:
		_error('%s : "cible" plus grande que "max"' % where)


## `reference` : « liste.champ », un champ texte d'une liste de premier niveau, dont les valeurs
## sont les seules permises ici.
func _check_references(fields: Array, parent: String) -> void:
	for field: Variant in fields:
		if not field is Dictionary:
			continue
		var where := _join(parent, str(field.get("id", "")))
		if field.get("type") == "texte" and field.get("reference") is String:
			_check_reference(field, where)
		if field.get("type") in ["groupe", "liste"] and field.get("champs") is Array:
			_check_references(field.champs, where)


func _check_reference(field: Dictionary, where: String) -> void:
	var parts := str(field.reference).split(".")
	if parts.size() != 2:
		_error('%s : "reference" doit valoir "liste.champ"' % where)
		return
	var target: Variant = null
	for top: Variant in get_emplacements():
		if top is Dictionary and top.get("id") == parts[0] and top.get("type") == "liste":
			for child: Variant in top.get("champs", []):
				if child is Dictionary and child.get("id") == parts[1]:
					target = child
	if target == null:
		_error('%s : "reference" %s ne désigne aucun champ d\'une liste' % [where, field.reference])
	elif target.get("type") != "texte" or target.get("traduit", false):
		_error('%s : "reference" %s doit désigner un texte non traduit' % [where, field.reference])


func _check_children(field: Dictionary, where: String) -> void:
	var children: Variant = field.get("champs")
	if not children is Array or (children as Array).is_empty():
		_error('%s : "champs" doit être une liste non vide' % where)
		return
	_check_fields(children, where)


func _check_options(options: Variant, where: String) -> void:
	if not options is Array or (options as Array).is_empty():
		_error('%s : "options" doit être une liste non vide' % where)
		return
	var seen: Dictionary[String, bool] = {}
	for option: Variant in options:
		if not option is Dictionary:
			_error("%s : chaque option doit être un objet { valeur, libelle }" % where)
			continue
		_check_keys(option, ["valeur", "libelle"], where + " (option)")
		var value: Variant = option.get("valeur")
		if not value is String or str(value).is_empty():
			_error('%s : option sans "valeur"' % where)
		elif seen.has(value):
			_error('%s : option "%s" en double' % [where, value])
		else:
			seen[value] = true
		if not option.get("libelle") is String or str(option.get("libelle")).is_empty():
			_error('%s : option "%s" sans "libelle"' % [where, value])


func _check_fixes(field: Dictionary, where: String) -> void:
	if field.has("min") or field.has("max"):
		_error('%s : "fixes" impose déjà le nombre d\'éléments (retirer "min" et "max")' % where)
	var fixes: Variant = field.fixes
	if not fixes is Array or (fixes as Array).is_empty():
		_error('%s : "fixes" doit être une liste non vide' % where)
		return
	var seen: Dictionary[String, bool] = {}
	for fixed: Variant in fixes:
		if not fixed is Dictionary:
			_error('%s : chaque élément de "fixes" doit être un objet { id, libelle }' % where)
			continue
		_check_keys(fixed, ["id", "libelle"], where + " (fixes)")
		var id: Variant = fixed.get("id")
		if not _is_id(id):
			_error('%s : "fixes" : "id" doit être fait de minuscules, chiffres et _' % where)
		elif seen.has(id):
			_error('%s : "fixes" : "%s" en double' % [where, id])
		else:
			seen[id] = true
		if not fixed.get("libelle") is String or str(fixed.get("libelle")).is_empty():
			_error('%s : "fixes" : "%s" sans "libelle"' % [where, id])


func _check_formats(field: Dictionary, type: String, where: String) -> void:
	if not field.has("formats"):
		return
	var formats: Variant = field.formats
	if not formats is Array or (formats as Array).is_empty():
		_error('%s : "formats" doit être une liste non vide' % where)
		return
	for format: Variant in formats:
		if format not in FORMATS[type]:
			_error(
				(
					'%s : format "%s" non accepté pour %s (formats : %s)'
					% [where, format, type, ", ".join(FORMATS[type])]
				)
			)


## min et max : des entiers positifs, min <= max.
func _check_range(field: Dictionary, where: String, allow_zero: bool) -> void:
	for key: String in ["min", "max"]:
		_check_count(field, key, where, allow_zero)
	if is_int(field.get("min")) and is_int(field.get("max")) and field.min > field.max:
		_error('%s : "min" plus grand que "max"' % where)


func _check_count(field: Dictionary, key: String, where: String, allow_zero := false) -> void:
	if not field.has(key):
		return
	var value: Variant = field[key]
	if not is_int(value) or int(value) < (0 if allow_zero else 1):
		_error('%s : "%s" doit être un entier positif' % [where, key])


## Une taille : [largeur, hauteur], deux entiers positifs.
func _check_size(field: Dictionary, key: String, where: String) -> void:
	if not field.has(key):
		return
	var size: Variant = field[key]
	if (
		not size is Array
		or (size as Array).size() != 2
		or not is_int(size[0])
		or not is_int(size[1])
		or int(size[0]) < 1
		or int(size[1]) < 1
	):
		_error('%s : "%s" doit valoir [largeur, hauteur]' % [where, key])


func _check_type(field: Dictionary, key: String, type: Variant.Type, where: String) -> void:
	if not field.has(key):
		return
	var names := {TYPE_STRING: "un texte", TYPE_BOOL: "true ou false", TYPE_FLOAT: "un nombre"}
	var ok := typeof(field[key]) == type or (type == TYPE_FLOAT and _is_number(field[key]))
	if not ok:
		_error('%s : "%s" doit être %s' % [where, key, names[type]])


func _check_keys(object: Dictionary, allowed: Array, where: String) -> void:
	for key: Variant in object:
		if key not in allowed:
			_error('%s : clé "%s" inconnue' % [_where(where), key])


static func _is_id(value: Variant) -> bool:
	if not value is String or str(value).is_empty():
		return false
	for character: String in str(value):
		if not (character in "abcdefghijklmnopqrstuvwxyz0123456789_"):
			return false
	return true


static func _is_number(value: Variant) -> bool:
	return value is float or value is int


static func is_int(value: Variant) -> bool:
	return _is_number(value) and float(value) == floorf(float(value))


static func _join(parent: String, id: String) -> String:
	return id if parent.is_empty() else "%s.%s" % [parent, id]


static func _where(where: String) -> String:
	return where if not where.is_empty() else "racine"
