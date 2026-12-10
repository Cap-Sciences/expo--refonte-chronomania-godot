"""Convertit un thème de l'ancien Chronomania (Unity, v1.17) en pack de contenu Godot.

Ancien format, dans Data/Themes/<thème>/ :
  FR.txt, AN.txt, ESP.txt   cartes : NUMERO;DATE;EVENEMENT;INDICE;DIFFICULTE;THEME (FR seul a
                            les deux dernières colonnes), UTF-8 ou Windows-1252
  Themes/Diffuse_ThemeN_JEU.jpg   texture 3D de la catégorie N (la face est recadrée, debout)
  Photos/<numéro>/*.jpg|png       photo de la carte <numéro>
  Videos/<numéro>/*.ogg           vidéo (Ogg Theora) de la carte <numéro>
  Background_jeu.png, Background_acceuil.png, Dos_carte.png

Le pack produit suit content.schema.json (programme « chronomania », version_contenu 1).
L'ordre chronologique est celui des NUMERO : la liste « evenements » est triée dessus.

Usage :
  python tools/convertir_theme.py <dossier du thème> <dossier de sortie>
      [--sons <dossier des sons Unity>] [--id odyssee] [--version 1.0.0]

Demande Pillow (pip install pillow).
"""

from __future__ import annotations

import argparse
import csv
import json
import re
import shutil
import sys
from pathlib import Path

from PIL import Image, ImageOps

PROGRAMME = "chronomania"
VERSION_CONTENU = 1
LANGUES = {"fr": "FR.txt", "en": "AN.txt", "es": "ESP.txt"}
DIFFICULTES = {"1": "facile", "2": "moyen", "3": "difficile"}

# Face de la carte dans la texture 3D (1024 × 1024). Elle y est couchée : on la tourne d'un quart
# de tour pour obtenir la carte debout (360 × 614), bandes de date et zones de texte comprises.
CADRE_CATEGORIE = (30, 636, 644, 996)
PHOTO_COTE_MAX = 1600

# Titre, accroche et charte de chaque thème connu (sinon : nom du dossier, valeurs neutres).
THEMES = {
	"odyssee": {
		"titre": {"fr": "Odyssée de l'espace", "en": "Space odyssey", "es": "Odisea del espacio"},
		"charte": {"fond": "#07142E", "principale": "#2F7FE0", "secondaire": "#132C57"},
	},
	"archeologie": {
		"titre": {"fr": "Archéologie", "en": "Archaeology", "es": "Arqueología"},
		"charte": {"fond": "#2A1A0E", "principale": "#C9822B", "secondaire": "#4F3420"},
	},
	"aviation": {
		"titre": {"fr": "Aviation", "en": "Aviation", "es": "Aviación"},
		"charte": {"fond": "#0D2236", "principale": "#3A9AD9", "secondaire": "#1D3D5C"},
	},
	"climat_vr": {
		"titre": {"fr": "Climat", "en": "Climate", "es": "Clima"},
		"charte": {"fond": "#0C2A22", "principale": "#3BAA6E", "secondaire": "#1B4A3B"},
	},
	"economie": {
		"titre": {"fr": "Économie", "en": "Economy", "es": "Economía"},
		"charte": {"fond": "#1E1530", "principale": "#B5893A", "secondaire": "#3A2C55"},
	},
}

ACCROCHE = {
	"fr": "Remettez l'histoire dans l'ordre : chacun son tour, placez votre carte sur la frise.",
	"en": "Put history back in order: take turns placing your card on the timeline.",
	"es": "Ordenad la historia: por turnos, colocad vuestra carta en la línea del tiempo.",
}

INTERFACE = {
	"facile": ("Facile", "Easy", "Fácil"),
	"moyen": ("Normal", "Normal", "Normal"),
	"difficile": ("Difficile", "Hard", "Difícil"),
	"toucher_ecran": ("Touchez l'écran pour jouer", "Touch the screen to play", "Tocad la pantalla para jugar"),
	"precedent": ("Précédent", "Previous", "Anterior"),
	"commencer": ("Commencer", "Start", "Empezar"),
	"joueur": ("Joueur", "Player", "Jugador"),
	"point": ("point", "point", "punto"),
	"points": ("points", "points", "puntos"),
	"regle_titre": ("Vous gagnerez :", "You will earn:", "Usted ganará:"),
	"regle_bien_placee": ("3 points par réponse juste", "3 points per correct answer", "3 puntos por cada respuesta correcta"),
	"regle_indice": (
		"2 points par réponse juste avec utilisation de l'indice",
		"2 points per correct answer if you use help",
		"2 puntos por cada respuesta correcta si se utiliza ayuda",
	),
	"regle_vote": ("1 point par vote juste", "1 point for the correct vote", "1 punto por el voto correcto"),
	"passe": ("Passé", "Past", "Pasado"),
	"futur": ("Futur", "Future", "Futuro"),
	"question_vote": ("La carte est-elle bien placée ?", "Is the card in the right place?", "¿Está bien colocada?"),
	"bien_placee": ("Bien placée !", "Right place!", "¡Bien colocada!"),
	"mal_placee": ("Mal placée…", "Wrong place…", "Mal colocada…"),
	"temps_ecoule": ("Temps écoulé", "Time's up", "Se acabó el tiempo"),
	"scores": ("Scores", "Scores", "Puntuaciones"),
	"rejouer": ("Rejouer", "Play again", "Otra vez"),
}

# Fichiers de l'ancien projet Unity (Assets/Data/11_Son) → emplacements du groupe « sons ».
SONS = {
	"clic": "Son_acceuil.wav",
	"joueur_arrive": "Son_badge_ou_click.mp3",
	"carte_posee": "Son_Carte.mp3",
	"bonne_reponse": "Son_bonnereponse.wav",
	"mauvaise_reponse": "Son_mauvaisereponse.wav",
	"minuteur": "Son _Timer.wav",
	"scores": "Son_acceuil.wav",
}

# Fautes connues dans les anciens fichiers : (thème, numéro, champ, valeur fautive, correction).
CORRECTIONS = [
	("odyssee", 8, "date", "15.10.582", "15.10.1582"),
]


def lire_texte(chemin: Path) -> str:
	brut = chemin.read_bytes()
	try:
		return brut.decode("utf-8-sig")
	except UnicodeDecodeError:
		return brut.decode("cp1252")


def lire_cartes(chemin: Path) -> dict[int, list[str]]:
	"""Lignes d'un fichier de cartes, par numéro. Le module csv respecte les « ; » entre
	guillemets, que l'ancien jeu coupait (carte rejetée)."""
	cartes: dict[int, list[str]] = {}
	lignes = csv.reader(lire_texte(chemin).splitlines(), delimiter=";")
	next(lignes, None)  # en-tête
	for ligne in lignes:
		if not ligne or not ligne[0].strip():
			continue
		try:
			numero = int(ligne[0].strip())
		except ValueError:
			print(f"  ! {chemin.name} : ligne ignorée (numéro illisible) : {ligne[:2]}")
			continue
		cartes[numero] = [nettoyer(champ) for champ in ligne]
	return cartes


def nettoyer(texte: str) -> str:
	texte = re.sub(r"\s+", " ", texte.replace(" ", " ")).strip()
	return texte.strip('"').strip()


def premier_fichier(dossier: Path, extensions: tuple[str, ...]) -> Path | None:
	if not dossier.is_dir():
		return None
	for fichier in sorted(dossier.iterdir()):
		if fichier.suffix.lower() in extensions:
			return fichier
	return None


def copier_image(source: Path, cible: Path, cote_max: int = 0) -> Path:
	"""Copie une image (réduite au besoin) et renvoie son chemin final. L'extension suit le
	vrai format du fichier : certains anciens « .png » sont des JPEG, que Godot refuse."""
	cible.parent.mkdir(parents=True, exist_ok=True)
	with Image.open(source) as image:
		vrai_format = "png" if image.format == "PNG" else "jpg"
		cible = cible.with_suffix("." + vrai_format)
		if cote_max and max(image.size) > cote_max:
			image.thumbnail((cote_max, cote_max))
			image.convert("RGB").save(cible.with_suffix(".jpg"), quality=88)
			return cible.with_suffix(".jpg")
		if image.format in ("PNG", "JPEG") and image.mode in ("RGB", "RGBA", "L", "P"):
			shutil.copyfile(source, cible)
		else:
			image.convert("RGB").save(cible, quality=90)
	return cible


def copier_fond(source: Path, cible: Path, taille_reelle: bool = False) -> Path:
	"""Fond d'écran en 1920 × 1080. `taille_reelle` : l'ancien jeu affichait le fond de table à
	sa taille réelle, centré ; une image plus grande que l'écran est donc découpée au centre
	(sans réduction), pour montrer la même chose qu'avant."""
	cible.parent.mkdir(parents=True, exist_ok=True)
	cible = cible.with_suffix(".jpg")
	Image.MAX_IMAGE_PIXELS = None
	with Image.open(source) as image:
		image = image.convert("RGB")
		largeur, hauteur = image.size
		if taille_reelle and largeur >= 1920 and hauteur >= 1080:
			gauche, haut = (largeur - 1920) // 2, (hauteur - 1080) // 2
			image = image.crop((gauche, haut, gauche + 1920, haut + 1080))
		ImageOps.fit(image, (1920, 1080), Image.LANCZOS).save(cible, quality=90)
	return cible


def convertir(source: Path, sortie: Path, sons: Path | None, pack_id: str, version: str) -> None:
	infos = THEMES.get(pack_id, {})
	langues = {code: lire_cartes(source / fichier) for code, fichier in LANGUES.items()}
	francais = langues["fr"]
	if sortie.exists():
		shutil.rmtree(sortie)
	sortie.mkdir(parents=True)

	# Écrans et dos de carte.
	table = copier_fond(source / "Background_jeu.png", sortie / "ecrans/table.png", taille_reelle=True)
	ecrans = {"table": table.relative_to(sortie).as_posix()}
	# Écran titre (logo) : celui du thème, sinon celui d'un autre thème (c'est le même logo).
	titres = [source / "Background_acceuil.png", *sorted(source.parent.glob("*/Background_acceuil.png"))]
	ecran_titre = next((chemin for chemin in titres if chemin.exists()), None)
	if ecran_titre is not None:
		accueil = copier_fond(ecran_titre, sortie / "ecrans/accueil.png")
		ecrans["accueil"] = accueil.relative_to(sortie).as_posix()
	dos = copier_image(source / "Dos_carte.png", sortie / "cartes/dos.png")

	# Catégories : face recadrée dans la texture 3D.
	noms = lire_correspondance(source / "correspondance.txt")
	nb_categories = max(int(ligne[5]) for ligne in francais.values() if len(ligne) > 5 and ligne[5])
	categories = []
	for numero in range(1, nb_categories + 1):
		texture = source / "Themes" / f"Diffuse_Theme{numero}_JEU.jpg"
		cible = sortie / f"categories/{numero:02d}.jpg"
		cible.parent.mkdir(parents=True, exist_ok=True)
		categorie: dict = {"image": f"categories/{numero:02d}.jpg"}
		if numero in noms:
			categorie["nom"] = noms[numero]
		if texture.exists():
			with Image.open(texture) as image:
				image.crop(CADRE_CATEGORIE).rotate(90, expand=True).convert("RGB").save(cible, quality=90)
		else:
			print(f"  ! catégorie {numero} : {texture.name} introuvable")
		categories.append(categorie)

	# Cartes, dans l'ordre des numéros (ordre chronologique).
	evenements = []
	for numero in sorted(francais):
		ligne_fr = francais[numero]
		if len(ligne_fr) < 6:
			print(f"  ! carte {numero} : colonnes manquantes, ignorée")
			continue
		carte: dict = {"date": {}, "evenement": {}, "indice": {}}
		for code, cartes in langues.items():
			ligne = cartes.get(numero)
			if ligne is None or len(ligne) < 4:
				print(f"  ! carte {numero} : absente en {code}")
				continue
			carte["date"][code] = ligne[1]
			carte["evenement"][code] = ligne[2]
			carte["indice"][code] = ligne[3]
		carte["difficulte"] = DIFFICULTES.get(ligne_fr[4], "moyen")
		carte["categorie"] = int(ligne_fr[5])
		photo = premier_fichier(source / "Photos" / str(numero), (".jpg", ".jpeg", ".png"))
		if photo:
			cible = copier_image(photo, sortie / f"photos/{numero}.jpg", PHOTO_COTE_MAX)
			carte["photo"] = cible.relative_to(sortie).as_posix()
		video = premier_fichier(source / "Videos" / str(numero), (".ogg", ".ogv"))
		if video:
			cible = sortie / f"videos/{numero}.ogv"
			cible.parent.mkdir(parents=True, exist_ok=True)
			shutil.copyfile(video, cible)
			carte["video"] = cible.relative_to(sortie).as_posix()
			carte.pop("photo", None)
		for theme, num, champ, faute, correction in CORRECTIONS:
			if theme == pack_id and num == numero:
				for code, valeur in carte[champ].items():
					if valeur == faute:
						carte[champ][code] = correction
						print(f"  corrigé : carte {numero}, {champ} {code} : {faute} → {correction}")
		evenements.append(carte)

	# Sons de l'ancien projet.
	groupe_sons = {}
	if sons:
		for slot, fichier in SONS.items():
			if (sons / fichier).exists():
				cible = sortie / "sons" / (slot + Path(fichier).suffix.lower())
				cible.parent.mkdir(parents=True, exist_ok=True)
				shutil.copyfile(sons / fichier, cible)
				groupe_sons[slot] = cible.relative_to(sortie).as_posix()

	couleurs = {"texte": "#FFFFFF", "succes": "#3CC46B", "erreur": "#E5484D"}
	couleurs.update(infos.get("charte", {"fond": "#101820", "principale": "#2F7FE0", "secondaire": "#25303C"}))
	titre = infos.get("titre", {code: source.name for code in LANGUES})
	content = {
		"titre": titre,
		"accroche": ACCROCHE,
		"ecrans": ecrans,
		"dos_carte": dos.relative_to(sortie).as_posix(),
		"categories": categories,
		"evenements": evenements,
		"sons": groupe_sons,
		"interface": {
			cle: dict(zip(LANGUES, valeurs)) for cle, valeurs in INTERFACE.items()
		},
		"charte": {"couleurs": couleurs},
	}
	manifest = {
		"id": pack_id,
		"version": version,
		"locales": list(LANGUES),
		"default_locale": "fr",
		"programme": PROGRAMME,
		"version_contenu": VERSION_CONTENU,
	}
	ecrire_json(sortie / "content.json", content)
	ecrire_json(sortie / "manifest.json", manifest)
	comptes = {d: sum(1 for e in evenements if e["difficulte"] == d) for d in DIFFICULTES.values()}
	print(f"{pack_id} : {len(evenements)} cartes {comptes}, {len(categories)} catégories, "
		f"{sum('photo' in e for e in evenements)} photos, {sum('video' in e for e in evenements)} vidéos")


def lire_correspondance(chemin: Path) -> dict[int, str]:
	noms: dict[int, str] = {}
	if chemin.exists():
		for ligne in lire_texte(chemin).splitlines():
			morceaux = ligne.split("=>")
			if len(morceaux) == 2 and morceaux[1].strip().isdigit():
				noms[int(morceaux[1].strip())] = morceaux[0].strip()[:40]
	return noms


def ecrire_json(chemin: Path, valeur: dict) -> None:
	chemin.write_text(json.dumps(valeur, ensure_ascii=False, indent="\t") + "\n", encoding="utf-8")


def main() -> int:
	sys.stdout.reconfigure(encoding="utf-8")
	analyse = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
	analyse.add_argument("source", type=Path)
	analyse.add_argument("sortie", type=Path)
	analyse.add_argument("--sons", type=Path)
	analyse.add_argument("--id")
	analyse.add_argument("--version", default="1.0.0")
	args = analyse.parse_args()
	pack_id = args.id or args.source.name.lower().replace("é", "e")
	convertir(args.source, args.sortie, args.sons, pack_id, args.version)
	return 0


if __name__ == "__main__":
	sys.exit(main())
