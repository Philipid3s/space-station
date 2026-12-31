extends CasTest
## Messages reçus par la station. Les règles sont expliquées dans simulation.md.

var _journal: Journal = Journal.new()


func test_les_messages_sont_dates() -> void:
	_journal.avancer(25.5, [])
	_journal.ajouter("Un")
	_journal.ajouter("Deux")
	verifier_egal(_journal.messages[0]["texte"], "Deux", "le plus récent d'abord")
	verifier_egal(_journal.messages[1]["date"], "22.10.2179 01:30", "le jeu commence le 21 octobre 2179")
	verifier_egal(_journal.non_lus, 2, "à lire")
	_journal.lire()
	verifier_egal(_journal.non_lus, 0, "lus")


func test_une_alerte_se_note_une_fois() -> void:
	for i: int in 5:
		_journal.avancer(0.1, ["Eau basse"])
	verifier_egal(_journal.messages.size(), 1, "au début")
	_journal.avancer(0.1, [])
	verifier_egal(_journal.messages[0]["texte"], "Fin d'alerte : Eau basse", "et à la fin")


func test_les_vieux_messages_partent() -> void:
	for i: int in Journal.MAXIMUM + 3:
		_journal.ajouter(str(i))
	verifier_egal(_journal.messages.size(), Journal.MAXIMUM, "la page ne déborde pas")
	verifier_egal(_journal.non_lus, Journal.MAXIMUM, "ni le compte")
