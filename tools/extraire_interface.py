"""Extrait les éléments d'interface de Chronomania v1.17 (projet Unity) vers le jeu Godot.

Usage :
    python -I tools/extraire_interface.py <dossier Assets du projet Unity> <dossier Themes>

<dossier Themes> : Data/Themes de la version compilée (pour le bouton « rejoindre »).
Les images sont copiées dans scenes/commun/interface/, la police digitale dans
scenes/commun/polices/. Ce sont les images du jeu (communes à tous les thèmes), pas du
contenu : elles ne passent donc pas par le pack.

Les images avec un texte incrusté (« COMMENCER », « PASSÉ »…) ne sont pas reprises : le texte
vient du pack. Le fond de bouton est reconstruit à partir du bouton « rejoindre », icône effacée.
"""

from __future__ import annotations

import shutil
import sys
from pathlib import Path

from PIL import Image

RACINE = Path(__file__).resolve().parent.parent
INTERFACE = RACINE / "scenes/commun/interface"
POLICES = RACINE / "scenes/commun/polices"

# Nom dans le jeu : chemin dans Assets/Data.
IMAGES = {
	"cadre_joueur": "5_Ingame/cadre_joueur.png",
	"fond_cadre_joueur": "5_Ingame/Image_fond_cadre_joueur.png",
	"timer_blanc": "5_Ingame/Barre_timer_blanc.png",
	"timer_jaune_clair": "5_Ingame/Barre_timer_jaune_clair.png",
	"timer_jaune": "5_Ingame/Barre_timer_jaune.png",
	"timer_orange": "5_Ingame/Barre_timer_orange.png",
	"timer_rouge": "5_Ingame/Barre_timer_rouge.png",
	"vote_vrai": "5_Ingame/valide_actif.png",
	"vote_vrai_choisi": "5_Ingame/valide_vert.png",
	"vote_faux": "5_Ingame/Petite_croix_non_active.png",
	"vote_faux_choisi": "5_Ingame/Petite_croix_vert.png",
	"indice": "5_Ingame/interogation_actif.png",
	"accueil": "5_Ingame/home_actif.png",
	"contour_bouton": "5_Ingame/Contour_lumineux_bouton.png",
	"frise": "5_Ingame/Timeline_Ingame.png",
	"resultat_vrai": "8_Carte_chronomania/Vrai_Carte.png",
	"resultat_faux": "8_Carte_chronomania/Faux_Carte.png",
	"fenetre_choix": "7_Images_bases/Fenetre_choix_difficulte.png",
	"tableau_scores": "7_Images_bases/tableau_score_fin.png",
	"difficulte_facile": "7_Images_bases/Bouton_Facile.png",
	"difficulte_moyen": "7_Images_bases/Bouton_Moyen.png",
	"difficulte_difficile": "7_Images_bases/Bouton_difficile.png",
	"langue_fr": "7_Images_bases/Bouton_Francais.png",
	"langue_en": "7_Images_bases/Bouton_Anglais.png",
	"langue_es": "7_Images_bases/Bouton_Espagnole.png",
	"contour_joueur_actif": "9_FX/Contour_Joueur_Actif.png",
	"etoile": "9_FX/etoile.png",
}
POLICE_DIGITALE = "1_Typos/Open 24 Display St/Open24DisplaySt.TTF"


def rogner(image: Image.Image) -> Image.Image:
	"""Retire les bords entièrement transparents."""
	boite = image.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox()
	return image.crop(boite) if boite else image


def effacer_icone(pilule: Image.Image, colonnes: range, rangees: range) -> Image.Image:
	"""Efface l'icône de la pilule : le fond n'est qu'un dégradé horizontal, chaque colonne de
	la zone de l'icône reprend donc la couleur de sa rangée du haut, au-dessus de l'icône."""
	pilule = pilule.copy()
	px = pilule.load()
	for x in colonnes:
		couleur = px[x, rangees.start - 1]
		for y in rangees:
			px[x, y] = couleur
	return pilule


def main() -> None:
	if len(sys.argv) != 3:
		sys.exit(__doc__)
	assets = Path(sys.argv[1]) / "Data"
	themes = Path(sys.argv[2])
	INTERFACE.mkdir(parents=True, exist_ok=True)
	POLICES.mkdir(parents=True, exist_ok=True)
	for nom, chemin in IMAGES.items():
		with Image.open(assets / chemin) as image:
			image.convert("RGBA").save(INTERFACE / f"{nom}.png", optimize=True)
	# Bouton « rejoindre » (pilule bleue avec l'icône de signal), et fond de bouton vierge.
	with Image.open(themes / "aviation/Bouton_ajouter_joueur.png") as image:
		pilule = rogner(image.convert("RGBA"))
	pilule.save(INTERFACE / "rejoindre.png", optimize=True)
	bouton = effacer_icone(pilule, range(150, 340), range(26, 214))
	# Réduit à 40 % : les boutons du jeu sont moins hauts, les coins arrondis restent en entier.
	bouton = bouton.resize((round(bouton.width * 0.4), round(bouton.height * 0.4)), Image.LANCZOS)
	bouton.save(INTERFACE / "bouton.png", optimize=True)
	shutil.copyfile(assets / POLICE_DIGITALE, POLICES / "open24_display.ttf")
	print(f"{len(IMAGES) + 2} images dans {INTERFACE.relative_to(RACINE)}")


if __name__ == "__main__":
	main()
