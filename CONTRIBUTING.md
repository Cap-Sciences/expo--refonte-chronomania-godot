# Contribuer : construire un interactif sur ce template

Ce guide dit **comment penser** un interactif construit sur ce template. Le **comment faire**
est ailleurs : le [README](README.md) (architecture, entrées, veille, release),
[docs/schema.md](docs/schema.md) (ce qui est modifiable) et [docs/contenu.md](docs/contenu.md)
(le pack, les langues). Une IA qui travaille sur le projet suit [AGENTS.md](AGENTS.md), qui
reprend ces règles sous forme de consignes vérifiables.

## La philosophie en six règles

Une exposition change de thématique sans changer de programmes : la médiation saisit un nouveau
contenu dans le CMS, le publie, et toutes les bornes changent d'habillage. Tout découle de là.

1. **Le contenu n'est pas dans le programme.** Tout ce qui change d'une thématique à l'autre
   (textes, images, sons, vidéos, sous-titres, couleurs, polices) est un **emplacement** déclaré
   dans `content.schema.json` et lu dans le pack. *Pourquoi : ce que le schéma ne déclare pas, le
   CMS ne peut pas le proposer, et il faudrait un développeur pour chaque thématique.*
2. **Tout texte est éditable.** Un texte affiché vient toujours du pack : emplacement `texte`
   pour le contenu, groupe `interface` pour les mots de l'interface. Jamais de texte dessiné dans
   une image. *Pourquoi : une faute, une traduction ou une nouvelle langue ne doit pas demander de
   refaire un visuel, et la charte (police, couleur) doit pouvoir s'appliquer à tous les textes.*
3. **Les règles du jeu restent dans le code.** Durée d'une partie, nombre de cartes, erreurs
   permises : réglées par le développeur, jamais dans le schéma. *Pourquoi : la médiation ne doit
   pas pouvoir rendre un jeu injouable depuis le CMS.*
4. **Le contenu ne fait jamais planter le jeu.** Une valeur absente donne une valeur neutre ou
   `null`, et une erreur signalée (overlay F12, `--validate`). Le code teste et continue.
   *Pourquoi : une borne qui plante devant un visiteur est pire qu'une image manquante.*
5. **La borne tourne seule.** Retour à l'accueil après la veille, langue par défaut rétablie,
   rien qui dépende du réseau pour fonctionner. *Pourquoi : personne n'est là pour la relancer.*
6. **Le pack intégré est complet et valide.** C'est le repli de chaque borne, et la release
   refuse de partir s'il ne passe pas `--validate`.

## Démarrer un jeu

Dans cet ordre, chaque étape relue avant la suivante :

1. **Le schéma d'abord**, comme une maquette : lister ce que la médiation pourra changer, le
   faire relire, puis l'écrire dans `content.schema.json`. `--schema` doit afficher 0 erreur.
2. **Le pack intégré** (`content/`) : `manifest.json` (avec `programme` et `version_contenu`),
   `content.json` complet dans toutes les langues, médias. `--validate` doit afficher 0 erreur.
3. **Le code**, qui lit le contenu par emplacement.
4. **Les essais** (voir « Avant de livrer »).

La checklist de départ du [README](README.md#démarrer-un-nouveau-projet) couvre le reste
(nom, icône, résolution, matériel).

## Écrire le schéma

- **Un libellé pour la médiation**, pas pour le code : « Bouton « Poumon » », pas `btn_1`. Une
  `aide` d'une phrase quand le libellé ne suffit pas (taille attendue, ton, longueur).
- **Des contraintes réalistes** : `max` d'un texte d'après la place à l'écran (tester avec
  l'allemand, souvent plus long), `taille` ou `ratio` d'une image d'après son cadre.
- **Choisir le bon type :**
  - un élément lié au matériel (un bouton, une case de roue) → liste à éléments `fixes` ;
  - un média qui peut manquer → `optionnel`, pas un `oui_non` à côté ;
  - une alternative (« facile / difficile ») → `choix`, qu'on pourra compléter ;
  - `oui_non` seulement pour montrer ou cacher un élément de contenu ;
  - une voix off par langue → `son` ou `video` avec `traduit` ;
  - un texte dessiné par un graphiste → `image` avec `traduit` (une image par langue), plus un
    `oui_non` `texte_dans_image` pour que le jeu n'écrive pas par-dessus (voir schema.md, « Le
    texte dessiné dans une image »). Par défaut, le jeu écrit lui-même ses textes.
- **Les mots de l'interface** dans le groupe `interface`, leur identifiant servant de clé.
- **Déclarer seulement les rôles de charte** que le jeu utilise vraiment.
- **Changer la forme du contenu** (retirer, renommer, changer un type, ajouter un emplacement
  obligatoire, durcir une contrainte) : incrémenter `version_contenu`. Les packs existants
  devront être republiés depuis le CMS.

## Lire le contenu

```gdscript
func _ready() -> void:
	%Fond.texture = Content.image("ecrans.accueil")
	%Bravo.modulate = Charte.couleur("succes", Color.GREEN)  # valeur du jeu en repli
	_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh()


func _refresh() -> void:
	%Titre.text = Content.text("titre")  # Label.auto_translate_mode = Disabled
```

- **Lire dans `_ready()`** : la scène d'accueil est recréée à chaque nouveau pack.
- **Relire les valeurs traduites** quand la langue change (`NOTIFICATION_TRANSLATION_CHANGED`).
- **Un texte d'interface fixe** : l'identifiant (`commencer`) comme texte du Label ; il se
  traduit tout seul. En code : `tr("rejouer")`.
- **Un emplacement optionnel** : tester `Content.has("intro")` avant de l'utiliser.
- **Une vidéo ou un son sous-titré** : un nœud `Subtitles` avec `player` et `slot`.
- **Un contrôle propre au jeu** (cohérence entre deux valeurs) : `Content.report_error()`.

L'API complète est dans [docs/schema.md](docs/schema.md#ce-que-fait-le-template).

## Avant de livrer

- [ ] Lint : `gdlint` et `gdformat --check` sans erreur (voir [README](README.md#qualité-du-code)).
- [ ] `--schema` et `--validate` : 0 erreur.
- [ ] L'interactif tourne avec un **pack d'une autre thématique** (pas seulement le pack
      intégré) : aucun texte, image ou couleur d'une thématique ne doit rester à l'écran.
- [ ] Chaque langue essayée, sans erreur dans l'overlay F12 ; un texte au `max` de sa longueur
      tient à l'écran.
- [ ] Veille : après `idle_timeout`, retour à l'accueil et à la langue par défaut.
- [ ] Release par un tag `vX.Y.Z` : la CI vérifie le pack intégré et joint le schéma.

## À ne pas faire

| À éviter | À la place |
|---|---|
| Un texte écrit en dur dans une scène ou dans le code | Un emplacement `texte`, ou le groupe `interface` |
| Un texte dessiné dans une image | Un fond sans texte et un emplacement `texte` |
| Un média de thématique dans `res://` (hors du pack intégré) | Un emplacement `image`, `son`, `video` |
| Une couleur ou une police en dur pour un rôle de la charte | `Charte.couleur(role, repli)`, `Charte.police(role, repli)` |
| Une règle du jeu dans le schéma | Une constante ou un export dans le code |
| `Content.load_json()` et un fichier inventé dans le pack | `content.json` décrit par le schéma (l'ancien accès libre sera retiré) |
| Supposer qu'une valeur est là | Le code supporte `null` et la valeur neutre |
| Un `oui_non` pour dire si un média existe | L'emplacement du média en `optionnel` |
