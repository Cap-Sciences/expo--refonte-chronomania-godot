class_name Pioche
extends RefCounted
## Tirage des cartes d'une partie, et contrôles du contenu que le schéma ne peut pas faire.


## Toutes les cartes du pack, dans l'ordre chronologique.
static func evenements() -> Array[Evenement]:
	var resultat: Array[Evenement] = []
	var rang := 0
	for item: ContentItem in Content.list("evenements"):
		resultat.append(Evenement.new(item, rang))
		rang += 1
	return resultat


## Tire au hasard `nombre` cartes de la difficulté demandée. S'il en manque, la partie se
## joue avec celles qui existent.
static func tirer(niveau: String, nombre: int) -> Array[Evenement]:
	var candidates: Array[Evenement] = []
	for evenement: Evenement in evenements():
		if evenement.difficulte() == niveau:
			candidates.append(evenement)
	if candidates.size() < nombre:
		Content.report_error(
			(
				"evenements : %d cartes « %s », la partie en demande %d"
				% [candidates.size(), niveau, nombre]
			)
		)
	candidates.shuffle()
	return candidates.slice(0, mini(nombre, candidates.size()))


## Contrôles propres au jeu, signalés dans l'overlay F12 et par --validate.
static func verifier() -> void:
	var nb_categories := Content.list("categories").size()
	var par_niveau: Dictionary[String, int] = {}
	for evenement: Evenement in evenements():
		var numero := evenement.rang + 1
		if evenement.categorie() < 1 or evenement.categorie() > nb_categories:
			Content.report_error(
				(
					"evenements[%d] : catégorie %d inconnue (le pack en a %d)"
					% [numero, evenement.categorie(), nb_categories]
				)
			)
		if evenement.a_photo() and evenement.a_video():
			Content.report_error(
				"evenements[%d] : photo et vidéo, seule la vidéo sera montrée" % numero
			)
		par_niveau[evenement.difficulte()] = par_niveau.get(evenement.difficulte(), 0) + 1
	for niveau: String in Regles.DIFFICULTES:
		var besoin := Regles.cartes_max(niveau)
		if par_niveau.get(niveau, 0) < besoin:
			Content.report_error(
				(
					"evenements : %d cartes « %s », il en faut %d pour une partie à 6 joueurs"
					% [par_niveau.get(niveau, 0), niveau, besoin]
				)
			)
