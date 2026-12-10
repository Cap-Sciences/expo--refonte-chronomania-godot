extends CanvasLayer
## Overlay de diagnostic pour l'installation sur site, affiché avec l'action debug_toggle (F12).
## Montre la langue, la veille, le pack de contenu et ses erreurs, puis les dernières entrées
## reçues (touches, boutons, tactile, OSC) avec les actions qu'elles déclenchent : pratique pour
## câbler et tester le matériel.

const MAX_LINES := 12
const MAX_ERRORS := 6

var _label := Label.new()
var _lines: PackedStringArray = []


func _ready() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	var panel := PanelContainer.new()
	panel.position = Vector2(16, 16)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.self_modulate = Color(1, 1, 1, 0.85)
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label.add_theme_font_size_override(&"font_size", 18)
	panel.add_child(_label)
	add_child(panel)

	OscInput.message_received.connect(_on_osc_message)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_toggle"):
		visible = not visible
		Input.mouse_mode = (
			Input.MOUSE_MODE_VISIBLE
			if visible or not (App.is_kiosk() and App.config.hide_cursor)
			else Input.MOUSE_MODE_HIDDEN
		)
		return
	if visible and _is_loggable(event):
		_log("%s → %s" % [event.as_text(), _actions_for(event)])


func _process(_delta: float) -> void:
	if not visible:
		return
	var app_name: String = ProjectSettings.get_setting("application/config/name")
	var version: String = ProjectSettings.get_setting("application/config/version")
	var scene := get_tree().current_scene
	var idle := App.get_idle_time_left()
	var osc := "port %d" % App.config.osc_port if OscInput.is_listening() else "désactivé"

	var header := PackedStringArray()
	header.append("%s v%s — %d FPS" % [app_name, version, Engine.get_frames_per_second()])
	header.append("Scène : %s" % (scene.scene_file_path if scene else "—"))
	header.append("Langue : %s %s" % [Localization.get_locale(), Localization.get_locales()])
	header.append("Veille dans : %s" % ("%.0f s" % idle if idle > 0.0 else "—"))
	header.append("OSC : %s" % osc)
	var fallback := " (REPLI)" if Content.is_fallback else ""
	var pack := '"%s" v%s%s' % [Content.get_id(), Content.get_version(), fallback]
	header.append("Contenu : %s — %s" % [pack, Content.path])
	header.append("Site : %s" % (App.site.path if not App.site.path.is_empty() else "config Godot"))
	header.append("Erreurs de contenu : %d" % Content.errors.size())
	for message: String in Content.errors.slice(0, MAX_ERRORS):
		header.append("  • %s" % message)
	header.append("")
	_label.text = "\n".join(header + _lines)


func _log(line: String) -> void:
	_lines.append(line)
	if _lines.size() > MAX_LINES:
		_lines.remove_at(0)


func _on_osc_message(address: String, arguments: Array) -> void:
	if visible:
		_log("OSC %s %s" % [address, arguments])


static func _is_loggable(event: InputEvent) -> bool:
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		return false
	if event is InputEventJoypadMotion:
		return absf((event as InputEventJoypadMotion).axis_value) > 0.5
	return event.is_pressed() and not event.is_echo()


static func _actions_for(event: InputEvent) -> String:
	if event is InputEventAction:
		return String((event as InputEventAction).action)
	var actions := PackedStringArray()
	for action: StringName in InputMap.get_actions():
		if not String(action).begins_with("ui_") and event.is_action(action):
			actions.append(action)
	return ", ".join(actions) if not actions.is_empty() else "(aucune action)"
