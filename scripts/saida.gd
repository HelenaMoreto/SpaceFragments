extends Area2D

@export_file("*.tscn") var proximo_mapa: String = "res://scenes/mapa2.tscn"
@export var distancia_interacao: float = 100.0
@onready var dica: Label = $Dica
@onready var forma: CollisionShape2D = $CollisionShape2D
@onready var objetivo: Node = $"../Objetivo"
var trocando: bool = false

func _ready() -> void:
	dica.hide()

func _bob_perto() -> bool:
	var bob = get_tree().get_first_node_in_group("player") as Node2D
	return bob != null and not bool(bob.get("morto")) and bob.global_position.distance_to(global_position) <= distancia_interacao

func _process(_delta: float) -> void:
	dica.visible = _bob_perto()
	if not dica.visible:
		return
	var faltam: int = int(objetivo.call("restantes"))
	if faltam > 0:
		dica.text = "ELIMINE TODOS OS INIMIGOS\nRestam: %d" % faltam
		dica.modulate = Color("ffad80")
	else:
		dica.text = "SAÍDA LIBERADA\nClique ou pressione %s" % Controles.nome_acao("interagir")
		dica.modulate = Color("83f4d0")

func _unhandled_input(event: InputEvent) -> void:
	if trocando or not _bob_perto():
		return
	var acionar: bool = false
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var retangulo = forma.shape as RectangleShape2D
			var local: Vector2 = forma.to_local(get_global_mouse_position())
			acionar = Rect2(-retangulo.size / 2.0, retangulo.size).has_point(local)
	elif event is InputEventKey:
		acionar = event.is_action_pressed("interagir") and not event.echo
	if not acionar:
		return
	get_viewport().set_input_as_handled()
	if int(objetivo.call("restantes")) > 0:
		return
	trocando = true
	call_deferred("_trocar_mapa")

func _trocar_mapa() -> void:
	var erro: Error = get_tree().change_scene_to_file(proximo_mapa)
	if erro != OK:
		push_error("Nao foi possivel abrir: " + proximo_mapa)
		trocando = false
