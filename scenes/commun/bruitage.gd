class_name Bruitage
extends Node
## Joue les sons du groupe `sons` du pack. Un son absent du pack est simplement muet.

const LECTEURS := 6

var _lecteurs: Array[AudioStreamPlayer] = []


func _ready() -> void:
	for _i: int in LECTEURS:
		var lecteur := AudioStreamPlayer.new()
		add_child(lecteur)
		_lecteurs.append(lecteur)


func jouer(son: String) -> void:
	var emplacement := "sons." + son
	if not Content.has(emplacement):
		return
	var flux := Content.sound(emplacement)
	if flux == null:
		return
	for lecteur: AudioStreamPlayer in _lecteurs:
		if not lecteur.playing:
			lecteur.stream = flux
			lecteur.play()
			return
