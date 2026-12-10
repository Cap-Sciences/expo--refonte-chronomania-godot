extends Node
## Charte graphique de la thématique : couleurs et polices nommées par rôle, communes à toute
## l'exposition (voir docs/schema.md, « La charte graphique »).
##
## Le jeu déclare les rôles qu'il utilise dans la clé `charte` de content.schema.json, et le
## pack donne leurs valeurs (clé `charte` de content.json). Un rôle absent du pack n'est jamais
## une erreur : le jeu garde sa propre valeur, passée en repli.
##
## Usage :
##   %Bravo.modulate = Charte.couleur("succes", Color.GREEN)
##   %Titre.add_theme_font_override(&"font", Charte.police("titres", _police_du_jeu))
##
## Appliqué automatiquement : si le jeu déclare `polices.texte` ou `couleurs.texte`, ils
## deviennent la police et la couleur par défaut des Label, Button et RichTextLabel (thème par
## défaut de Godot, celui de tout Control où qu'il soit dans l'arbre). Un thème du projet ou
## d'un nœud, et une couleur réglée sur un nœud, restent prioritaires.

## Classes de nœud qui reçoivent la couleur du texte, avec le nom de leur couleur de thème.
const TEXT_COLORS := {
	&"Label": &"font_color",
	&"Button": &"font_color",
	&"RichTextLabel": &"default_color",
}

## Valeurs d'origine du thème par défaut, remises quand la thématique ne donne plus le rôle.
var _original_font: Font
var _original_colors: Dictionary[StringName, Color] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var theme := ThemeDB.get_default_theme()
	_original_font = theme.default_font
	for type: StringName in TEXT_COLORS:
		_original_colors[type] = theme.get_color(TEXT_COLORS[type], type)
	Content.content_changed.connect(_apply_theme)
	_apply_theme()


## Couleur d'un rôle (fond, texte, principale, secondaire, accent, succes, erreur), ou
## `fallback` si la thématique ne la donne pas.
func couleur(role: String, fallback := Color.WHITE) -> Color:
	if not _declared("couleurs", role):
		return fallback
	var value: Variant = _values("couleurs").get(role)
	return Color.html(value) if PackChecker.is_color(value) else fallback


## Police d'un rôle (titres, texte), ou `fallback` si la thématique ne la donne pas.
func police(role: String, fallback: Font = null) -> Font:
	if not _declared("polices", role):
		return fallback
	var file: Variant = _values("polices").get(role)
	if not file is String or not _safe(file) or not Content.has_file(file):
		return fallback
	var font := Content.load_font(file)
	return font if font else fallback


## Vrai si la thématique donne une valeur à ce rôle.
func has(kind: String, role: String) -> bool:
	return _values(kind).has(role)


## Pose police.texte et couleurs.texte sur le thème par défaut. Appelé au démarrage et à
## chaque nouveau pack, avant le retour à l'accueil qui recrée les scènes.
func _apply_theme() -> void:
	var theme := ThemeDB.get_default_theme()
	var font := _original_font
	if _schema_roles("polices").has("texte"):
		font = police("texte", _original_font)
	theme.default_font = font
	var declared := _schema_roles("couleurs").has("texte")
	for type: StringName in TEXT_COLORS:
		var color := _original_colors[type]
		if declared:
			color = couleur("texte", color)
		theme.set_color(TEXT_COLORS[type], type, color)


func _declared(kind: String, role: String) -> bool:
	if _schema_roles(kind).has(role):
		return true
	Content.report_error(
		'charte : rôle %s.%s lu par le jeu mais absent du schéma ("charte")' % [kind, role]
	)
	return false


func _schema_roles(kind: String) -> Array:
	var charte: Variant = Content.schema.data.get("charte", {})
	var roles: Variant = charte.get(kind, []) if charte is Dictionary else []
	return roles if roles is Array else []


func _values(kind: String) -> Dictionary:
	var values: Variant = Content.get_charte().get(kind, {})
	return values if values is Dictionary else {}


static func _safe(relative: String) -> bool:
	return not relative.is_absolute_path() and ".." not in relative.split("/")
