extends Node
## Cœur de l'interactif : configuration, profil de site, mode borne et mise en veille.
## La config se règle dans res://config/app_config.tres. Un profil de site (site.json)
## peut en surcharger les réglages liés au lieu : voir config/site_profile.gd.
##
## Options de ligne de commande (après le nom de l'exécutable) :
##   --content <dossier>  pack de contenu à utiliser (aperçu sur un poste de bureau)
##   --site <fichier>     profil de site à utiliser
##   --locale <code>      langue par défaut, prioritaire sur le site et la config
##   --validate           charge le pack, affiche les erreurs et quitte (code 1 si erreur)
##   --schema             vérifie le schéma de contenu, l'affiche et quitte (code 1 si erreur)

const CONFIG_PATH := "res://config/app_config.tres"

## Config effective : la ressource .tres, puis le profil de site, puis --locale.
var config: AppConfig = (load(CONFIG_PATH) as AppConfig).duplicate()
## Profil de site chargé (site.path est vide s'il n'y en a pas).
var site: SiteProfile

var _idle_timer := Timer.new()
var _content_timer := Timer.new()
var _session_active := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_site_profile()
	_idle_timer.one_shot = true
	_idle_timer.timeout.connect(_on_idle_timeout)
	add_child(_idle_timer)
	if has_cmdline_flag("schema"):
		_print_schema_and_quit.call_deferred()
		return
	if has_cmdline_flag("validate"):
		_validate_and_quit.call_deferred()
		return
	if is_kiosk():
		_apply_kiosk_mode()
	if config.content_check_interval > 0.0:
		_content_timer.wait_time = config.content_check_interval
		_content_timer.timeout.connect(_on_content_check)
		add_child(_content_timer)
		_content_timer.start()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("app_quit"):
		quit()
	elif _is_visitor_input(event):
		register_activity()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not get_tree().auto_accept_quit:
		push_warning("App: fermeture bloquée (mode borne). Utiliser l'action app_quit.")


## Vrai si le mode borne s'applique (toujours dans un export, optionnel dans l'éditeur).
func is_kiosk() -> bool:
	return not OS.has_feature("editor") or config.kiosk_in_editor


## Relance le compte à rebours de mise en veille. À appeler aussi pendant les contenus
## passifs (vidéo longue…) pour éviter un retour à l'accueil en cours de lecture.
func register_activity() -> void:
	if not _session_active:
		_session_active = true
		Events.session_started.emit()
	if config.idle_timeout > 0.0:
		_idle_timer.start(config.idle_timeout)


func get_idle_time_left() -> float:
	return _idle_timer.time_left


## Charge l'écran d'accueil, ou le recharge si c'est déjà la scène affichée.
func go_home() -> void:
	SceneManager.change_scene(config.home_scene)


func quit(exit_code := 0) -> void:
	get_tree().quit(exit_code)


## Valeur d'une option de ligne de commande : « --nom valeur » ou « --nom=valeur ».
## Renvoie une chaîne vide si l'option est absente.
static func get_cmdline_option(option: String) -> String:
	var args := _cmdline_args()
	var flag := "--" + option
	for i: int in args.size():
		if args[i].begins_with(flag + "="):
			return args[i].trim_prefix(flag + "=")
		if args[i] == flag and i + 1 < args.size():
			return args[i + 1]
	return ""


static func has_cmdline_flag(option: String) -> bool:
	return "--" + option in _cmdline_args()


static func _cmdline_args() -> PackedStringArray:
	return OS.get_cmdline_args() + OS.get_cmdline_user_args()


func _load_site_profile() -> void:
	var site_path := get_cmdline_option("site")
	if site_path.is_empty() and not OS.has_feature("editor"):
		site_path = OS.get_executable_path().get_base_dir().path_join(SiteProfile.FILE_NAME)
	site = SiteProfile.load_from(site_path)
	for message: String in site.errors:
		push_warning("App: %s" % message)
	site.apply_to(config)
	var locale := get_cmdline_option("locale")
	if not locale.is_empty():
		config.default_locale = locale
		if locale not in config.locales:
			var locales := config.locales
			locales.append(locale)
			config.locales = locales


func _apply_kiosk_mode() -> void:
	if config.fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	if config.hide_cursor:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	get_tree().auto_accept_quit = not config.block_quit
	DisplayServer.screen_set_keep_on(true)


func _on_idle_timeout() -> void:
	_session_active = false
	Events.idle_timeout.emit()
	# Personne devant la borne : c'est le moment d'appliquer un nouveau pack.
	var content_changed := Content.reload()
	if config.reset_locale_on_idle:
		Localization.reset()
	var current := get_tree().current_scene
	if content_changed or current == null or current.scene_file_path != config.home_scene:
		go_home()


## Pendant la veille, un nouveau pack s'applique sans attendre de visiteur. Sans cette
## vérification, une borne que personne ne touche garderait l'ancien contenu indéfiniment
## (le délai de veille ne démarre qu'après une interaction). Pendant une session, rien ne
## change : le pack sera rechargé à la fin de la session (_on_idle_timeout).
func _on_content_check() -> void:
	if _session_active:
		return
	if Content.reload():
		go_home()


## Mode --validate : laisse le projet lire son contenu (autoloads et scène principale),
## puis affiche le rapport et quitte.
func _validate_and_quit() -> void:
	for _i: int in 3:
		await get_tree().process_frame
	var errors := Content.errors + site.errors
	print('Pack : "%s" v%s (%s)' % [Content.get_id(), Content.get_version(), Content.path])
	print("Site : %s" % (site.path if not site.path.is_empty() else "aucun (config Godot)"))
	print("Langues : %s" % ", ".join(Localization.get_locales()))
	for message: String in errors:
		printerr("ERREUR %s" % message)
	print("%d erreur(s)" % errors.size())
	quit(1 if not errors.is_empty() else 0)


## Mode --schema : vérifie le schéma de contenu, l'affiche s'il est bien formé, puis quitte.
func _print_schema_and_quit() -> void:
	var schema := Content.schema
	if not schema.exists:
		printerr("ERREUR %s introuvable : ce programme ne déclare pas son contenu" % schema.path)
		quit(1)
		return
	for message: String in schema.errors:
		printerr("ERREUR %s" % message)
	if schema.errors.is_empty():
		print(FileAccess.get_file_as_string(schema.path).strip_edges())
	print("%d erreur(s)" % schema.errors.size())
	quit(1 if not schema.errors.is_empty() else 0)


static func _is_visitor_input(event: InputEvent) -> bool:
	if event is InputEventMouseMotion:
		return false  # Une souris qui glisse ne doit pas maintenir la session.
	if event is InputEventJoypadMotion:
		return absf((event as InputEventJoypadMotion).axis_value) > 0.5
	if event is InputEventScreenDrag:
		return true
	return event.is_pressed() and not event.is_echo()
