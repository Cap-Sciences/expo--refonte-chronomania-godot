extends Node
## Contenu de l'interactif : un dossier externe, le « pack », chargé à l'exécution.
##
## Le template ne sait pas ce que contient un pack. Il impose seulement :
##   - un fichier manifest.json : {"id", "version", "locales", "default_locale"} ;
##   - la forme des valeurs traduites : {"fr": …, "en": …} (voir localize()).
## Le reste du dossier (fichiers JSON, images, sons, sous-dossiers) appartient au projet.
##
## Si le programme déclare son contenu (content.schema.json, voir docs/schema.md), chaque pack
## est vérifié contre ce schéma (PackChecker) : une erreur bloquante le rend invalide.
##
## Le pack est cherché dans cet ordre, le premier valide l'emporte :
##   1. --content <dossier> en ligne de commande (aperçu sur un poste de bureau) ;
##   2. le dossier de la variable d'environnement CONTENT_PACK_DIR (borne : donné par la
##      commande du kiosque, hors du dossier du programme ; absent = pas encore de pack, sans
##      erreur) ;
##   3. content/current/ à côté de l'exécutable (lien vers le pack en service) ;
##   4. content/ à côté de l'exécutable ;
##   5. res://content/, intégré au programme (repli).
## Les dossiers 3 et 4 ne sont cherchés que dans un export, pas depuis l'éditeur.
##
## Usage dans un projet qui déclare son contenu (recommandé, voir docs/schema.md) :
##   %Titre.text = Content.text("titre")
##   %Fond.texture = Content.image("ecrans.accueil")
##   for question: ContentItem in Content.list("questions"):
##       print(question.text("question"), question.choice("reponse"))
##
## Accès libre au pack (projets sans schéma, à abandonner une fois les jeux migrés) :
##   var data: Dictionary = Content.load_json("content.json")
##   %Title.text = Content.localize(data.title, "title")
##   Content.report_error("questions[3] : aucune réponse correcte")

## Le pack a été (re)chargé. Le socle recharge ensuite la scène d'accueil.
signal content_changed

const MANIFEST_FILE := "manifest.json"
const EMBEDDED_PATH := "res://content"
## Variable d'environnement qui donne le dossier du pack en service sur une borne.
const ENV_PACK_DIR := "CONTENT_PACK_DIR"

## Dossier du pack chargé, vide si aucun pack valide n'a été trouvé.
var path := ""
## Contenu de manifest.json.
var manifest: Dictionary = {}
## Vrai si un pack prioritaire existait mais était invalide.
var is_fallback := false
## Problèmes de contenu : ceux du socle et ceux signalés par le projet (report_error).
var errors := PackedStringArray()
## Schéma du programme (res://content.schema.json, voir docs/schema.md). Ses erreurs sont
## ajoutées à `errors` à chaque chargement de pack.
var schema := ContentSchema.load_from()

var _cache: Dictionary[String, Resource] = {}
## Valeurs de content.json, lues à travers le schéma.
var _root := ContentItem.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_apply(_find_pack())


func _unhandled_input(event: InputEvent) -> void:
	# Aperçu : recharger le pack après une modification. Désactivé en mode borne pour
	# ne jamais changer le contenu devant un visiteur.
	if event.is_action_pressed("content_reload") and not App.is_kiosk():
		get_viewport().set_input_as_handled()
		reload(true)
		App.go_home()


func get_id() -> String:
	return str(manifest.get("id", ""))


func get_version() -> String:
	return str(manifest.get("version", ""))


## Langues dans lesquelles le pack est traduit.
func get_locales() -> PackedStringArray:
	return PackedStringArray(manifest.get("locales", []))


func get_default_locale() -> String:
	return str(manifest.get("default_locale", ""))


## Chemin complet d'un fichier du pack.
func file_path(relative: String) -> String:
	return path.path_join(relative)


func has_file(relative: String) -> bool:
	var full := file_path(relative)
	return (
		FileAccess.file_exists(full) or (full.begins_with("res://") and ResourceLoader.exists(full))
	)


## Lit un fichier JSON du pack. Renvoie null (et signale l'erreur) s'il manque ou est invalide.
func load_json(relative: String) -> Variant:
	var full := file_path(relative)
	if not FileAccess.file_exists(full):
		report_error("%s : fichier introuvable" % relative)
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(full)) != OK:
		report_error(
			"%s ligne %d : %s" % [relative, json.get_error_line(), json.get_error_message()]
		)
		return null
	return json.data


## Image du pack (png, jpg, webp…). Renvoie null et signale l'erreur si elle est illisible.
func load_texture(relative: String) -> Texture2D:
	return _load_cached(relative, "image") as Texture2D


## Son du pack (ogg, mp3, wav).
func load_audio(relative: String) -> AudioStream:
	return _load_cached(relative, "son") as AudioStream


## Police du pack (ttf, otf, woff, woff2).
func load_font(relative: String) -> FontFile:
	return _load_cached(relative, "police") as FontFile


## Vidéo du pack (ogv : Ogg Theora, seul format lu par Godot).
func load_video(relative: String) -> VideoStream:
	return _load_cached(relative, "video") as VideoStream


# Contenu déclaré par le schéma : voir ContentItem (core/content_item.gd).


func has(slot: String) -> bool:
	return _root.has(slot)


func text(slot: String) -> String:
	return _root.text(slot)


func number(slot: String) -> float:
	return _root.number(slot)


func flag(slot: String) -> bool:
	return _root.flag(slot)


func choice(slot: String) -> String:
	return _root.choice(slot)


func color(slot: String, fallback := Color.WHITE) -> Color:
	return _root.color(slot, fallback)


func image(slot: String) -> Texture2D:
	return _root.image(slot)


func sound(slot: String) -> AudioStream:
	return _root.sound(slot)


func video(slot: String) -> VideoStream:
	return _root.video(slot)


func font(slot: String) -> FontFile:
	return _root.font(slot)


func subtitles(slot: String) -> String:
	return _root.subtitles(slot)


func list(slot: String) -> Array[ContentItem]:
	return _root.list(slot)


## Charte graphique du pack (clé "charte" de content.json), lue par l'autoload Charte.
func get_charte() -> Dictionary:
	var charte: Variant = _root.get_values().get("charte", {})
	return charte if charte is Dictionary else {}


## Vrai si le schéma déclare les textes de l'interface (groupe réservé « interface »).
func has_interface() -> bool:
	for field: Variant in schema.get_emplacements():
		if field is Dictionary and field.get("id") == ContentSchema.INTERFACE:
			return schema.errors.is_empty()
	return false


## Textes de l'interface du pack : { identifiant: { "fr": …, "en": … } }, lus par Localization.
func get_interface() -> Dictionary:
	var texts: Variant = _root.get_values().get(ContentSchema.INTERFACE, {})
	return texts if texts is Dictionary else {}


## Choisit la valeur correspondant à la langue active dans une valeur traduite
## {"fr": …, "en": …}. Une valeur qui n'est pas un dictionnaire est renvoyée telle quelle.
## Ordre de recherche : langue active (fr_BE), langue de base (fr), puis, signalées comme
## erreurs, la langue par défaut du site et celle du pack.
## `context` identifie la valeur dans les messages d'erreur (« questions[2].text »).
func localize(value: Variant, context := "valeur") -> Variant:
	if not value is Dictionary:
		return value
	var translations := value as Dictionary
	var locale := TranslationServer.get_locale()
	for candidate: String in [locale, locale.get_slice("_", 0)]:
		if translations.has(candidate):
			return translations[candidate]
	var defaults: Array[String] = [App.config.default_locale, get_default_locale()]
	for candidate: String in defaults:
		for key: String in [candidate, candidate.get_slice("_", 0)]:
			if translations.has(key):
				report_error('%s : traduction "%s" manquante' % [context, locale])
				return translations[key]
	report_error("%s : aucune traduction utilisable" % context)
	return null


## Signale un problème de contenu : overlay F12, journal et rapport --validate.
## Les doublons sont ignorés.
func report_error(message: String) -> void:
	if message in errors:
		return
	errors.append(message)
	push_warning("Content: %s" % message)


## Recharge le pack. Sans `force`, ne fait rien si le pack trouvé est le même (id, version,
## dossier). Un nouveau pack invalide ne remplace jamais un pack externe valide.
## Renvoie vrai si le contenu a changé.
func reload(force := false) -> bool:
	var pack := _find_pack()
	var same: bool = (
		pack.path == path
		and pack.manifest.get("id") == manifest.get("id")
		and pack.manifest.get("version") == manifest.get("version")
	)
	if same and not force:
		return false
	if pack.is_fallback and not is_fallback and not path.begins_with("res://"):
		for message: String in pack.errors:
			report_error("nouveau pack ignoré, %s" % message)
		return false
	_apply(pack)
	content_changed.emit()
	return true


func _apply(pack: PackInfo) -> void:
	path = pack.path
	manifest = pack.manifest
	is_fallback = pack.is_fallback
	errors = schema.errors + pack.errors
	_cache.clear()
	_root = ContentItem.new(schema.get_emplacements(), pack.values)
	for message: String in errors:
		push_warning("Content: %s" % message)
	print('Content: pack "%s" v%s (%s)' % [get_id(), get_version(), path])


func _find_pack() -> PackInfo:
	var problems := PackedStringArray()
	var cli_path := App.get_cmdline_option("content")
	for dir: String in _candidate_dirs(cli_path):
		var pack := PackInfo.inspect(dir, schema)
		# Le pack intégré est le dernier recours : utilisé même si le schéma y trouve des
		# erreurs bloquantes, qui restent signalées.
		var usable := pack.fatal.is_empty() or dir == EMBEDDED_PATH
		if pack.exists and pack.errors.is_empty() and usable:
			pack.is_fallback = not problems.is_empty()
			pack.errors = problems + pack.fatal + pack.warnings
			return pack
		if pack.exists:
			problems.append_array(pack.errors + pack.fatal)
		elif dir == cli_path:
			problems.append("--content %s : %s introuvable" % [dir, MANIFEST_FILE])
	var none := PackInfo.new()
	none.is_fallback = true
	none.errors = problems
	none.errors.append("aucun pack valide trouvé")
	return none


func _candidate_dirs(cli_path: String) -> PackedStringArray:
	var dirs := PackedStringArray()
	if not cli_path.is_empty():
		dirs.append(cli_path)
	var env_path := OS.get_environment(ENV_PACK_DIR)
	if not env_path.is_empty():
		dirs.append(env_path)
	if not OS.has_feature("editor"):
		var base := OS.get_executable_path().get_base_dir().path_join("content")
		dirs.append(base.path_join("current"))
		dirs.append(base)
	dirs.append(EMBEDDED_PATH)
	return dirs


func _load_cached(relative: String, kind: String) -> Resource:
	if _cache.has(relative):
		return _cache[relative]
	if not has_file(relative):
		report_error("%s : fichier introuvable" % relative)
		return null
	var resource := PackChecker.load_media(file_path(relative), kind)
	if resource == null:
		report_error("%s : format illisible" % relative)
		return null
	_cache[relative] = resource
	return resource


## Un pack candidat : son dossier, son manifest et les problèmes trouvés en le lisant.
class PackInfo:
	var path := ""
	var exists := false
	var manifest: Dictionary = {}
	var errors := PackedStringArray()
	## Erreurs du contenu qui empêchent de l'utiliser (voir PackChecker).
	var fatal := PackedStringArray()
	## Erreurs du contenu signalées, le pack restant utilisable.
	var warnings := PackedStringArray()
	## Contenu de content.json (vide sans schéma).
	var values: Dictionary = {}
	var is_fallback := false

	## Lit le manifeste puis, si le programme a un schéma bien formé, vérifie le contenu
	## (médias compris en mode --validate).
	static func inspect(dir: String, schema: ContentSchema) -> PackInfo:
		var pack := PackInfo.new()
		pack.path = dir
		var manifest_path := dir.path_join(MANIFEST_FILE)
		if not FileAccess.file_exists(manifest_path):
			return pack
		pack.exists = true
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(manifest_path))
		if not data is Dictionary:
			pack.errors.append("%s : JSON invalide" % manifest_path)
			return pack
		pack.manifest = data
		pack._check_manifest(manifest_path)
		if pack.errors.is_empty() and schema.exists and schema.errors.is_empty():
			var checker := PackChecker.check(
				schema, dir, pack.manifest, App.has_cmdline_flag("validate")
			)
			pack.fatal = _prefixed(dir, checker.fatal)
			pack.warnings = _prefixed(dir, checker.errors)
			pack.values = checker.content
		return pack

	static func _prefixed(dir: String, messages: PackedStringArray) -> PackedStringArray:
		var result := PackedStringArray()
		for message: String in messages:
			result.append("%s : %s" % [dir, message])
		return result

	func _check_manifest(manifest_path: String) -> void:
		for key: String in ["id", "version", "default_locale"]:
			if not manifest.get(key) is String or str(manifest[key]).is_empty():
				errors.append('%s : "%s" manquant' % [manifest_path, key])
		var locales: Variant = manifest.get("locales")
		if not locales is Array or (locales as Array).is_empty():
			errors.append('%s : "locales" doit être une liste non vide' % manifest_path)
		elif manifest.get("default_locale") not in locales:
			errors.append("%s : default_locale absente de locales" % manifest_path)
