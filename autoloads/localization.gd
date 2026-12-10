extends Node
## Langue active de l'interactif.
##
## Langues proposées : celles de la config (ou du profil de site) qui existent aussi dans
## le pack de contenu. Une langue demandée mais absente du pack est retirée et signalée.
##
## Textes de l'interface : déclarés dans le groupe réservé « interface » du schéma et donnés
## par le pack (docs/schema.md). Ils sont versés dans la traduction de Godot, l'identifiant
## servant de clé : un Control dont le texte est « rejouer » se traduit tout seul ; dans le
## code, utiliser tr("rejouer") et rafraîchir sur NOTIFICATION_TRANSLATION_CHANGED.
## localization/translations.csv ne garde que le nom des langues (LANGUAGE_NAME).
## Programme sans schéma (en attendant sa migration) : un ui.csv dans le pack, au format de
## translations.csv, ajoute ou remplace des textes.
## Textes de contenu : Content.text().

signal locale_changed(locale: String)

## Clé du CSV contenant le nom de chaque langue dans sa propre langue.
const LANGUAGE_NAME_KEY := &"LANGUAGE_NAME"
## Textes d'interface fournis par le pack d'un programme sans schéma.
const UI_TEXTS_FILE := "ui.csv"
## Nom de langues courantes dans leur propre langue, quand translations.csv ne le donne pas :
## une thématique peut ajouter une langue sans nouvelle version du programme.
const NATIVE_NAMES := {
	"fr": "Français",
	"en": "English",
	"nl": "Nederlands",
	"de": "Deutsch",
	"es": "Español",
	"it": "Italiano",
	"pt": "Português",
	"ca": "Català",
	"eu": "Euskara",
	"oc": "Occitan",
	"br": "Brezhoneg",
	"pl": "Polski",
	"uk": "Українська",
	"ar": "العربية",
	"zh": "中文",
	"ja": "日本語",
}

var _locales := PackedStringArray()
## Traductions ajoutées depuis le pack, et traductions du projet qu'elles remplacent.
var _pack_translations: Array[Translation] = []
var _replaced_translations: Array[Translation] = []


func _ready() -> void:
	Content.content_changed.connect(_on_content_changed)
	_on_content_changed()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("language_next"):
		get_viewport().set_input_as_handled()
		next_locale()


func get_locale() -> String:
	return TranslationServer.get_locale()


## Langues proposées au visiteur, dans l'ordre.
func get_locales() -> PackedStringArray:
	return _locales


## Langue de démarrage et de retour après mise en veille.
func get_default_locale() -> String:
	if App.config.default_locale in _locales or _locales.is_empty():
		return App.config.default_locale
	return _locales[0]


func set_locale(locale: String) -> void:
	if locale not in _locales:
		push_warning("Localization: langue non proposée : %s" % locale)
		return
	if locale == get_locale():
		return
	TranslationServer.set_locale(locale)
	locale_changed.emit(locale)


## Passe à la langue suivante (bouton de cycle).
func next_locale() -> void:
	if _locales.is_empty():
		return
	var index := _locales.find(get_locale())
	set_locale(_locales[(index + 1) % _locales.size()])


## Revient à la langue par défaut (démarrage, mise en veille).
func reset() -> void:
	set_locale(get_default_locale())


## Nom de la langue dans sa propre langue (« Français », « English »…).
func get_language_name(locale: String) -> String:
	var translation := TranslationServer.get_translation_object(locale)
	if translation:
		var language_name := String(translation.get_message(LANGUAGE_NAME_KEY))
		if not language_name.is_empty():
			return language_name
	var base := locale.get_slice("_", 0)
	if NATIVE_NAMES.has(base):
		return NATIVE_NAMES[base]
	return TranslationServer.get_locale_name(locale)


func _on_content_changed() -> void:
	_load_pack_ui_texts()
	_update_locales()
	if get_locale() not in _locales:
		reset()


func _update_locales() -> void:
	_locales.clear()
	var pack_locales := Content.get_locales()
	for locale: String in App.config.locales:
		if pack_locales.is_empty() or _pack_has(pack_locales, locale):
			_locales.append(locale)
		else:
			Content.report_error('langue "%s" demandée mais absente du pack' % locale)
	if _locales.is_empty():
		_locales = App.config.locales.duplicate()


func _load_pack_ui_texts() -> void:
	for translation: Translation in _pack_translations:
		TranslationServer.remove_translation(translation)
	for translation: Translation in _replaced_translations:
		TranslationServer.add_translation(translation)
	_pack_translations.clear()
	_replaced_translations.clear()
	var texts := _interface_texts() if Content.has_interface() else _ui_csv_texts()
	for locale: String in texts:
		_add_pack_translation(locale, texts[locale])


## Textes du groupe « interface », par langue du pack. Une traduction manquante (déjà signalée
## par la vérification du pack) prend le texte de la langue par défaut du pack.
func _interface_texts() -> Dictionary:
	if Content.has_file(UI_TEXTS_FILE):
		Content.report_error(
			(
				"%s ignoré : les textes de l'interface passent par le groupe « interface »"
				% UI_TEXTS_FILE
			)
		)
	var texts: Dictionary = {}
	var interface := Content.get_interface()
	var fallback := Content.get_default_locale()
	for locale: String in Content.get_locales():
		var messages: Dictionary = {}
		for key: Variant in interface:
			var value: Variant = interface[key]
			if not value is Dictionary:
				continue
			var message: Variant = value.get(locale)
			if not message is String or str(message).is_empty():
				message = value.get(fallback)
			if message is String and not str(message).is_empty():
				messages[str(key)] = message
		texts[locale] = messages
	return texts


## Textes d'un ui.csv du pack (programme sans schéma), par langue.
func _ui_csv_texts() -> Dictionary:
	var texts: Dictionary = {}
	if not Content.has_file(UI_TEXTS_FILE):
		return texts
	var file := FileAccess.open(Content.file_path(UI_TEXTS_FILE), FileAccess.READ)
	var header := file.get_csv_line()
	if header.size() < 2:
		Content.report_error("%s : en-tête attendu « keys,fr,en… »" % UI_TEXTS_FILE)
		return texts
	for column: int in range(1, header.size()):
		texts[header[column]] = {}
	while not file.eof_reached():
		var row := file.get_csv_line()
		if row.size() < 2 or row[0].is_empty():
			continue
		for column: int in range(1, mini(row.size(), header.size())):
			if not row[column].is_empty():
				texts[header[column]][row[0]] = row[column].c_unescape()
	return texts


## Crée la traduction d'une langue : textes du projet, puis ceux du pack par-dessus.
func _add_pack_translation(locale: String, messages: Dictionary) -> void:
	var merged := Translation.new()
	merged.locale = locale
	var original := _project_translation(locale)
	if original:
		for key: StringName in original.get_message_list():
			merged.add_message(key, original.get_message(key))
		TranslationServer.remove_translation(original)
		_replaced_translations.append(original)
	for key: String in messages:
		merged.add_message(key, messages[key])
	TranslationServer.add_translation(merged)
	_pack_translations.append(merged)


## Traduction du projet (localization/*.translation) pour exactement cette langue.
static func _project_translation(locale: String) -> Translation:
	var paths: PackedStringArray = ProjectSettings.get_setting(
		"internationalization/locale/translations", PackedStringArray()
	)
	for translation_path: String in paths:
		var translation := load(translation_path) as Translation
		if translation and translation.locale == locale:
			return translation
	return null


static func _pack_has(pack_locales: PackedStringArray, locale: String) -> bool:
	return locale in pack_locales or locale.get_slice("_", 0) in pack_locales
