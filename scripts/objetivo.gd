extends Node

signal progresso_alterado(restantes: int, total: int)

func _ready() -> void:
	for spawner in get_tree().get_nodes_in_group("spawners_fase"):
		spawner.connect("progresso_alterado", _atualizar)
	_atualizar()

func total_inimigos() -> int:
	var total: int = 0
	for spawner in get_tree().get_nodes_in_group("spawners_fase"):
		total += int(spawner.get("quantidade"))
	return total

func restantes() -> int:
	var total: int = 0
	for spawner in get_tree().get_nodes_in_group("spawners_fase"):
		total += maxi(0, int(spawner.get("quantidade")) - int(spawner.get("inimigos_derrotados")))
	return total

func _atualizar() -> void:
	progresso_alterado.emit(restantes(), total_inimigos())
