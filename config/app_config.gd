class_name AppConfig
extends Resource
## Configuration de l'interactif, à éditer dans l'inspecteur : res://config/app_config.tres.
## Accessible partout via App.config.

@export_group("Scènes")
## Écran d'accueil : scène de démarrage et retour après mise en veille.
@export_file("*.tscn") var home_scene := "res://scenes/main/main.tscn"

@export_group("Langues")
## Langues proposées au visiteur, dans l'ordre du cycle.
## Chaque code doit exister comme colonne dans localization/translations.csv.
@export var locales: PackedStringArray = ["fr", "en"]
## Langue au démarrage et après une mise en veille.
@export var default_locale := "fr"

@export_group("Mise en veille")
## Secondes sans interaction avant le retour à l'accueil. 0 = désactivé.
@export_range(0, 600, 1, "suffix:s") var idle_timeout := 90.0
## Revient à la langue par défaut lors de la mise en veille.
@export var reset_locale_on_idle := true
## Pendant la veille (personne devant la borne), délai entre deux vérifications d'un nouveau
## pack de contenu. Un nouveau pack s'applique alors sans attendre de visiteur. 0 = désactivé.
@export_range(0, 600, 1, "suffix:s") var content_check_interval := 10.0

@export_group("Mode borne")
@export var fullscreen := true
## Cache le curseur de la souris (le tactile continue de fonctionner).
@export var hide_cursor := true
## Empêche la fermeture par Alt+F4 ou la croix ; quitter avec l'action app_quit.
@export var block_quit := true
## Applique aussi le mode borne quand le projet est lancé depuis l'éditeur.
@export var kiosk_in_editor := false

@export_group("OSC")
@export var osc_enabled := false
@export var osc_port := 9000
## Adresse OSC → action d'input (Projet → Paramètres du projet → Contrôles).
## Sans argument : appui + relâchement. Avec argument : 0 = relâché, sinon appuyé.
@export var osc_mappings: Dictionary[String, StringName] = {
	"/validate": &"validate",
	"/back": &"back",
	"/next": &"next",
	"/previous": &"previous",
	"/language/next": &"language_next",
}
