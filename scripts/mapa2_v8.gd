extends Node2D

@onready var bob: CharacterBody2D = $BOB
@onready var objetivo_label: Label = $HUD/Objetivo/Margem/Contador
@onready var chefao: Node2D = $Inimigos/Chefao
var checkpoint_final: bool = false
var checkpoint_meio: bool = false
var chefe_derrotado: bool = false

func _enter_tree() -> void:
	Partida.entrar_mapa(2)

func _ready() -> void:
	Musica.tocar_espaco()
	var camera := bob.get_node("Camera2D") as Camera2D
	camera.limit_right = 4350
	camera.limit_top = -1200
	chefao.connect("derrotado", _ao_derrotar)

func _process(_delta: float) -> void:
	if not is_instance_valid(bob) or bool(bob.get("morto")):
		return
	if not checkpoint_meio and bob.global_position.x >= 2150.0 and bob.global_position.x <= 2360.0 and bob.is_on_floor():
		checkpoint_meio = true
		bob.call("definir_checkpoint", bob.global_position)
	if not checkpoint_final and bob.global_position.x >= 3360.0 and bob.global_position.x <= 3520.0 and bob.is_on_floor() and bob.global_position.y > -720.0:
		checkpoint_final = true
		bob.call("definir_checkpoint", bob.global_position)
	if chefe_derrotado:
		objetivo_label.text = "BASE LIBERADA"
	elif bob.global_position.x >= 3500.0 and is_instance_valid(chefao):
		var dist := bob.global_position.distance_to(chefao.global_position)
		if dist > 455.0:
			objetivo_label.text = "CHEFÃO  •  APROXIME-SE"
		else:
			objetivo_label.text = "CHEFÃO  %d / %d" % [chefao.get("vida"), chefao.get("vida_maxima")]
	else:
		objetivo_label.text = "ALCANCE A GALÁXIA"

func _ao_derrotar() -> void:
	chefe_derrotado = true
	$BaseSegura.call("liberar")
