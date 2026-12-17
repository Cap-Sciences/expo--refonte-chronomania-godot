# Chronomania

Jeu de classement pour table tactile, de 1 à 4 joueurs (6 selon la table) autour de la table. Chacun son tour, un
joueur pose sa carte sur la frise ; les autres votent « bien placée ? ». La valeur de la carte se
révèle, les points tombent, puis la photo ou la vidéo s'affiche. Le pack choisit le classement :
une frise chronologique (des événements du plus ancien au plus récent) ou une grandeur (des
longueurs, des vitesses, des volumes… du plus petit au plus grand).

Refonte en Godot de Chronomania v1.17 (Unity 5.6, 2017), sans Navinum ni Spinetix : le jeu tourne
hors ligne.

**Le jeu n'a pas de thèmes à lui** : son contenu vient de la thématique de l'exposition, saisie
dans le CMS, qui habille tous ses interactifs à la fois. Le pack intégré (`odyssee`, sur l'espace)
sert de démonstration et de repli.

| Où | Quoi |
|---|---|
| `content.schema.json` | Ce que la médiation peut changer : nom du jeu (facultatif), sous-titre et accroche de l'accueil, fond de la table, familles de cartes (nom, illustration), type de classement, cartes (valeur affichée, valeur de classement, élément, indice, difficulté, famille, photo ou vidéo), sons, textes de l'interface |
| `content/` | Pack intégré : démonstration et repli, sur l'espace |
| `scenes/main/` | Accueil : langue et difficulté |
| `scenes/jeu/` | La partie : `jeu.gd` (déroulé), `frise.gd`, `carte.gd`, `place_joueur.gd`, `tableau_scores.gd` |
| `scenes/jeu/regles.gd` | Règles du jeu (durées, nombre de cartes, points), reprises de l'ancien `config.conf` |
| `scenes/commun/` | Bouton multitouch, textes ajustés, couleurs de la charte, sons |
| `scenes/commun/style.gd` | Style graphique : panneaux, couleurs des joueurs, polices, pictogrammes ; tout est dessiné en code |
| `tools/illustrations/` | Sources SVG des illustrations du pack intégré et leur rendu en PNG |
| `tools/controler_schema.py` | Vérifie que la description du jeu dans le schéma suit les règles du code |

**Places autour de la table** : export `places_actives` de `scenes/jeu/jeu.tscn` (ordre : en bas à
droite, puis dans le sens inverse des aiguilles d'une montre). Par défaut (4 places), les places des petits
côtés sont fermées, comme l'ancien réglage `PlayerPositions : 101101`. Le pack peut ouvrir les six
places (emplacement `places`, 4 ou 6) ; il faut alors plus de cartes (13, 19 et 25 au lieu de 10, 17
et 22).

**Rejoindre en cours de partie** : une place libre garde son « + » pendant la partie. Le nouveau
joueur lit les règles, puis entre au début du tour suivant (jouer, voter), à zéro point. Plus d'arrivée
une fois la dernière carte piochée ni sur l'écran des scores. Règle dans le code, rien à régler dans le pack.

**Style** : panneaux sombres translucides, une couleur par joueur, police de titres moderne
(celle de la charte `polices.titres` si le pack en donne une, sinon Bahnschrift ou Segoe UI
sous Windows, sinon celle de Godot). La couleur d'accent est `couleurs.principale` de la
charte. Une carte est la même à l'endroit et à
l'envers : dessin de sa famille (ou de la carte) répété tête-bêche, nom, date et événement
des deux côtés, fond à la couleur de la famille. Le pack ne fournit que le fond de la table et les
illustrations : l'écran titre et le dos des cartes sont dessinés.

**Classement** : le jeu trie les cartes sur leur champ `valeur`, pas sur la valeur affichée ni sur
leur place dans la liste. Le champ `classement` du pack vaut `chronologie` (par défaut : la valeur
est une année, 1969, ou 1969.0721 pour préciser le 21 juillet) ou `grandeur` (la mesure telle
quelle, dans une unité commune à toutes les cartes). Deux cartes de même valeur se placent dans
n'importe quel ordre. Les deux bouts de la frise (`bout_gauche`, `bout_droit`) viennent du pack :
« Passé » et « Futur », ou « Plus petit » et « Plus grand ».

**Tactile** : chaque bouton et chaque carte suit son propre doigt (`BoutonTactile`), pour que
plusieurs joueurs puissent voter en même temps. L'émulation souris → tactile est activée pour
essayer le jeu à la souris ; l'émulation tactile → souris est coupée (sinon un doigt compterait
deux fois).

---

## Socle : template d'interactif d'exposition

Base de départ pour les interactifs d'exposition (bornes, écrans tactiles, dispositifs à boutons) sous **Godot 4.7**, en **GDScript**.

Ce template ne fournit pas une interface toute faite : il fournit une architecture solide pour ce qui revient dans chaque projet.

- **Contenu externe** : textes, images et sons sont lus dans un dossier (le *pack*) à côté du programme. Un nouveau contenu ne demande pas de nouvelle version.
- **Multilingue** : changement de langue à tout moment, retour à la langue par défaut quand le visiteur s'en va. Les langues proposées dépendent du lieu (*profil de site*).
- **Entrées unifiées** : boutons physiques, tactile et OSC déclenchent les mêmes actions.
- **Mode borne** : plein écran, curseur caché, fermeture bloquée, écran maintenu allumé.
- **Mise en veille** : retour automatique à l'accueil après inactivité.
- **Diagnostic sur site** : overlay caché qui affiche les entrées reçues.

Avant d'écrire un interactif, lire **[CONTRIBUTING.md](CONTRIBUTING.md)** : la philosophie du template (tout ce qui change d'une thématique à l'autre passe par le pack) et ce qu'il ne faut pas faire. Une IA suit **[AGENTS.md](AGENTS.md)** (lu aussi par Claude Code via `CLAUDE.md`).

## Démarrer un nouveau projet

1. Sur GitHub : **Use this template** (ou copier ce dossier sans `.git/`).
2. Ouvrir le dossier dans Godot 4.7.
3. Checklist :
   - [ ] **Projet → Paramètres du projet → Application → Config** : `Name` et `Version`.
   - [ ] Remplacer `icon.svg`.
   - [ ] Vérifier la résolution de l'écran cible dans **Affichage → Fenêtre** (1920×1080 par défaut, fenêtre 1280×720 dans l'éditeur).
   - [ ] Régler `config/app_config.tres` dans l'inspecteur : langues, veille, mode borne, OSC.
   - [ ] Déclarer tout ce qui est modifiable, textes d'interface compris, dans `content.schema.json` ([docs/schema.md](docs/schema.md)), et remplir le pack intégré `content/`.
   - [ ] Assigner les touches ou boutons du matériel aux actions (voir plus bas).
   - [ ] Construire l'interactif à partir de `scenes/main/main.tscn`, la scène de démarrage (vide).

## Architecture

```
autoloads/       # services globaux (voir tableau)
config/          # AppConfig (config de l'interactif) et SiteProfile (site.json)
core/            # socle du contenu : ContentSchema (schéma), PackChecker (vérifie un pack), ContentItem (lecture), Subtitles et WebVTT (sous-titres)
content/         # pack de contenu intégré, utilisé en repli
content.schema.json  # ce qui est modifiable par le pack (voir docs/schema.md), facultatif
localization/    # translations.csv : nom de chaque langue (+ .translation générés à l'import)
docs/            # documentation et exemple de pack (ignorés par Godot)
scenes/
  main/          # scène de démarrage, vide (aussi l'écran de retour après veille)
```

| Autoload | Rôle |
|---|---|
| `Events` | Bus de signaux global : `session_started`, `idle_timeout` |
| `App` | Config effective (`App.config`), profil de site (`App.site`), mode borne, veille, `App.go_home()`, `App.register_activity()` |
| `Content` | Pack de contenu, lu par emplacement : `text()`, `image()`, `list()`… (voir [docs/schema.md](docs/schema.md)), `report_error()` |
| `Charte` | Charte graphique de la thématique : `couleur(rôle, repli)`, `police(rôle, repli)` ; police et couleur du texte posées sur le thème par défaut |
| `Localization` | Langue active : `set_locale()`, `next_locale()`, `reset()`, `get_language_name()`, `get_locales()` |
| `OscInput` | Réception OSC (UDP) → actions d'input |
| `SceneManager` | `SceneManager.change_scene(path)` : fondu + chargement en arrière-plan |
| `DebugOverlay` | Overlay de diagnostic (F12) |

### Configuration : `config/app_config.tres`

Tous les réglages propres à un interactif sont regroupés dans cette ressource, éditable dans l'inspecteur. Le code y accède via `App.config`. On y règle :

- l'écran d'accueil (`home_scene`, par défaut `scenes/main/main.tscn`) ;
- les langues proposées et la langue par défaut ;
- le délai de veille ;
- le mode borne ;
- l'OSC.

Un **profil de site** (`site.json` à côté de l'exécutable, ou `--site`) peut surcharger au démarrage les langues, la langue par défaut et le délai de veille. `App.config` contient toujours les valeurs effectives.

Le mode borne s'applique dans les exports. Dans l'éditeur, il ne s'applique que si `kiosk_in_editor` est coché, pour ne pas gêner le développement.

### Contenu

Le contenu propre à l'interactif (textes, images, sons, vidéos) ne fait pas partie du programme. Il est lu dans un dossier, le **pack**. Le programme déclare tout ce qui est modifiable dans `content.schema.json` ([docs/schema.md](docs/schema.md)), et le lit par emplacement :

```gdscript
%Titre.text = Content.text("titre")
%Fond.texture = Content.image("ecrans.table")
```

L'ancien accès libre (`Content.load_json`, `Content.localize`) marche encore pour les projets sans schéma ; il sera retiré une fois les jeux migrés.

Le pack est rechargé quand sa version change, seulement quand personne n'est devant la borne : à la mise en veille, puis toutes les `content_check_interval` secondes pendant la veille (F5 hors mode borne). Tout est expliqué dans **[docs/contenu.md](docs/contenu.md)**, avec un exemple dans `docs/exemple/`.

### Langues

- **Langues proposées** : celles de `App.config.locales` (ou du profil de site) qui existent aussi dans le pack. `Localization.get_locales()` donne la liste effective.
- **Tout texte affiché vient du pack.** Les textes d'interface (« Commencer », « Rejouer ») sont déclarés dans le groupe réservé `interface` du schéma ; le socle les verse dans la traduction de Godot. Les textes de contenu se lisent avec `Content.text()`. Voir [docs/schema.md](docs/schema.md#les-textes-de-linterface).
- `localization/translations.csv` ne garde que la clé `LANGUAGE_NAME`, le nom de chaque langue dans sa propre langue (« Français », « English »), lue par `Localization.get_language_name()`. Pour une langue absente du CSV, le socle connaît le nom des langues courantes (« Nederlands », « Deutsch »…). L'import du CSV doit rester **sans compression** (`compress=0`, dock Import).
- **Ajouter une langue** : rien à faire dans le programme. La thématique la traduit dans le CMS (le pack la déclare dans `locales`), puis le profil de site ou `App.config.locales` la propose.
- **Texte d'interface fixe** : mettre l'identifiant de l'emplacement (`commencer`) comme texte du Label ou du Button. Il se traduit automatiquement.
- **Texte construit en code** : `tr("score")`, à recalculer quand la langue change :

  ```gdscript
  func _notification(what: int) -> void:
  	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
  		%Score.text = tr("score") % score  # Label.auto_translate_mode = Disabled
  ```
- **Sons, vidéos ou images par langue** (voix off, titre dessiné) : un emplacement `son`, `video` ou `image` traduit dans le schéma. Par défaut, le jeu écrit lui-même ses textes ; un texte dessiné se prévoit avec `texte_dans_image` (voir [docs/schema.md](docs/schema.md#le-texte-dessiné-dans-une-image)).
- **Changer de langue** : l'action `language_next` passe à la langue suivante, partout. Pour un écran de choix, un bouton par langue suffit :

  ```gdscript
  for locale: String in Localization.get_locales():
  	var button := Button.new()
  	button.text = Localization.get_language_name(locale)
  	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
  	button.pressed.connect(Localization.set_locale.bind(locale))
  	$Languages.add_child(button)
  ```

  `Localization.locale_changed` permet de mettre en évidence la langue active.

### Entrées

Le code ne teste jamais une touche directement, seulement des **actions** :

| Action | Clavier | Manette |
|---|---|---|
| `validate` | Entrée, Espace | A |
| `back` | Retour arrière | B |
| `next` / `previous` | → / ← | Croix |
| `language_next` | L | Y |
| `debug_toggle` | F12 | |
| `content_reload` | F5 (hors mode borne) | |
| `app_quit` | Ctrl+Maj+Q | |

- **Boutons physiques** : les encodeurs USB se font passer pour un clavier ou une manette. Il suffit d'assigner leurs touches aux actions dans **Paramètres du projet → Contrôles**. Pour savoir quelle touche envoie un bouton, ouvrir l'overlay (F12) et appuyer dessus.
- **Tactile** : géré comme la souris (émulation activée par défaut), donc les `Button` fonctionnent directement.
- **OSC** : activer `osc_enabled` dans la config et associer chaque adresse à une action dans `osc_mappings`. Pour les messages qui ne correspondent pas à une action (valeurs de capteurs…), écouter `OscInput.message_received`.

### Mise en veille

Après `idle_timeout` secondes sans interaction :

1. `Events.idle_timeout` est émis ;
2. la langue revient à la langue par défaut ;
3. l'interactif retourne à l'accueil.

Pendant la veille, un nouveau pack de contenu est recherché toutes les `content_check_interval` secondes (10 par défaut, 0 pour désactiver) et appliqué aussitôt.

Le premier contact suivant émet `Events.session_started`. Pendant un contenu passif (une vidéo longue, par exemple), appeler `App.register_activity()` pour retarder la mise en veille.

## Conventions

- Typage statique partout : le warning `untyped_declaration` est activé.
- Nœuds référencés par nom unique (`%MonNoeud`) avec `@onready`.
- Signaux connectés dans le code.
- Fichiers et dossiers en `snake_case`, classes en `PascalCase`.
- Committer les fichiers `.import`, `.uid` et `.translation`, jamais le dossier `.godot/`.
- Les logs sont écrits automatiquement dans `user://logs/` (sous Windows : `%APPDATA%\Godot\app_userdata\<nom>\logs`).

## Builds et releases

Le workflow `.github/workflows/release.yml` exporte l'interactif pour **Linux x86_64** et **Linux arm64** (presets dans `export_presets.cfg`). Chaque build est un exécutable unique : le contenu (PCK) est intégré au binaire.

**Publier une version :**

```bash
git tag v1.0.0
git push origin v1.0.0
```

Le workflow enchaîne alors cinq étapes :

1. il lance le lint ;
2. il écrit la version du tag (`1.0.0`) dans `config/version` ;
3. il importe le projet, et échoue en cas d'erreur de script ;
4. il lance `--validate` sur le pack intégré (schéma de contenu compris), et échoue à la moindre erreur : ce pack est le repli de chaque borne ;
5. il exporte les deux architectures et publie une release GitHub contenant `<dépôt>-1.0.0-linux-x86_64.tar.gz` et `<dépôt>-1.0.0-linux-arm64.tar.gz`, plus `<programme>-1.0.0-schema.json` si le projet a un `content.schema.json` (le CMS y lit ce qui est modifiable ; git-mirror l'ignore).

Un tag avec un suffixe (`v1.0.0-rc1`) est publié en pré-release. Un tag mal formé (`v.1.0.0`, `1.0.0`) fait échouer le workflow avant l'export.

**Depuis l'interface GitHub** : **Releases → Draft a new release**, nouveau tag `v1.0.0`, titre et notes rédigés à la main, puis **Publish release**. Le workflow se lance et ajoute les deux archives à cette release environ une minute plus tard. Son titre, ses notes et son statut (pré-release ou non) sont conservés.

**Build sans release** : onglet **Actions → Release → Run workflow**. Les archives sont alors disponibles dans les artefacts du run.

**Sur la borne** :

```bash
tar -xzf <archive>.tar.gz
./<dépôt>-1.0.0-linux-arm64/<dépôt>.arm64
```

Sur une borne, le pack de contenu est donné par la variable d'environnement `CONTENT_PACK_DIR` (dossier hors du programme : une mise à jour du programme ne le touche pas), ou placé dans `content/current/` (ou `content/`) à côté de l'exécutable. Le profil de site va dans `site.json`, à côté de l'exécutable. Sans eux, l'interactif utilise le pack intégré et la config Godot. Disposition détaillée : [docs/contenu.md](docs/contenu.md#où-le-programme-cherche-le-pack).

**Valider un pack** avant de le déployer :

```bash
./<dépôt>.x86_64 --headless --validate --content /chemin/du/pack --site /chemin/site.json
```

**Vérifier le schéma de contenu** (`content.schema.json`, voir [docs/schema.md](docs/schema.md)) : `--schema` l'affiche s'il est bien formé, sinon liste ses erreurs (code 1). Ses erreurs apparaissent aussi dans `--validate` et dans l'overlay F12.

**Affichage Wayland** : sous Linux, le projet s'affiche directement en Wayland
(`display/display_server/driver.linuxbsd="wayland"`, Projet → Paramètres → Affichage → Serveur d'affichage).
Sur les bornes, le kiosque est le compositeur Wayland Cage : en X11 (par Xwayland, le défaut de Godot), Cage
d'Ubuntu 26.04 plante à la fermeture d'une fenêtre X11 et le kiosque redémarre en boucle. Ne pas revenir à X11.
Sur un bureau sans Wayland, Godot repasse tout seul en X11.

La version de Godot utilisée en CI est fixée par `GODOT_VERSION` dans le workflow. Pour changer de version de Godot, il faut la mettre à jour en même temps que celle de l'éditeur.

## Qualité du code

La CI GitHub (`.github/workflows/lint.yml`) lance [gdtoolkit](https://github.com/Scony/godot-gdscript-toolkit). En local :

```bash
pip install "gdtoolkit==4.5.0"
gdlint autoloads core scenes config
gdformat autoloads core scenes config
```
