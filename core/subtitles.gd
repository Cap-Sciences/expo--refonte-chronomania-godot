class_name Subtitles
extends Label
## Sous-titres d'un son ou d'une vidéo du pack, synchronisés sur son lecteur.
##
## Dans une scène : ajouter un nœud Subtitles (c'est un Label, à placer et habiller comme les
## autres textes), lui donner `player` (un VideoStreamPlayer, AudioStreamPlayer,
## AudioStreamPlayer2D ou 3D) et `slot`, l'emplacement du schéma déclaré avec
## "sous_titres": true. Le fichier WebVTT de la langue active est relu quand la langue change.
##
##   %Video.stream = Content.video("intro")
##   %Video.play()  # %SousTitres suit tout seul (player = %Video, slot = "intro")
##
## Sans `slot`, load_file() donne directement un fichier de sous-titres.

## Lecteur dont la position règle le texte affiché.
@export var player: Node
## Emplacement du schéma (son ou vidéo avec sous-titres), ex. « intro » ou « sons.voix ».
@export var slot := ""

var _vtt := WebVTT.new()


func _ready() -> void:
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	text = ""
	if not slot.is_empty():
		reload()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and not slot.is_empty():
		reload()


func _process(_delta: float) -> void:
	var playing := _is_playing()
	var current := _vtt.text_at(_position()) if playing else ""
	if text != current:
		text = current


## Relit les sous-titres de `slot` dans la langue active.
func reload() -> void:
	var file := Content.subtitles(slot)
	if file.is_empty():
		_vtt = WebVTT.new()
		return
	load_file(file)


## Charge un fichier WebVTT (chemin complet). Ses problèmes sont signalés comme erreurs de
## contenu (overlay F12, --validate).
func load_file(full_path: String) -> void:
	_vtt = WebVTT.load_file(full_path)
	for problem: String in _vtt.errors:
		Content.report_error("%s : %s" % [full_path.get_file(), problem])


func _is_playing() -> bool:
	if player is VideoStreamPlayer:
		return (player as VideoStreamPlayer).is_playing()
	if (
		player is AudioStreamPlayer
		or player is AudioStreamPlayer2D
		or player is AudioStreamPlayer3D
	):
		return player.playing
	return false


## Position de lecture en secondes, corrigée du retard de la sortie audio pour un son.
func _position() -> float:
	if player is VideoStreamPlayer:
		return (player as VideoStreamPlayer).stream_position
	return player.get_playback_position() + AudioServer.get_time_since_last_mix()
