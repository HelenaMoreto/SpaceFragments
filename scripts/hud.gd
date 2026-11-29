extends CanvasLayer

const CORACAO_CHEIO = preload("res://sprites/SpaceFragments_UI/coracao_cheio.png")
const CORACAO_VAZIO = preload("res://sprites/SpaceFragments_UI/coracao_vazio.png")

@export var texto_sem_objetivo: String = ""

@onready var coracoes: HBoxContainer = $Vida/Coracoes
@onready var contador: Label = $Vida/Contador
@onready var objetivo_label: Label = $Objetivo/Margem/Contador

@onready var placar: Label = $Pontos/Margem/Valor

func _ready() -> void:
	$Vida/Dificuldade.text = Partida.nome_dificuldade()
	Partida.pontos_alterados.connect(_atualizar_pontos)
	_atualizar_pontos(Partida.pontos)
	var bob = get_tree().get_first_node_in_group("player")
	if bob != null:
		bob.connect("vida_alterada", _atualizar_vida)
		_atualizar_vida(int(bob.get("vida")), 5)
	call_deferred("_conectar_objetivo")

func _atualizar_vida(atual: int, maxima: int) -> void:
	for i in range(coracoes.get_child_count()):
		var coracao = coracoes.get_child(i) as TextureRect
		coracao.texture = CORACAO_CHEIO if i < atual else CORACAO_VAZIO
	contador.text = "%d / %d" % [atual, maxima]

func _conectar_objetivo() -> void:
	var objetivo = get_tree().get_first_node_in_group("objetivo_fase")
	if objetivo == null:
		if texto_sem_objetivo.is_empty():
			$Objetivo.hide()
		else:
			objetivo_label.text = texto_sem_objetivo
		return
	objetivo.connect("progresso_alterado", _atualizar_objetivo)
	_atualizar_objetivo(int(objetivo.call("restantes")), int(objetivo.call("total_inimigos")))

func _atualizar_objetivo(restantes: int, total: int) -> void:
	if restantes == 0:
		objetivo_label.text = "SAÍDA LIBERADA"
		objetivo_label.modulate = Color("83f4d0")
	else:
		objetivo_label.text = "ELIMINADOS  %d / %d" % [total - restantes, total]

func _atualizar_pontos(valor: int) -> void:
	placar.text = "PONTOS  %06d" % valor
