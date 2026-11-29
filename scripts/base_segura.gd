extends Area2D

@export_file("*.tscn") var proxima_cena: String = "res://scenes/historia_v9.tscn"
@onready var dica: Label = $Dica
var jogador: Node2D
var trocando: bool = false
@export var requer_chefao: bool = false
var liberado: bool = false

func liberar() -> void:
	liberado = true
	_atualizar_dica()

func _atualizar_dica() -> void:
	dica.text = "DERROTE O CHEFÃO" if requer_chefao and not liberado else ("%s / CLIQUE PARA ENTRAR" % Controles.nome_acao("interagir"))

func _ready() -> void:
	dica.hide()
	_atualizar_dica()

func _ao_entrar(corpo: Node2D) -> void:
	if corpo.is_in_group("player"):
		jogador = corpo
		dica.show()

func _ao_sair(corpo: Node2D) -> void:
	if corpo == jogador:
		jogador = null
		dica.hide()

func _unhandled_input(event: InputEvent) -> void:
	if trocando or not is_instance_valid(jogador) or bool(jogador.get("morto")):
		return
	var acionar: bool = false
	if event is InputEventKey:
		acionar = event.is_action_pressed("interagir") and not event.echo
	elif event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var forma: CollisionShape2D = $CollisionShape2D
			var retangulo := forma.shape as RectangleShape2D
			acionar = Rect2(-retangulo.size / 2.0, retangulo.size).has_point(forma.to_local(get_global_mouse_position()))
	if acionar and (not requer_chefao or liberado):
		trocando = true
		get_viewport().set_input_as_handled()
		call_deferred("_trocar_mapa")

func _trocar_mapa() -> void:
	var erro: Error = get_tree().change_scene_to_file(proxima_cena)
	if erro != OK:
		push_error("Nao foi possivel abrir: " + proxima_cena)
		trocando = false
