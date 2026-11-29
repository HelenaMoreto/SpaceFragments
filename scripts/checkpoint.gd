extends Area2D

@onready var texto: Label = $Estado
@onready var terminal: Sprite2D = $Terminal
var ativado: bool = false

func _ao_entrar(corpo: Node2D) -> void:
	if ativado or not corpo.is_in_group("player") or not corpo.has_method("definir_checkpoint"):
		return
	if bool(corpo.get("morto")):
		return
	ativado = true
	corpo.call("definir_checkpoint", $PontoRespawn.global_position)
	texto.text = "CHECKPOINT ATIVO"
	texto.modulate = Color("80ffd5")
	terminal.modulate = Color(0.65, 1.15, 1.0)
