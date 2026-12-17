"""Contrôle que la description du jeu dans content.schema.json suit les règles du code.

Les chiffres cités dans `jeu.regles` sont écrits à la main : ce script les relit dans
scenes/jeu/regles.gd et signale tout écart, et vérifie que chaque emplacement de contenu a des
consignes. Usage : python tools/controler_schema.py (code 1 s'il y a un écart).
"""
import io
import json
import re
import sys
from pathlib import Path

RACINE = Path(__file__).resolve().parent.parent
TYPES_SANS_CONSIGNES = {"son"}  # sons optionnels : le libellé suffit


def constantes(texte):
    return {m.group(1): float(m.group(2)) for m in re.finditer(r"^const (\w+) := ([\d.]+)", texte, re.M)}


def cartes(texte):
    bloc = re.search(r"const CARTES := \[(.*?)\n\]", texte, re.S).group(1)
    return [[int(n) for n in re.findall(r"\d+", ligne)] for ligne in bloc.split("],") if re.search(r"\d", ligne)]


def champs(liste, parent=""):
    for champ in liste:
        chemin = parent + champ["id"]
        yield chemin, champ
        yield from champs(champ.get("champs", []), chemin + ".")


def main():
    schema = json.loads(io.open(RACINE / "content.schema.json", encoding="utf-8").read())
    regles = io.open(RACINE / "scenes/jeu/regles.gd", encoding="utf-8").read()
    c, tableau = constantes(regles), cartes(regles)
    texte = " ".join(schema["jeu"]["regles"])
    attendu = {
        "temps de pose": ("%d secondes pour poser" % c["TEMPS_JEU"], texte),
        "temps de vote": ("%d secondes pour voter" % c["TEMPS_VOTE"], texte),
        "points": ("%d points" % c["POINTS_BIEN_PLACEE"], texte),
        "points avec indice": ("%d points si" % c["POINTS_AVEC_INDICE"], texte),
        "point de vote": ("%d point." % c["POINTS_VOTE"], texte),
        "cartes minimum": ("de %d à %d cartes" % (min(l[0] for l in tableau) + 1, max(l[2] for l in tableau) + 1), texte),
        "cartes par difficulté, 6 places": (
            "%d cartes faciles, %d normales et %d difficiles" % tuple(max(l[i] for l in tableau) + 1 for i in range(3)),
            texte,
        ),
        "cartes par difficulté, 4 places": (
            "%d cartes faciles, %d normales et %d difficiles" % tuple(max(l[i] for l in tableau[:4]) + 1 for i in range(3)),
            texte,
        ),
    }
    ecarts = ["jeu.regles : « %s » absent (%s)" % (valeur, nom) for nom, (valeur, source) in attendu.items() if valeur not in source]
    for chemin, champ in champs(schema["emplacements"]):
        if champ["type"] in TYPES_SANS_CONSIGNES or chemin.startswith("sons."):
            continue
        if champ["type"] not in ("groupe",) and "consignes" not in champ and not chemin.startswith("interface."):
            ecarts.append("%s : pas de « consignes »" % chemin)
    for ecart in ecarts:
        print(ecart)
    print("%d écart(s)" % len(ecarts))
    return 1 if ecarts else 0


if __name__ == "__main__":
    sys.exit(main())
