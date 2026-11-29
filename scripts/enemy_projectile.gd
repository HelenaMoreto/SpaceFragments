extends Area2D

@export var velocidade: float = 280.0
@export var dano: int = 1
@export var tempo_vida: float = 4.0
var direcao: Vector2 = Vector2.RIGHT
var consumido: bool = false

func _ready() -> void:
	body_entered.connect(_ao_colidir)

func _physics_process(delta: float) -> void:
	if consumido:
		return
	var destino := global_position + direcao.normalized() * velocidade * delta
	var consulta := PhysicsRayQueryParameters2D.create(global_position, destino, 3)
	consulta.hit_from_inside = true
	var colisao := get_world_2d().direct_space_state.intersect_ray(consulta)
	if not colisao.is_empty():
		_ao_colidir(colisao.get("collider"))
		return
	global_position = destino
	tempo_vida -= delta
	if tempo_vida <= 0.0:
		queue_free()

func _ao_colidir(corpo: Node) -> void:
	if consumido or not is_instance_valid(corpo):
		return
	consumido = true
	if corpo.is_in_group("player") and corpo.has_method("receber_dano"):
		corpo.call("receber_dano", dano)
	queue_free()
