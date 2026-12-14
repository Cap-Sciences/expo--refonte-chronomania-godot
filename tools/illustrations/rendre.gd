extends SceneTree
## Rend les SVG de ce dossier en PNG dans le dossier donné en argument (voir dessiner.py).


func _init() -> void:
	var source: String = (get_script() as Script).resource_path.get_base_dir()
	var sortie: String = OS.get_cmdline_user_args()[0]
	for fichier: String in DirAccess.get_files_at(source):
		if fichier.get_extension() != "svg":
			continue
		var image := Image.new()
		if image.load_svg_from_string(FileAccess.get_file_as_string(source.path_join(fichier))):
			printerr("SVG illisible : ", fichier)
			continue
		image = _cadrer(image)
		image.save_png(sortie.path_join(fichier.get_basename() + ".png"))
		print(fichier, " ", image.get_size())
	quit()


## Recadre sur le dessin, avec une petite marge, dans un carré de 480 pixels.
func _cadrer(image: Image) -> Image:
	var utile := image.get_used_rect()
	var cote := int(maxi(utile.size.x, utile.size.y) * 1.08)
	var carre := Image.create(cote, cote, false, image.get_format())
	carre.blit_rect(image, utile, (Vector2i(cote, cote) - utile.size) / 2)
	carre.resize(480, 480, Image.INTERPOLATE_LANCZOS)
	return carre
