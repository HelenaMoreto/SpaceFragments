extends Control

@export_file("*.tscn") var proxima_cena: String
@export_file("*.tscn") var cena_anterior: String

func _avancar() -> void:
	if not proxima_cena.is_empty():
		get_tree().change_scene_to_file(proxima_cena)

func _voltar() -> void:
	if not cena_anterior.is_empty():
		get_tree().change_scene_to_file(cena_anterior)
