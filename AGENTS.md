# Consignes pour une IA qui travaille sur ce projet

Projet Godot 4.7 en GDScript : un interactif d'exposition construit sur un template. Le
pourquoi de chaque règle est dans [CONTRIBUTING.md](CONTRIBUTING.md) ; lis-le avant un
changement qui touche au contenu. L'utilisateur écrit en français : réponds, commente et nomme
les messages d'erreur en français.

## Règles impératives

1. **Tout ce qui change d'une thématique à l'autre est un emplacement** de
   `content.schema.json`, lu avec `Content.text()`, `Content.image()`, `Content.list()`…
   Jamais de texte, d'image, de son ou de couleur de thématique en dur dans une scène ou le code.
2. **Tout texte affiché vient du pack** : emplacement `texte`, ou groupe réservé `interface`
   (l'identifiant sert de clé : Label au texte `commencer`, ou `tr("commencer")`). Un texte
   dessiné dans une image n'existe que là où le jeu offre `texte_dans_image` (docs/schema.md).
3. **Les règles du jeu (durées, nombres, difficulté) restent dans le code**, jamais dans le schéma.
4. **Le contenu ne fait jamais planter** : toute lecture peut renvoyer `null` ou une valeur
   neutre ; teste-la. Un problème propre au jeu se signale avec `Content.report_error()`.
5. **Couleurs et polices de la charte** : `Charte.couleur(role, repli)` et
   `Charte.police(role, repli)`, avec la valeur du jeu en repli ; le rôle doit être déclaré dans
   la clé `charte` du schéma.
6. **Le pack intégré `content/` reste complet et valide** dans toutes ses langues.
7. **Changer la forme du contenu** (retirer, renommer, changer un type, ajouter un emplacement
   obligatoire, durcir une contrainte) : incrémente `version_contenu` dans le schéma ET dans
   `content/manifest.json`, et dis-le à l'utilisateur (les packs publiés devront l'être à nouveau).
8. **N'utilise pas** `Content.load_json()` ni un fichier inventé dans le pack : ancienne API,
   gardée seulement pour les jeux pas encore migrés.
9. **Ne modifie pas le socle** (`core/`, `autoloads/`, `config/`) pour un besoin propre au jeu :
   le code du jeu va dans `scenes/` (ou un dossier ajouté au lint). Un manque du socle se signale
   à l'utilisateur.
10. **Lis les valeurs dans `_ready()`** et relis les valeurs traduites sur
    `NOTIFICATION_TRANSLATION_CHANGED`.

## Vérifier avant de dire que c'est fini

Lance ces commandes depuis la racine du projet (`godot` : l'exécutable Godot 4.7) et obtiens
0 erreur à chacune :

```bash
godot --headless --import                       # après un ajout de fichier ou de script
godot --headless -- --schema                    # le schéma est bien formé
godot --headless -- --validate                  # le pack intégré passe
godot --headless -- --validate --content /chemin/absolu/vers/un/autre/pack
gdlint autoloads core scenes config             # gdtoolkit 4.5.0
gdformat --check autoloads core scenes config
```

Une ligne `SCRIPT ERROR` ou `Parse Error` dans la sortie de Godot est un échec, même si le code
de sortie vaut 0. Pour essayer une scène sans écran :
`godot --headless res://scenes/<scene>.tscn -- --content <pack>` (un script de test peut
afficher des valeurs puis appeler `get_tree().quit()` ; retire-le ensuite).

Ce que tu n'as pas pu vérifier (rendu à l'écran, son réel, matériel), dis-le explicitement.

## Où est quoi

| Chemin | Contenu |
|---|---|
| `content.schema.json` | Ce qui est modifiable (format : [docs/schema.md](docs/schema.md)) |
| `content/` | Pack intégré : `manifest.json`, `content.json`, médias |
| `scenes/` | Code et scènes du jeu (`scenes/main/main.tscn` : accueil) |
| `config/app_config.tres` | Réglages : langues, veille, mode borne, OSC |
| `core/`, `autoloads/` | Socle du template (Content, Charte, Localization, App…) |
| `localization/translations.csv` | Seulement `LANGUAGE_NAME` (nom des langues) |
| `docs/` | Documentation et pack d'exemple, ignorés par Godot |

## Pièges

- Un caractère invisible (espace insécable, marque de direction…) écrit tel quel dans une chaîne
  d'un `.gd` : Godot refuse le script. Écris-le toujours sous forme d'échappement (antislash, `u`,
  quatre chiffres hexadécimaux), et vérifie que ton outil d'écriture ne l'a pas remplacé par le
  caractère lui-même.
- Godot lit tous les nombres JSON comme des décimaux (`1` devient `1.0`).
- Un `Control` ne reçoit pas le thème d'une fenêtre à travers un parent `Node` ou `Node2D` ; la
  charte passe donc par le thème par défaut, pas par un thème de fenêtre.
- Ne jamais repasser l'affichage Linux en X11 (voir le README, « Affichage Wayland »).
