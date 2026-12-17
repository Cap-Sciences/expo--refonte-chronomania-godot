class_name Pioche
extends RefCounted
## Tirage des cartes d'une partie, et contrôles du contenu que le schéma ne peut pas faire.


## Toutes les cartes du pack, de la plus petite valeur à la plus grande. À valeur égale, elles
## ont le même rang : la frise les accepte dans n'importe quel ordre. S'il manque une valeur,
## tout le pack garde l'ordre de la liste.
static func evenements() -> Array[Evenement]:
	var resultat: Array[Evenement] = []
	for item: ContentItem in Content.list("evenements"):
		resultat.append(Evenement.new(item, resultat.size()))
	if resultat.all(func(carte: Evenement) -> bool: return carte.a_valeur()):
		resultat.sort_custom(_avant)
		var rang := 0
		for i: int in resultat.size():
			if i > 0 and resultat[i].valeur() != resultat[i - 1].valeur():
				rang = i
			resultat[i].rang = rang
	return resultat


static func _avant(a: Evenement, b: Evenement) -> bool:
	if a.valeur() != b.valeur():
		return a.valeur() < b.valeur()
	return a.numero < b.numero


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
	var codes: Array[String] = []
	for item: ContentItem in Content.list("categories"):
		var code := item.text("code")
		if code in codes:
			Content.report_error("categories : le code « %s » est utilisé deux fois" % code)
		codes.append(code)
	var par_niveau: Dictionary[String, int] = {}
	for evenement: Evenement in evenements():
		var numero := evenement.numero
		if evenement.categorie() not in codes:
			Content.report_error(
				"evenements[%d] : famille « %s » inconnue" % [numero, evenement.categorie()]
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
					"evenements : %d cartes « %s », il en faut %d pour une table à %d places"
					% [par_niveau.get(niveau, 0), niveau, besoin, Regles.places()]
				)
			)
