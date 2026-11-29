extends Area2D

func _ao_entrar(corpo: Node2D) -> void:
	if corpo.is_in_group("player") and corpo.has_method("cair"):
		corpo.call("cair")
