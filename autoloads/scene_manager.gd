extends CanvasLayer
## Changement de scène avec fondu au noir et chargement en arrière-plan.
## Usage : SceneManager.change_scene("res://scenes/game/game.tscn")

const FADE_DURATION := 0.3

var _fade: ColorRect
var _busy := false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.modulate.a = 0.0
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fade)


func change_scene(path: String) -> void:
	if _busy:
		return
	_busy = true
	# Bloque les clics pendant la transition.
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	ResourceLoader.load_threaded_request(path)
	await _fade_to(1.0)

	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	var packed := ResourceLoader.load_threaded_get(path) as PackedScene
	if packed:
		get_tree().change_scene_to_packed(packed)
		await get_tree().scene_changed
	else:
		push_error("SceneManager: impossible de charger %s" % path)

	get_tree().paused = false
	await _fade_to(0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false


func reload_current_scene() -> void:
	change_scene(get_tree().current_scene.scene_file_path)


func _fade_to(alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", alpha, FADE_DURATION)
	await tween.finished
