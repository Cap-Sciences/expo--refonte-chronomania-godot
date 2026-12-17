class_name Regles
extends RefCounted
## Règles du jeu : durées, nombre de cartes, points. Elles restent dans le code (pas dans le
## pack) : la médiation ne doit pas pouvoir rendre le jeu injouable depuis le CMS.
## Valeurs reprises de Chronomania v1.17 (config.conf).

## Secondes pour poser sa carte.
const TEMPS_JEU := 30.0
## Secondes pour voter.
const TEMPS_VOTE := 10.0
## Secondes d'affichage du résultat (bien ou mal placée).
const TEMPS_RESULTAT := 4.0
## Secondes d'affichage de la photo.
const TEMPS_PHOTO := 7.0
## Secondes avant le tour suivant.
const TEMPS_PLACER := 2.5
## Une vidéo plus longue est coupée.
const VIDEO_MAX := 60.0
## Dernières secondes où le minuteur bat deux fois plus vite.
const TEMPS_URGENT := 5.0

const POINTS_BIEN_PLACEE := 3
const POINTS_AVEC_INDICE := 2
const POINTS_VOTE := 1

const DIFFICULTES: Array[String] = ["facile", "moyen", "difficile"]
## Cartes à jouer, par nombre de joueurs (1 à 6) et par difficulté.
const CARTES := [
	[8, 15, 20],
	[8, 16, 20],
	[9, 15, 21],
	[8, 16, 20],
	[10, 15, 20],
	[12, 18, 24],
]

## Difficulté choisie à l'accueil.
static var difficulte := "moyen"


## Cartes à tirer : celles des joueurs, plus la première carte posée sur la frise.
static func nombre_cartes(joueurs: int, niveau: String) -> int:
	var ligne: Array = CARTES[clampi(joueurs, 1, CARTES.size()) - 1]
	return int(ligne[maxi(DIFFICULTES.find(niveau), 0)]) + 1


## Nombre de places autour de la table : 4 (les grands côtés) ou 6 (avec les petits côtés).
## Le pack le choisit (emplacement `places`) ; sans réponse, 4.
static func places() -> int:
	return 6 if Content.choice("places") == "6" else 4


## Plus grand nombre de cartes qu'une partie peut demander pour une difficulté, selon le
## nombre de places de la table.
static func cartes_max(niveau: String) -> int:
	var plus_grand := 0
	for joueurs: int in range(1, places() + 1):
		plus_grand = maxi(plus_grand, nombre_cartes(joueurs, niveau))
	return plus_grand
