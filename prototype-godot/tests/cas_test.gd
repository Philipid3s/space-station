class_name CasTest
extends RefCounted
## Base des tests : chaque méthode « test_... » d'un fichier « test_*.gd » est lancée seule.

var echecs: PackedStringArray = []
var verifications: int = 0


func verifier(condition: bool, message: String) -> void:
	verifications += 1
	if not condition:
		echecs.append(message)


func verifier_egal(obtenu: Variant, attendu: Variant, message: String) -> void:
	verifier(obtenu == attendu, "%s (attendu : %s, obtenu : %s)" % [message, attendu, obtenu])
