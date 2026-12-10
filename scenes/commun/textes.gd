class_name Textes
extends RefCounted
## Petits outils d'affichage partagés par les écrans du jeu.


## Label prêt pour un texte de contenu (non traduit par Godot : relu dans le pack).
static func label(taille: int, alignement := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var resultat := Label.new()
	resultat.horizontal_alignment = alignement
	resultat.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	resultat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	resultat.clip_text = true
	resultat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resultat.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	resultat.add_theme_font_size_override("font_size", taille)
	return resultat


## Place un contrôle dans son parent (coordonnées fixes : la table fait 1920 × 1080).
static func placer(controle: Control, rect: Rect2) -> void:
	controle.position = rect.position
	controle.size = rect.size


## Réduit la police d'un label jusqu'à ce que son texte tienne dans sa taille. Un Label
## n'affiche pas une ligne qui ne tient pas en entier : on compte donc des lignes complètes,
## interligne compris.
static func ajuster(label_a_ajuster: Label, taille_max: int, taille_min := 11) -> void:
	var police := label_a_ajuster.get_theme_font("font")
	var interligne := label_a_ajuster.get_theme_constant("line_spacing")
	var largeur := label_a_ajuster.size.x
	var taille := taille_max
	while taille > taille_min and police != null:
		var hauteur_ligne := police.get_height(taille)
		var lignes := 1
		var texte := label_a_ajuster.text
		if label_a_ajuster.uppercase:
			texte = texte.to_upper()
		if label_a_ajuster.autowrap_mode == TextServer.AUTOWRAP_OFF:
			# Une seule ligne : elle doit tenir en largeur.
			var largeur_texte := police.get_string_size(texte, 0, -1, taille).x
			if largeur_texte <= largeur and hauteur_ligne <= label_a_ajuster.size.y:
				break
			taille -= 1
			continue
		if not texte.is_empty():
			var bloc := police.get_multiline_string_size(
				texte, label_a_ajuster.horizontal_alignment, largeur, taille
			)
			lignes = maxi(1, roundi(bloc.y / hauteur_ligne))
		if lignes * (hauteur_ligne + interligne) - interligne <= label_a_ajuster.size.y:
			break
		taille -= 1
	label_a_ajuster.add_theme_font_size_override("font_size", taille)


## Position d'un événement tactile dans le repère d'un contrôle (rotation comprise).
static func position_locale(controle: CanvasItem, event: InputEvent) -> Vector2:
	var local := controle.make_input_local(event)
	var position: Variant = local.get("position")
	return position if position is Vector2 else Vector2(-1e6, -1e6)


## Score affiché : « 1 point », « 12 points ».
static func points(valeur: int) -> String:
	return "%d %s" % [valeur, TranslationServer.translate("point" if valeur <= 1 else "points")]
