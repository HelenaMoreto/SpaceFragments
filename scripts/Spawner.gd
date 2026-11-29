extends Node2D

signal progresso_alterado

@export var cena_inimigo: PackedScene
@export_range(1, 100, 1) var quantidade: int = 3
@export var espacamento: float = 850.0
@export var conta_objetivo: bool = true
@export var distancia_spawn: float = 360.0

var inimigos_criados: int = 0
var inimigos_derrotados: int = 0

func _ready() -> void:
	if conta_objetivo:
		add_to_group("spawners_fase")
	if cena_inimigo == null:
		push_warning("Spawner sem Cena Inimigo configurada: " + str(name))
		set_physics_process(false)

func _physics_process(_delta: float) -> void:
	if inimigos_criados >= quantidade:
		return
	var bob = get_tree().get_first_node_in_group("player") as Node2D
	if bob == null or bob.get("morto") == true:
		return
	var posicao_spawn: Vector2 = Vector2(inimigos_criados * espacamento, 0)
	var posicao_mundo: Vector2 = to_global(posicao_spawn)
	if bob.global_position.x < posicao_mundo.x - distancia_spawn:
		return
	var inimigo = cena_inimigo.instantiate() as Node2D
	if inimigo == null:
		push_error("A cena de inimigo precisa ter uma raiz Node2D.")
		set_physics_process(false)
		return
	if not inimigo.has_signal("derrotado"):
		push_error("O inimigo precisa do sinal derrotado.")
		inimigo.free()
		set_physics_process(false)
		return
	inimigo.connect("derrotado", _ao_derrotar_inimigo)
	inimigo.name = "%s_%02d" % [str(name).trim_prefix("Spawner"), inimigos_criados + 1]
	inimigo.position = posicao_spawn
	add_child(inimigo)
	inimigos_criados += 1
	print("Inimigo criado: ", inimigos_criados, "/", quantidade)

func _ao_derrotar_inimigo() -> void:
	inimigos_derrotados += 1
	progresso_alterado.emit()
