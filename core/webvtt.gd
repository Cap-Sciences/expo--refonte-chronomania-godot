class_name WebVTT
extends RefCounted
## Lecture d'un fichier de sous-titres WebVTT (https://www.w3.org/TR/webvtt1/).
##
## On ne garde que l'essentiel : le temps de début, de fin et le texte de chaque réplique.
## Les blocs NOTE, STYLE et REGION, les identifiants de réplique et les réglages de position
## sont ignorés. Les balises (<i>, <b>, <v Nom>…) sont retirées, les entités (&amp;…) décodées.

const ENTITIES := {
	"&amp;": "&",
	"&lt;": "<",
	"&gt;": ">",
	"&nbsp;": "\u00a0",
	"&lrm;": "\u200e",
	"&rlm;": "\u200f",
}

## Répliques, dans l'ordre du fichier : { "start": float, "end": float, "text": String }.
var cues: Array[Dictionary] = []
## Problèmes rencontrés (fichier vide, en-tête absent, horodatage illisible…).
var errors := PackedStringArray()


static func load_file(full_path: String) -> WebVTT:
	if not FileAccess.file_exists(full_path):
		var missing := WebVTT.new()
		missing.errors.append("%s introuvable" % full_path.get_file())
		return missing
	return parse(FileAccess.get_file_as_string(full_path))


static func parse(source: String) -> WebVTT:
	var vtt := WebVTT.new()
	var text := source.trim_prefix("\ufeff").replace("\r\n", "\n").replace("\r", "\n")
	var first := text.get_slice("\n", 0)
	if not (first == "WEBVTT" or first.begins_with("WEBVTT ") or first.begins_with("WEBVTT\t")):
		vtt.errors.append("en-tête WEBVTT absent")
		return vtt
	var blocks := text.split("\n\n", false)
	for index: int in range(1, blocks.size()):
		vtt._read_block(blocks[index].strip_edges(true, false))
	return vtt


## Texte à afficher au temps `time` (secondes), vide entre deux répliques. Si plusieurs
## répliques se chevauchent, leurs textes sont empilés.
func text_at(time: float) -> String:
	var lines := PackedStringArray()
	for cue: Dictionary in cues:
		if cue.start <= time and time < cue.end:
			lines.append(cue.text)
	return "\n".join(lines)


func _read_block(block: String) -> void:
	var lines := block.split("\n")
	if lines.is_empty() or lines[0].begins_with("NOTE"):
		return
	if lines[0].begins_with("STYLE") or lines[0].begins_with("REGION"):
		return
	var timing := 0
	if not "-->" in lines[0]:
		timing = 1  # La première ligne est l'identifiant de la réplique.
	if timing >= lines.size() or not "-->" in lines[timing]:
		errors.append("bloc sans horodatage : « %s »" % lines[0].left(40))
		return
	var parts := lines[timing].split("-->")
	var start := _seconds(parts[0].strip_edges())
	var end := _seconds(parts[1].strip_edges().get_slice(" ", 0).get_slice("\t", 0))
	if start < 0.0 or end < 0.0 or end < start:
		errors.append("horodatage illisible : « %s »" % lines[timing])
		return
	var body := "\n".join(lines.slice(timing + 1))
	cues.append({"start": start, "end": end, "text": _clean(body)})


## « 01:02:03.456 » ou « 02:03.456 » en secondes ; -1 si illisible.
static func _seconds(stamp: String) -> float:
	var fields := stamp.split(":")
	if fields.size() < 2 or fields.size() > 3 or not fields[-1].is_valid_float():
		return -1.0
	var total := float(fields[-1])
	for index: int in range(fields.size() - 1):
		if not fields[index].is_valid_int():
			return -1.0
		total += int(fields[index]) * pow(60.0, fields.size() - 1 - index)
	return total


static func _clean(body: String) -> String:
	var result := ""
	var in_tag := false
	for character: String in body:
		if character == "<":
			in_tag = true
		elif character == ">" and in_tag:
			in_tag = false
		elif not in_tag:
			result += character
	for entity: String in ENTITIES:
		result = result.replace(entity, ENTITIES[entity])
	return result.strip_edges()
