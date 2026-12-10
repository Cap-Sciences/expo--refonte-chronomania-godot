extends Node
## Bus de signaux global : permet à des systèmes éloignés de communiquer sans se connaître.
## Émettre : Events.session_started.emit()
## Écouter : Events.idle_timeout.connect(_on_idle_timeout)

@warning_ignore_start("unused_signal")

## Premier contact d'un visiteur après une période d'inactivité.
signal session_started
## Aucun contact pendant App.config.idle_timeout : l'interactif revient à l'accueil.
signal idle_timeout
