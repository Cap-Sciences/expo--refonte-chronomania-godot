class_name Couleurs
extends RefCounted
## Couleurs et polices de la charte, avec les valeurs du jeu en repli.


static func fond() -> Color:
	return Charte.couleur("fond", Color("#07142e"))


static func texte() -> Color:
	return Charte.couleur("texte", Color.WHITE)


static func principale() -> Color:
	return Charte.couleur("principale", Color("#2f7fe0"))


static func secondaire() -> Color:
	return Charte.couleur("secondaire", Color("#132c57"))


static func succes() -> Color:
	return Charte.couleur("succes", Color("#3cc46b"))


static func erreur() -> Color:
	return Charte.couleur("erreur", Color("#e5484d"))


## Police des titres, ou null pour garder celle du thème.
static func police_titres() -> Font:
	return Charte.police("titres", null)
