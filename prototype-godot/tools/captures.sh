#!/bin/sh
# Photographie la station sans gêner l'écran : fenêtre hors écran, sans prendre le clavier ni la
# souris, fermée d'office après 90 secondes. Usage, depuis prototype-godot/ : sh tools/captures.sh <dossier> [modules|intrus|essais]
G="${GODOT:-/c/Users/admin/Tools/Godot/Godot_v4.8-stable_win64_console.exe}"
if [ -e override.cfg ]; then
	echo "override.cfg existe déjà : rien n'est lancé."
	exit 1
fi
# Godot lit ce fichier au démarrage seulement. Il est retiré à la fin, même en cas d'erreur.
trap 'rm -f override.cfg' EXIT INT TERM
printf '[display]\n\nwindow/size/no_focus=true\n' > override.cfg
timeout 90 "$G" --position -4000,-4000 --path . --script res://tools/captures.gd -- "$@"
