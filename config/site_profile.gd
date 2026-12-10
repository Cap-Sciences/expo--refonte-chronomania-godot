class_name SiteProfile
extends RefCounted
## Profil de site : les réglages propres au lieu d'accueil, lus dans un fichier site.json.
## Facultatif : sans profil, la config Godot (AppConfig) s'applique telle quelle.
##
## Exemple de site.json (toutes les clés sont facultatives) :
##   {
##     "name": "Bruxelles",
##     "locales": ["nl_BE", "fr_BE", "de"],
##     "default_locale": "nl_BE",
##     "idle_timeout": 120
##   }

const FILE_NAME := "site.json"

## Chemin du fichier lu, vide si aucun profil n'a été trouvé.
var path := ""
## Nom lisible du lieu, affiché dans l'overlay.
var name := ""
var locales := PackedStringArray()
var default_locale := ""
## Délai de veille en secondes, négatif si le profil ne le précise pas.
var idle_timeout := -1.0
var errors := PackedStringArray()


## Lit un profil de site. Renvoie un profil vide (path = "") si le fichier n'existe pas.
static func load_from(file_path: String) -> SiteProfile:
	var profile := SiteProfile.new()
	if file_path.is_empty() or not FileAccess.file_exists(file_path):
		return profile
	profile.path = file_path
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(file_path))
	if not data is Dictionary:
		profile.errors.append("%s : JSON invalide" % file_path)
		return profile
	profile._read(data as Dictionary)
	return profile


func is_loaded() -> bool:
	return not path.is_empty() and errors.is_empty()


## Écrit les réglages du profil par-dessus la config (une copie, jamais la ressource .tres).
func apply_to(config: AppConfig) -> void:
	if not is_loaded():
		return
	if not locales.is_empty():
		config.locales = locales
	if not default_locale.is_empty():
		config.default_locale = default_locale
	if idle_timeout >= 0.0:
		config.idle_timeout = idle_timeout


func _read(data: Dictionary) -> void:
	name = str(data.get("name", ""))
	var raw_locales: Variant = data.get("locales", [])
	if not raw_locales is Array:
		errors.append('%s : "locales" doit être une liste' % path)
	else:
		for locale: Variant in raw_locales:
			locales.append(str(locale))
	default_locale = str(data.get("default_locale", ""))
	if not default_locale.is_empty() and not locales.is_empty() and default_locale not in locales:
		errors.append('%s : default_locale "%s" absente de locales' % [path, default_locale])
	var raw_idle: Variant = data.get("idle_timeout", -1.0)
	if raw_idle is float or raw_idle is int:
		idle_timeout = float(raw_idle)
	else:
		errors.append('%s : "idle_timeout" doit être un nombre' % path)
