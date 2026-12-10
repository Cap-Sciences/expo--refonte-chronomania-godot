# Contenu externe et langues

Ce document explique comment un interactif construit sur ce template reçoit son contenu (textes, images, sons, vidéos) et choisit ses langues. Ce que contient le pack, emplacement par emplacement, est décrit dans [schema.md](schema.md). Il s'adresse aux développeurs, mais les sections « Le pack » et « Le profil de site » suffisent pour préparer un contenu.

## En bref

Le template ne sait pas ce que fait l'interactif : quiz, frise, carte… Il fixe **comment** le contenu arrive, **comment** il se traduit, et **comment** le programme déclare ce qui est modifiable.

1. **Le contenu vit hors du programme**, dans un dossier appelé *pack*. Le programme déclare ce qu'il y attend dans `content.schema.json` ([schema.md](schema.md)) ; le template vérifie chaque pack contre cette déclaration.
2. **Une valeur traduite s'écrit `{ "fr": …, "en": … }`**, pour un texte comme pour un chemin d'image ou de son.
3. **Le lieu choisit les langues** grâce au *profil de site*. Le programme et le pack se contentent de les fournir.
4. **Le contenu peut changer sans redémarrer**, et seulement quand personne n'est devant la borne.
5. **Un problème de contenu se voit** (overlay F12, journal, `--validate`), **mais ne casse rien**.

## Les trois éléments d'une borne

```mermaid
flowchart LR
    P["Programme<br/>(release GitHub)<br/>change rarement"] --> B
    C["Pack de contenu<br/>(dossier content/)<br/>change à chaque thématique"] --> B
    S["Profil de site<br/>(site.json)<br/>change à chaque lieu"] --> B
    B["Borne"]
```

Le même programme et le même pack peuvent tourner en anglais et espagnol à Boston, puis en néerlandais et français à Bruxelles : seul `site.json` change.

## Le pack

Un pack est un dossier. Le template n'impose que **deux choses** :

**1. Un fichier `manifest.json`** à la racine :

```json
{
	"id": "oceans",
	"version": "1.4.0",
	"locales": ["fr", "en", "nl"],
	"default_locale": "fr",
	"programme": "memory-poker",
	"version_contenu": 1
}
```

| Clé | Rôle |
|---|---|
| `id` | Identifie le contenu (la thématique). |
| `version` | **À changer à chaque publication** : c'est elle qui déclenche le rechargement sur la borne. |
| `locales` | Toutes les langues dans lesquelles le pack est traduit. |
| `default_locale` | Langue utilisée en dernier recours si une traduction manque. |
| `programme`, `version_contenu` | Le programme et la forme de contenu visés. Obligatoires si le programme a un schéma : un pack d'un autre programme ou d'une autre version est sauté. |

**2. Un fichier `content.json`**, rangé par emplacement du schéma, et les médias qu'il cite :

```json
{
	"titre": { "fr": "Bienvenue", "en": "Welcome", "nl": "Welkom" },
	"fond": "images/fond.png",
	"reperes": [
		{ "annee": 1923, "texte": { "fr": "Ouverture du musée", "en": "The museum opens", "nl": "Het museum gaat open" } }
	],
	"charte": { "couleurs": { "fond": "#08264A", "texte": "#FFFFFF" } }
}
```

Une valeur traduite s'écrit `{ "fr": …, "en": … }` ; `annee` ne dépend pas de la langue. La clé `charte` porte la charte graphique de la thématique. Les types, contraintes et formats sont dans [schema.md](schema.md).

**Les textes de l'interface** (« Commencer », « Rejouer ») sont dans `content.json` eux aussi, sous le groupe réservé `interface` : la thématique les change et les traduit comme le reste, et peut ajouter une langue sans nouvelle version du programme. Voir [schema.md](schema.md#les-textes-de-linterface).

Pour un programme **sans** schéma, en attendant sa migration, un `ui.csv` dans le pack (au format de `localization/translations.csv`) ajoute ou remplace des textes d'interface. Avec un schéma, il est ignoré et signalé.

**Formats de médias** chargeables depuis un pack :
- images : png, jpg, webp ;
- sons : ogg, mp3, wav ;
- vidéos : ogv (Ogg Theora) ;
- polices : ttf, otf, woff, woff2 ;
- sous-titres : vtt (WebVTT).

Un exemple complet se trouve dans [`docs/exemple/`](exemple/) : un schéma (`content.schema.json`), un pack conforme et un profil de site.

## Le profil de site

`site.json`, facultatif, contient ce qui dépend du lieu :

```json
{
	"name": "Bruxelles",
	"locales": ["nl", "fr"],
	"default_locale": "nl",
	"idle_timeout": 120
}
```

Toutes les clés sont facultatives. Sans `site.json`, la config Godot (`config/app_config.tres`) s'applique telle quelle. Le profil ne la modifie pas : il la surcharge au démarrage.

Les codes de langue peuvent préciser une région (`fr_BE`, `nl_BE`, `en_US`). Le contenu peut rester écrit en `fr` : une valeur `fr` sert pour `fr_BE`.

## Quelles langues sont proposées ?

```mermaid
flowchart LR
    S["Langues du site<br/>(ou de la config)"] --> F{"présente<br/>dans le pack ?"}
    F -- oui --> L["proposée au visiteur"]
    F -- non --> E["retirée + erreur signalée"]
```

L'ordre est celui du site, et la langue par défaut est celle du site. À la mise en veille, la langue revient à cette langue par défaut.

**Résolution d'une valeur traduite** pour la langue active `fr_BE` :

1. `fr_BE` ;
2. `fr` ;
3. la langue par défaut du site, signalée comme erreur ;
4. la langue par défaut du pack, signalée comme erreur.

Les étapes 3 et 4 évitent un trou à l'écran, mais l'erreur apparaît dans l'overlay et dans le rapport `--validate`.

## Où le programme cherche le pack

Le premier pack **valide** l'emporte :

| Ordre | Dossier de recherche | Usage |
|---|---|---|
| 1 | `--content <dossier>` | Aperçu sur un poste, tests |
| 2 | variable d'environnement `CONTENT_PACK_DIR` | Borne : pack rangé **hors** du dossier du programme |
| 3 | `content/current/` à côté de l'exécutable | Borne (lien vers le pack en service) |
| 4 | `content/` à côté de l'exécutable | Borne, installation simple |
| 5 | `res://content/`, intégré au programme | Repli |

Les dossiers 3 et 4 ne sont cherchés que dans un export, pas depuis l'éditeur. Un pack présent mais invalide (manifeste mal formé ou, si le programme a un schéma, erreur bloquante : voir [schema.md](schema.md#ce-que-fait-le-template)) est sauté et signalé : l'overlay indique alors **REPLI**. Un dossier `--content` introuvable est une erreur. En revanche, un dossier `CONTENT_PACK_DIR` absent ne l'est pas : la borne n'a simplement pas encore reçu de pack.

**`CONTENT_PACK_DIR` est le dossier conseillé sur une borne** : le contenu vit à part du programme, donc installer ou remettre une autre version du programme ne le touche pas. Exemple de commande de kiosque :

```
env CONTENT_PACK_DIR=/var/lib/expolab/contenu/interactif/current /opt/apps/interactif/current/interactif.x86_64
```

`site.json` est cherché de la même façon : `--site <fichier>`, puis à côté de l'exécutable.

Disposition conseillée sur une borne (le programme et son contenu dans deux dossiers séparés) :

```
/opt/apps/interactif/current/interactif.arm64   # le programme
/var/lib/expolab/contenu/interactif/            # CONTENT_PACK_DIR = .../current
  current -> oceans-1.4.0                       # lien symbolique vers le pack en service
  oceans-1.4.0/
  oceans-1.3.2/                                 # version précédente, pour revenir en arrière
```

Changer de pack revient à déplacer le lien `current`. Revenir en arrière, c'est le remettre sur l'ancien dossier.

## Rechargement

```mermaid
sequenceDiagram
    participant R as Régie
    participant B as Borne
    R->>B: copie un nouveau pack, déplace current
    Note over B: un visiteur utilise la borne : rien ne change
    B->>B: mise en veille (idle_timeout), ou vérification pendant la veille
    B->>B: Content.reload() : nouvelle version ?
    alt pack valide
        B->>B: content_changed, retour à l'accueil
    else pack invalide
        B->>B: garde l'ancien pack, signale l'erreur
    end
```

- **Sur la borne** : le pack est revérifié à chaque mise en veille, puis toutes les `content_check_interval` secondes (10 par défaut) tant que la borne reste en veille. Il est rechargé si son `id`, sa `version` ou son dossier ont changé. Une borne que personne ne touche prend donc un nouveau pack en quelques secondes. Pendant une session, rien ne change : le pack est rechargé à la fin de la session.
- **En aperçu** (hors mode borne) : **F5** recharge le pack immédiatement et revient à l'accueil.
- **Un pack invalide ne remplace jamais un pack valide** déjà en service.

## Utiliser le contenu dans un projet

Le socle recharge la scène d'accueil après chaque changement de pack. Le plus simple est donc de **lire le contenu dans `_ready()`**, par emplacement :

```gdscript
extends Control


func _ready() -> void:
	%Fond.texture = Content.image("fond")
	_refresh()


func _notification(what: int) -> void:
	# Le visiteur change de langue : réafficher les valeurs traduites.
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh()


func _refresh() -> void:
	%Titre.text = Content.text("titre")
	for repere: ContentItem in Content.list("reperes"):
		print(repere.number("annee"), " ", repere.text("texte"))
```

Le label doit avoir `auto_translate_mode = Disabled`, sinon Godot chercherait le texte comme une clé de traduction. Toutes les fonctions de lecture (`text`, `image`, `sound`, `video`, `list`…) et la charte (`Charte.couleur`, `Charte.police`) sont décrites dans [schema.md](schema.md#ce-que-fait-le-template).

| Fonction | Rôle |
|---|---|
| `Content.has_file(chemin)` / `file_path(chemin)` | Tester ou obtenir le chemin d'un fichier du pack |
| `Content.report_error(message)` | Signaler un problème propre au projet |
| `Content.manifest`, `get_id()`, `get_version()` | Informations du pack |
| `Content.content_changed` | Signal émis après un rechargement |

**Vérifier son contenu.** Le template vérifie tout ce que le schéma décrit (types, longueurs, fichiers, listes…). Un projet ne signale que ce qu'un schéma ne peut pas dire, comme une cohérence entre deux valeurs :

```gdscript
if Content.list("questions").size() % 2 == 1:
	Content.report_error("questions : il en faut un nombre pair")
```

Ces erreurs apparaissent dans l'overlay F12 et dans le rapport `--validate`, comme celles du socle.

**Ancien accès libre.** Un projet sans schéma lit encore ses propres fichiers avec `Content.load_json(chemin)`, `load_texture`, `load_audio`, `load_font` et `Content.localize(valeur, contexte)`. Le CMS ne peut pas fabriquer de formulaire pour un tel projet : cet accès sera retiré une fois les jeux migrés.

**Pack intégré.** `res://content/` est le pack de repli du projet. Le template n'y met qu'un manifest. Un projet y place un contenu de démonstration complet, qui doit passer `--validate` : la release le vérifie.

## Diagnostic

**Overlay F12** : pack chargé (id, version, dossier, REPLI éventuel), profil de site, langues proposées et premières erreurs de contenu.

**Journal** : chaque erreur est aussi écrite dans le journal Godot (`user://logs/`).

**Validation sans affichage** :

```bash
./interactif.x86_64 --headless --validate --content /chemin/du/pack --site /chemin/site.json
```

La commande affiche le pack, le site, les langues retenues et les erreurs, puis quitte avec le code **0** si tout va bien, **1** sinon. Elle vérifie le pack contre le schéma, médias compris (dimensions, durées, polices, sous-titres). Les contrôles du projet sont inclus s'ils ont lieu au démarrage (autoload ou scène d'accueil).

`--schema` vérifie le schéma du programme et l'affiche.

## Options de ligne de commande

| Option | Effet |
|---|---|
| `--content <dossier>` | Utilise ce pack (prioritaire) |
| `--site <fichier>` | Utilise ce profil de site |
| `--locale <code>` | Force la langue par défaut (aperçu d'une langue) |
| `--validate` | Valide et quitte, sans mode borne |
| `--schema` | Vérifie le schéma de contenu, l'affiche et quitte |

Les chemins doivent être absolus. Depuis l'éditeur Godot, ces options se saisissent dans **Paramètres du projet → Editor → Run → Main Run Args**, par exemple :

```
--content C:/packs/oceans --site C:/packs/bruxelles.json
```

## Essayer

Avec l'exemple fourni, depuis la racine du dépôt : copier d'abord son schéma à la racine du projet (le template n'en a pas), puis lancer.

```bash
cp docs/exemple/content.schema.json .
godot --path . -- --content "$PWD/docs/exemple/pack" --site "$PWD/docs/exemple/site.json"
```

L'interactif démarre en néerlandais et propose nl et fr. F12 affiche le pack « exemple » et le site « Bruxelles ».

## Ce que le template ne fait pas (encore)

- Vérifier les empreintes des fichiers d'un pack : c'est le rôle du futur script de diffusion.
- Revenir automatiquement au pack précédent : le repli se fait sur le pack intégré.
- Fournir un export Windows pour l'aperçu sur un poste de bureau : seuls les exports Linux existent.

Le cahier des charges complet de l'expo blanche décrit l'objectif à plus long terme.
