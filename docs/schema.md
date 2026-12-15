# Schéma de contenu (spécification, version 1)

> **Statut :** format validé le 6 novembre 2026 et implémenté dans le template (lecture du schéma,
> vérification des packs, lecture par emplacement, charte, sous-titres, release). Restent à faire :
> la migration des jeux et le formulaire du CMS fabriqué à partir du schéma.

Ce document décrit comment un interactif construit sur ce template **déclare tout ce qui est
modifiable sans toucher au programme** : textes, images, sons, vidéos, sous-titres, couleurs et
polices. Il complète [contenu.md](contenu.md), qui explique comment le pack arrive sur la borne et
comment les langues se choisissent.

## En bref

1. Chaque chose modifiable est un **emplacement** : un nom, un type, des contraintes, un libellé.
2. Le programme liste ses emplacements dans **`content.schema.json`**, écrit à la main, à la racine
   du projet.
3. Le pack contient un **`content.json`** rangé par emplacement, plus les fichiers de médias.
4. Le même schéma sert au **jeu** (lecture, `--validate`), à la **release** (le schéma est joint) et
   au **CMS** (il en fabrique le formulaire de saisie).
5. La **charte graphique** (couleurs, polices) est commune à tous les jeux : le template la fournit,
   chaque jeu déclare les rôles qu'il utilise.
6. **Le texte est éditable par défaut.** Le jeu écrit ses textes lui-même (emplacements
   `texte`) : une thématique sans graphiste se fait entièrement dans le CMS. Là où le jeu le
   prévoit, un graphiste peut dessiner le texte dans l'image (une image par langue, ou une image
   en plusieurs langues) : voir « Le texte dessiné dans une image ». Les mots de l'interface
   (« Commencer », « Rejouer ») passent eux aussi par le pack : groupe réservé `interface`.

```mermaid
flowchart LR
    S["content.schema.json<br/>(dans le projet)"] --> J["Jeu<br/>lecture + --validate"]
    S --> R["Release<br/>schéma joint"]
    R --> C["CMS<br/>formulaire de saisie"]
    C --> P["Pack<br/>manifest.json + content.json + médias"]
    P --> J
```

## Vocabulaire

| Terme | Sens |
|---|---|
| **Programme** | Le jeu exporté (release GitHub). Il change rarement. |
| **Pack** | Le dossier de contenu (voir [contenu.md](contenu.md)). Il change à chaque thématique. |
| **Emplacement** | Une chose modifiable du jeu : « l'écran d'accueil », « les questions », « le son de victoire ». |
| **Schéma** | La liste des emplacements d'un programme, dans `content.schema.json`. |
| **Valeur** | Ce que le pack met dans un emplacement : un texte, un chemin de fichier, une liste… |

## Le fichier `content.schema.json`

Il est à la racine du projet Godot, écrit à la main et versionné avec le code. Exemple court
(tornados) :

```json
{
	"schema": 1,
	"programme": "tornados",
	"version_contenu": 1,
	"charte": {
		"couleurs": ["fond", "texte", "principale", "succes", "erreur"],
		"polices": ["texte"]
	},
	"emplacements": [
		{
			"id": "questions",
			"type": "liste",
			"libelle": "Questions",
			"aide": "Une question par case de la roue.",
			"min": 1,
			"max": 12,
			"champs": [
				{ "id": "question", "type": "texte", "libelle": "Question", "traduit": true, "max": 140 },
				{
					"id": "reponse",
					"type": "choix",
					"libelle": "Bonne réponse",
					"options": [
						{ "valeur": "fille", "libelle": "Fille" },
						{ "valeur": "garcon", "libelle": "Garçon" },
						{ "valeur": "les_deux", "libelle": "Les deux" }
					]
				}
			]
		}
	]
}
```

### Clés de premier niveau

| Clé | Obligatoire | Rôle |
|---|---|---|
| `schema` | oui | Version de **ce format** de schéma. Aujourd'hui `1`. |
| `programme` | oui | Nom du programme, le même que son dossier sur les bornes (`/opt/apps/<programme>`) : `tornados`, `memory-poker`… |
| `version_contenu` | oui | Version du **contenu attendu** par ce programme (entier). Voir « Compatibilité ». |
| `jeu` | non | Description du jeu, en lecture seule, pour qui rédige ou génère un contenu. Voir « Décrire le jeu à qui remplit le contenu ». |
| `charte` | non | Rôles de la charte graphique que le jeu utilise. Voir « La charte graphique ». |
| `emplacements` | oui | La liste des emplacements, dans l'ordre où le CMS les présente. |

### Clés communes à tous les emplacements

| Clé | Obligatoire | Rôle |
|---|---|---|
| `id` | oui | Nom de l'emplacement : minuscules, chiffres et `_`, unique parmi ses voisins. C'est la clé dans `content.json`. |
| `type` | oui | Voir le tableau des types. |
| `libelle` | oui | Nom affiché dans le CMS, en français, pour une personne qui n'est pas développeuse. |
| `aide` | non | Une phrase d'aide sous le champ dans le CMS. |
| `consignes` | non | Ce qu'il faut savoir pour bien remplir l'emplacement : ton, longueur visée, pièges. S'adresse à qui rédige ou génère le contenu. Le jeu ne la lit pas. |
| `exemple` | non | Une valeur réelle, du type de l'emplacement (`texte`, `nombre`, `oui_non`, `choix`, `couleur`), écrite pour une seule langue. Vérifiée comme une valeur du pack. |
| `traduit` | non | `true` : une valeur par langue (`{ "fr": …, "en": … }`). Par défaut `false`. Possible pour `texte`, `image` (texte dessiné, une image par langue), `son` et `video` (une voix off par langue). |
| `optionnel` | non | `true` : le pack peut laisser l'emplacement vide, et le jeu doit s'en passer. Par défaut, tout est obligatoire. |

Il n'y a pas de valeur par défaut dans le schéma : **la valeur par défaut, c'est le pack intégré**
(`res://content/`), qui doit toujours être complet et valide.

### Ce qui n'est pas dans le schéma : les règles du jeu

Le schéma ne déclare que le **contenu** : ce qui change d'une thématique à l'autre (textes,
images, sons, vidéos, charte). Les **règles** (durée d'une partie, nombre de cartes, erreurs
permises, chronomètre…) restent dans le jeu, réglées par le développeur, et n'apparaissent pas dans
le CMS. La médiation ne peut donc pas rendre un jeu injouable depuis le CMS.

## Décrire le jeu à qui remplit le contenu

Le schéma dit **quoi** saisir ; le bloc `jeu` dit **pour quoi faire**, afin qu'une personne ou un
générateur remplisse les emplacements en comprenant le jeu. Il est en lecture seule : il décrit les
règles, il ne les règle pas (voir plus haut).

| Clé | Obligatoire | Rôle |
|---|---|---|
| `principe` | oui | Ce qu'est le jeu et comment on y joue, en quelques phrases. |
| `public` | non | À qui il s'adresse. |
| `ton` | non | Le ton des textes. |
| `regles` | non | Les règles utiles à qui rédige, une phrase chacune (ce que rapporte un indice, combien de cartes dans une partie…). |
| `contenu` | non | Ce que doit contenir une thématique complète, et comment le répartir. |

Les chiffres cités ici sont recopiés du code : quand une règle change dans le jeu, il faut mettre
le texte à jour.

## Les types

| Type | Valeur dans `content.json` | Contraintes possibles |
|---|---|---|
| `texte` | une chaîne | `min`, `max` (nombre de caractères), `lignes` (nombre de lignes au plus), `reference` (voir « Référence à une autre liste ») |
| `nombre` | un nombre | `min`, `max`, `entier` (`true` : sans décimale), `unite` (affichée dans le CMS : `"s"`, `"px"`) |
| `oui_non` | `true` ou `false` | aucune |
| `choix` | une des `valeur` des options | `options` : `[{ "valeur": …, "libelle": … }]` (obligatoire) |
| `couleur` | `"#RRGGBB"` ou `"#RRGGBBAA"` | aucune |
| `image` | un chemin de fichier | `formats`, `taille` (exacte, `[largeur, hauteur]`), `taille_min`, `taille_max`, `ratio` (`[16, 9]`) |
| `son` | un chemin, ou un objet avec sous-titres | `formats`, `duree_max` (secondes), `sous_titres` |
| `video` | un chemin, ou un objet avec sous-titres | `formats`, `taille_max`, `duree_max`, `sous_titres` |
| `police` | un chemin de fichier | `formats` |
| `groupe` | un objet `{ <id du champ>: valeur, … }` | `champs` (obligatoire) |
| `liste` | un tableau d'objets | `champs` (obligatoire), `min`, `max`, `fixes`, `cible` (nombre d'éléments visé) |

**`oui_non` : à utiliser seulement pour montrer ou cacher un élément de contenu selon la
thématique** (les crédits sous les images, un logo partenaire…). Une règle du jeu n'en est pas un
(voir plus haut). Trois usages à éviter :
- pour dire si un média existe : rendre le média `optionnel` (vide = absent) ;
- pour une alternative (« facile / difficile ») : utiliser un `choix`, qu'on pourra compléter ;
- pour un réglage propre à une borne (son, mode démo) : il ne change pas avec la thématique, il
  n'a rien à faire dans le pack.

**Formats acceptés** (et valeur de `formats` par défaut) :

| Type | Formats | Remarque |
|---|---|---|
| `image` | `png`, `jpg`, `webp` | |
| `son` | `ogg`, `mp3`, `wav` | |
| `video` | `ogv` | Godot ne lit en natif que l'**Ogg Theora**, décodé par le processeur : sur un Raspberry Pi, viser 720p au plus. |
| `police` | `ttf`, `otf`, `woff`, `woff2` | Seulement des polices dont la licence permet de diffuser le fichier (OFL, par exemple). |
| sous-titres | `vtt` | WebVTT, un fichier par langue. |

### Les chemins de fichiers

- Relatifs au dossier du pack, avec des `/` : `cartes/poumon.png`.
- Jamais de chemin absolu ni de `..`.
- Le jeu ne dépend jamais des noms de fichiers, seulement de `content.json`.
- Le CMS nomme chaque fichier d'après le chemin de son emplacement, plus la langue s'il est
  traduit : `cartes/poumon/image.png`, `sons/voix_fr.ogg`. Un pack fait à la main
  (le pack intégré, par exemple) peut ranger ses fichiers autrement.

### Sous-titres d'un son ou d'une vidéo

Avec `"sous_titres": true`, la valeur devient un objet. Les sous-titres sont toujours traduits :

```json
"intro": {
	"fichier": "videos/intro.ogv",
	"sous_titres": { "fr": "videos/intro_fr.vtt", "en": "videos/intro_en.vtt" }
}
```

Avec `"traduit": true` en plus (une voix off par langue, par exemple), `fichier` est lui aussi une
valeur traduite : `{ "fr": "sons/voix_fr.ogg", "en": "sons/voix_en.ogg" }`.

**Dans le jeu**, un nœud `Subtitles` (un `Label`, à placer et habiller comme les autres textes)
affiche les sous-titres : on lui donne le lecteur (`VideoStreamPlayer` ou `AudioStreamPlayer`)
et l'emplacement. Il suit la position de lecture et relit le fichier quand la langue change.
Du WebVTT, il garde les temps et le texte ; les balises (`<i>`, `<v Nom>`…) et les réglages de
position sont ignorés. Un fichier SRT est refusé : le CMS le convertit en WebVTT à l'import.

### Groupes

Un **groupe** range plusieurs champs sous un même nom, sans répétition. Exemple :

```json
{
	"id": "ecrans",
	"type": "groupe",
	"libelle": "Écrans",
	"champs": [
		{ "id": "accueil", "type": "image", "libelle": "Accueil", "taille": [3440, 1440] },
		{ "id": "titre", "type": "texte", "libelle": "Titre", "traduit": true, "max": 40 }
	]
}
```

Valeur : `"ecrans": { "accueil": "ecrans/accueil.png", "titre": { "fr": "…", "en": "…" } }`.

### Listes

Une **liste** répète les mêmes champs. Sa valeur est un tableau d'objets, dans l'ordre d'affichage.

**Liste à éléments fixes.** Quand les éléments sont liés au matériel (un par bouton, par exemple),
`fixes` impose leur nombre, leur ordre et leur identifiant. Le CMS ne permet ni d'en ajouter ni
d'en retirer. Chaque élément du pack porte alors son `id` :

```json
{
	"id": "cartes",
	"type": "liste",
	"libelle": "Cartes",
	"aide": "Une carte par bouton : on change son nom et son image, pas le bouton.",
	"fixes": [
		{ "id": "poumon", "libelle": "Bouton « Poumon »" },
		{ "id": "coeur", "libelle": "Bouton « Cœur »" }
	],
	"champs": [
		{ "id": "nom", "type": "texte", "libelle": "Nom", "traduit": true, "max": 30 },
		{ "id": "image", "type": "image", "libelle": "Image", "taille": [1394, 2039] }
	]
}
```

Valeur : `"cartes": [ { "id": "poumon", "nom": { "fr": "Poumon", "en": "Lung" }, "image": "cartes/poumon.png" }, … ]`.

**Nombre visé.** `cible` dit combien d'éléments on attend d'une thématique complète (« 100 cartes »),
alors que `min` et `max` sont les bornes que le jeu accepte. Elle doit rester entre les deux, et
n'a pas de sens avec `fixes`. Elle ne sert qu'à celui qui remplit la liste : le jeu ne la vérifie pas.

Une liste peut contenir des groupes, et une liste peut être imbriquée dans une autre (les images
d'un thème de professeur démoniak, par exemple). Il n'y a pas de limite de profondeur, mais au-delà
de deux niveaux, le formulaire du CMS devient difficile à lire.

### Référence à une autre liste

Un champ `texte` peut n'accepter que les valeurs d'un champ d'une liste de premier niveau, avec
`"reference": "<liste>.<champ>"` : par exemple `"reference": "categories.code"` sur la famille d'une
carte. Le champ visé doit être un `texte` non traduit. Le jeu signale (sans bloquer) une valeur qui
ne figure pas dans la liste ; le CMS pourra en faire un menu.

## La charte graphique

Elle habille toute l'exposition : le CMS la saisit **une fois par thématique** et la copie dans
chaque pack. Le template fournit les rôles, et chaque jeu déclare ceux qu'il utilise (clé `charte`
du schéma).

| Rôle | Type | Usage |
|---|---|---|
| `couleurs.fond` | couleur | Fond des écrans |
| `couleurs.texte` | couleur | Texte courant |
| `couleurs.principale` | couleur | Éléments mis en avant (boutons, bandeaux) |
| `couleurs.secondaire` | couleur | Éléments d'accompagnement |
| `couleurs.accent` | couleur | Détails, survols, animations |
| `couleurs.succes` | couleur | Bonne réponse, réussite |
| `couleurs.erreur` | couleur | Mauvaise réponse, échec |
| `polices.titres` | police | Titres |
| `polices.texte` | police | Texte courant |

Dans le pack, la charte est sous la clé réservée `charte` de `content.json` :

```json
"charte": {
	"couleurs": { "fond": "#08264A", "texte": "#FFFFFF", "principale": "#126296" },
	"polices": { "titres": "polices/titres.ttf", "texte": "polices/texte.otf" }
}
```

- Si le jeu déclare `polices.texte` ou `couleurs.texte`, le template les pose sur le **thème
  Godot par défaut** : tout `Label`, `Button` ou `RichTextLabel` sans police ni couleur imposée
  les prend, où qu'il soit dans l'arbre. Un thème du projet ou d'un nœud reste prioritaire.
- Le jeu lit les autres rôles en donnant sa propre valeur en repli :
  `Charte.couleur("succes", Color.GREEN)`, `Charte.police("titres", ma_police)`.
- Lire un rôle que le schéma ne déclare pas est une erreur signalée (et renvoie le repli).
- **Un rôle absent du pack n'est pas une erreur** : le jeu garde sa valeur d'origine. La charte est
  un habillage, pas un contenu obligatoire.
- La charte s'applique au texte écrit par le jeu, pas au texte dessiné dans une image.

## Le texte dessiné dans une image

Par défaut, le jeu écrit tous ses textes : c'est ce qui permet de faire une thématique sans
graphiste et de la traduire dans le CMS. Quand un graphiste dessine le texte (un titre lettré, un
nom placé le long d'une illustration), le jeu peut le prévoir, sous deux formes.

**Une image par langue** : un emplacement `image` avec `"traduit": true`, comme une voix off.

```json
"titre": { "fr": "ecrans/titre_fr.png", "en": "ecrans/titre_en.png" }
```

Une langue sans image prend celle de la langue par défaut (erreur signalée, comme une traduction
manquante). Ajouter une langue à l'expo, c'est ajouter une image. `Content.image()` rend l'image
de la langue active : la relire quand la langue change.

**Une image en plusieurs langues** (« CŒUR / HEART » sur une carte) : un emplacement `image`
ordinaire, non traduit. Elle ne vaut que pour les langues qu'elle contient : passer d'une expo
fr/en à fr/de demande une autre image. Le jeu n'en sait rien ; c'est le CMS qui le vérifie (on y
indique les langues écrites dans chaque image, et il refuse de publier une thématique dont une
langue manque à une image). À réserver aux jeux qui montrent les langues en même temps ; sinon,
une image par langue coûte moins cher à faire évoluer.

**Ne pas écrire par-dessus.** Pour que le jeu n'ajoute pas son propre texte au texte dessiné, il
déclare un `oui_non` `texte_dans_image` (« Le texte est dans l'image ») à côté des images
concernées. Coché, le jeu n'écrit pas les textes correspondants. Ces textes sont déclarés
`optionnel` ; si la case n'est pas cochée et qu'un texte manque, le jeu le signale avec
`Content.report_error()`.

```json
{ "id": "carte", "type": "groupe", "libelle": "Carte", "champs": [
	{ "id": "image", "type": "image", "libelle": "Illustration", "traduit": true },
	{ "id": "texte_dans_image", "type": "oui_non", "libelle": "Le nom est dessiné dans l'image" },
	{ "id": "nom", "type": "texte", "libelle": "Nom", "traduit": true, "optionnel": true, "max": 18 }
] }
```

C'est chaque jeu qui choisit où il offre ce choix ; ailleurs, le texte reste écrit par le jeu.

## Les textes de l'interface

Les mots de l'interface (« Commencer », « Rejouer », « Choisis ta langue »…) sont du contenu
comme les autres : la médiation peut les changer et les traduire dans le CMS, et une thématique
peut ajouter une langue sans nouvelle version du programme. Chaque jeu les déclare dans le groupe
réservé **`interface`**, au premier niveau :

```json
{
	"id": "interface",
	"type": "groupe",
	"libelle": "Textes de l'interface",
	"champs": [
		{ "id": "commencer", "type": "texte", "libelle": "Bouton « Commencer »", "traduit": true, "max": 20 },
		{ "id": "rejouer", "type": "texte", "libelle": "Bouton « Rejouer »", "traduit": true, "max": 20 }
	]
}
```

- Le groupe `interface` ne contient que des `texte` traduits (le schéma refuse le reste).
- **Le template verse ces textes dans le système de traduction de Godot**, l'identifiant servant
  de clé : un `Label` dont le texte est `commencer` se traduit tout seul, et `tr("rejouer")`
  marche en code. Le développeur garde ses habitudes ; seule l'origine des mots change.
- Les valeurs par défaut sont dans le pack intégré, comme pour tout le contenu.
- `localization/translations.csv` ne garde que le nom de chaque langue (`LANGUAGE_NAME` :
  « Français », « Nederlands »), qui ne change pas d'une thématique à l'autre.
- `ui.csv` n'existe plus pour un programme qui a un schéma : s'il est présent dans le pack, il est
  ignoré et signalé. Il reste lu pour un programme sans schéma, le temps de la migration.
- Pas de dictionnaire commun aux jeux : « Rejouer » se saisit dans chaque jeu.

## Le pack

```
<pack>/
  manifest.json     id, version, langues (voir contenu.md) + programme et version_contenu
  content.json      une clé par emplacement, plus la clé réservée « charte »
  …                 les fichiers de médias, rangés librement
```

`manifest.json` gagne deux clés :

```json
{
	"id": "oceans",
	"version": "1.0.0",
	"locales": ["fr", "en"],
	"default_locale": "fr",
	"programme": "memory-poker",
	"version_contenu": 1
}
```

Le nom `content.json` est réservé au contenu décrit par le schéma. Un jeu n'invente plus son propre
fichier (`questions.json`, `themes.json`…).

## Compatibilité

`version_contenu` dit quelle forme de contenu un programme attend.

- **Ajouter un emplacement optionnel**, assouplir une contrainte, changer un libellé : la version
  ne change pas. Un ancien pack reste valide.
- **Ajouter `jeu`, `consignes`, `exemple`, `reference` ou `cible`** : la version ne change pas,
  ces clés ne changent pas la forme du contenu. Un template qui ne les connaît pas refuse le
  schéma (« clé inconnue ») : un jeu qui les utilise demande ce template ou un plus récent. Le
  CMS les ignore tant qu'il ne les lit pas.
- **Retirer ou renommer un emplacement**, changer son type, ajouter un emplacement obligatoire,
  durcir une contrainte : on incrémente `version_contenu`.

Au chargement, si `version_contenu` du pack diffère de celle du programme, le pack est **sauté et
signalé**, et le programme se replie sur son pack intégré (comme pour un pack invalide, voir
[contenu.md](contenu.md)). Une borne n'affiche donc jamais un contenu à moitié compris.

## Ce que fait le template

| Fonction | Rôle |
|---|---|
| `Content.text("titre")` | Texte d'un emplacement, dans la langue courante. |
| `Content.number`, `Content.flag`, `Content.choice` | Valeurs simples (`choice` renvoie la `valeur` de l'option). |
| `Content.color("teinte", repli)` | `Color` ; `repli` (blanc par défaut) si l'emplacement est vide. |
| `Content.image("ecrans.accueil")` | `Texture2D` (mis en cache). |
| `Content.sound("sons.succes")` | `AudioStream`. |
| `Content.video("intro")` | `VideoStream`. Les sous-titres se jouent avec le nœud `Subtitles` du template. |
| `Content.subtitles("intro")` | Chemin du fichier WebVTT dans la langue courante, vide s'il n'y en a pas. |
| `Content.font("…")` | `FontFile`. |
| `Content.has("intro")` | Vrai si l'emplacement est rempli (utile pour un emplacement optionnel). |
| `Content.list("questions")` | Tableau de `ContentItem` ; chaque élément se lit avec les mêmes fonctions (`item.text("question")`), et `item.id` donne son identifiant dans une liste à éléments fixes. |
| `Charte.couleur(role)`, `Charte.police(role)` | Charte graphique, avec repli sur la valeur du jeu. |

```gdscript
%Titre.text = Content.text("titre")
%Fond.texture = Content.image("ecrans.accueil")
for carte: ContentItem in Content.list("cartes"):
	_cartes[carte.id].texture = carte.image("image")
```

Une valeur traduite est donnée dans la langue active : la relire quand la langue change
(`NOTIFICATION_TRANSLATION_CHANGED`), comme un texte construit avec `tr()`.

- Un emplacement s'adresse par son chemin, avec des points : `ecrans.accueil`.
- **Lire un emplacement qui n'est pas dans le schéma est une erreur signalée** (overlay F12,
  journal, `--validate`) : le schéma reste la liste complète de ce qui est modifiable.
- Un média absent ou illisible renvoie `null` et une erreur signalée, **jamais un plantage**.

**Options de la ligne de commande :**

| Option | Rôle |
|---|---|
| `--schema` | Affiche le schéma du programme et quitte. |
| `--validate` | Charge le pack, le vérifie contre le schéma, affiche les erreurs et quitte (code 1 en cas d'erreur). |

`--validate` vérifie de façon générique, sans code propre au jeu :
- chaque emplacement obligatoire est rempli, dans chaque langue du pack s'il est traduit ;
- les types, `min`, `max` et `options` sont respectés ;
- chaque fichier existe, a un format accepté, et les bonnes dimensions ou durées ;
- les `fixes` d'une liste sont tous présents, dans l'ordre, sans doublon ;
- `programme` et `version_contenu` du manifeste correspondent au programme.

**Erreurs bloquantes et erreurs signalées.** Le même contrôle tourne à chaque chargement d'un
pack, sur la borne aussi :

| Sorte | Exemples | Effet |
|---|---|---|
| Bloquante | autre `programme` ou `version_contenu`, `content.json` absent, valeur obligatoire absente, mauvais type, option inconnue, couleur mal écrite, chemin hors du pack, format refusé, fichier introuvable, nombre d'éléments d'une liste, `fixes` dans le désordre | Le pack est **sauté** : le programme passe au dossier suivant, jusqu'au pack intégré. |
| Signalée | traduction manquante (le jeu prend la langue par défaut), texte trop long, nombre hors limites, emplacement inconnu du schéma, défaut de la charte (le rôle garde la valeur du jeu), médias non conformes | Le pack est **utilisé** ; l'erreur s'affiche dans l'overlay F12 et `--validate`. |

Une seule traduction manquante ne fait donc jamais tomber toute une thématique sur le pack
intégré. Le pack intégré, dernier recours, est utilisé même avec des erreurs bloquantes.

Les contrôles qui ouvrent les médias (dimensions d'une image, durée d'un son, police lisible,
en-tête `WEBVTT`) coûtent du temps : ils ne tournent qu'avec `--validate` (et à la publication
dans le CMS). La taille et la durée d'une vidéo ne sont pas vérifiées : Godot ne les donne pas
sans la lire.

## Ce que fait la release

Le workflow de release joint le schéma à côté des archives : `<programme>-<version>-schema.json`,
et le pack intégré (`content/`, sans les fichiers `.import`) : `<programme>-<version>-contenu.zip`.
Le CMS s'en sert pour préremplir une thématique avec le contenu d'origine du jeu. git-mirror ne
garde que les archives des programmes et ignore ces deux fichiers. La CI refuse une release dont
le pack intégré ne passe pas `--validate`.

## Ce que fait le CMS

> Pas encore fait : le CMS du prototype a aujourd'hui une mécanique écrite à la main par jeu.

Il lit le schéma de chaque interactif de l'expo **directement dans la release GitHub du jeu**
(fichier `<programme>-<version>-schema.json`), avec un jeton fine-grained en lecture seule
(Contents : read-only) sur les dépôts de jeux. Ce jeton reste dans la configuration du CMS, jamais
dans git. Le CMS fabrique ensuite l'onglet de l'interactif dans la fiche d'une thématique, sans code
écrit à la main :

| Type du schéma | Champ du CMS |
|---|---|
| `texte` | texte (une ligne) ou zone de texte (`lignes` > 1) |
| `nombre`, `oui_non`, `choix`, `couleur` | nombre, case à cocher, boutons radio, sélecteur de couleur |
| `image`, `son`, `video`, `police` | média de la médiathèque, filtré par format |
| sous-titres | un fichier `.vtt` par langue de la thématique |
| `groupe` | groupe de champs |
| `liste` | liste d'éléments ; liste à éléments fixes : autant de groupes que de `fixes` |

`libelle` et `aide` deviennent le nom et l'aide du champ. Les contraintes servent aux contrôles
de la publication, qui sont les mêmes que ceux de `--validate`.

## Exemple complet (memory poker)

```json
{
	"schema": 1,
	"programme": "memory-poker",
	"version_contenu": 1,
	"charte": { "couleurs": ["texte"], "polices": ["titres"] },
	"emplacements": [
		{
			"id": "cartes", "type": "liste", "libelle": "Cartes",
			"aide": "Une carte par bouton : on change son nom et son image, pas le bouton.",
			"fixes": [
				{ "id": "poumon", "libelle": "Bouton « Poumon »" },
				{ "id": "coeur", "libelle": "Bouton « Cœur »" },
				{ "id": "oeil", "libelle": "Bouton « Œil »" },
				{ "id": "foie", "libelle": "Bouton « Foie »" },
				{ "id": "rein", "libelle": "Bouton « Rein »" }
			],
			"champs": [
				{ "id": "nom", "type": "texte", "libelle": "Nom", "traduit": true, "max": 30 },
				{ "id": "image", "type": "image", "libelle": "Image", "taille": [1394, 2039] }
			]
		},
		{
			"id": "dos", "type": "groupe", "libelle": "Dos des cartes",
			"champs": [
				{ "id": "normal", "type": "image", "libelle": "Dos de carte", "taille": [1394, 2039] },
				{ "id": "valide", "type": "image", "libelle": "Dos de carte retrouvée", "taille": [1394, 2039] }
			]
		},
		{
			"id": "ecrans", "type": "groupe", "libelle": "Écrans",
			"champs": [
				{ "id": "accueil", "type": "image", "libelle": "Accueil", "taille": [3440, 1440] },
				{ "id": "tapis", "type": "image", "libelle": "Tapis de jeu", "taille": [3440, 1440] },
				{ "id": "instructions", "type": "image", "libelle": "Fond des instructions", "taille": [3440, 1440] },
				{ "id": "victoire", "type": "image", "libelle": "Fond de la victoire", "taille": [3440, 1440] },
				{ "id": "game_over", "type": "image", "libelle": "Fond du game over", "taille": [3440, 1440] }
			]
		},
		{
			"id": "textes", "type": "groupe", "libelle": "Textes des écrans",
			"champs": [
				{ "id": "instructions", "type": "texte", "libelle": "Instructions", "traduit": true, "max": 400, "lignes": 8 },
				{ "id": "victoire", "type": "texte", "libelle": "Victoire", "traduit": true, "max": 60 },
				{ "id": "game_over", "type": "texte", "libelle": "Game over", "traduit": true, "max": 60 }
			]
		},
		{
			"id": "sons", "type": "groupe", "libelle": "Sons",
			"champs": [
				{ "id": "retourne", "type": "son", "libelle": "Carte retournée", "duree_max": 2 },
				{ "id": "succes", "type": "son", "libelle": "Bonne réponse", "duree_max": 3 },
				{ "id": "victoire", "type": "son", "libelle": "Victoire", "duree_max": 10 }
			]
		}
	]
}
```

(Liste des sons raccourcie : le vrai schéma en déclare sept.)

## Décisions (6 novembre 2026)

1. **Lecture du schéma par le CMS** : directement dans la release GitHub de chaque jeu, avec un
   jeton en lecture seule (voir « Ce que fait le CMS »).
2. **Règles du jeu** : hors du schéma et hors du CMS (voir « Ce qui n'est pas dans le schéma »).
3. **Noms des fichiers d'un pack fait par le CMS** : d'après le chemin de l'emplacement.
4. **Vocabulaire** : « emplacement » désigne une chose modifiable du jeu. Les dossiers où le
   programme cherche son pack s'appellent « dossiers de recherche » dans [contenu.md](contenu.md).
5. **Texte éditable par défaut, texte dessiné permis** (revue le 7 novembre) : le jeu écrit ses
   textes, sauf là où il offre `texte_dans_image`. Une image peut être traduite (une image par
   langue) ; une image en plusieurs langues est vérifiée par le CMS, pas par le jeu. Voir « Le
   texte dessiné dans une image ». La première version (aucun texte dans une image) faisait
   perdre le travail du graphiste sur les titres et les cartes de memory poker.
6. **Textes de l'interface** : eux aussi dans le pack, groupe réservé `interface`, versés dans la
   traduction de Godot. `ui.csv` disparaît pour un programme qui a un schéma.
