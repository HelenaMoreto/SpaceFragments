extends Node2D

var direcao: Vector2 = Vector2.RIGHT
var velocidade: float = 900.0
var distancia_restante: float = 1000.0
var mascara: int = 5
var rid_bob: RID
var dano: int = 80

func _ready() -> void:
	add_to_group("projetil_bob")
	$Visual.rotation = direcao.angle()

func _physics_process(delta: float) -> void:
	var passo: float = minf(velocidade * delta, distancia_restante)
	if passo <= 0.0:
		queue_free()
		return
	var destino: Vector2 = global_position + direcao.normalized() * passo
	var excluidos: Array[RID] = [rid_bob]
	var consulta = PhysicsRayQueryParameters2D.create(global_position, destino, mascara, excluidos)
	consulta.hit_from_inside = true
	consulta.collide_with_bodies = true
	consulta.collide_with_areas = false
	var resultado: Dictionary = get_world_2d().direct_space_state.intersect_ray(consulta)
	if not resultado.is_empty():
		var alvo = resultado.get("collider")
		if is_instance_valid(alvo) and alvo.has_method("receber_tiro"):
			alvo.call("receber_tiro", dano)
		queue_free()
		return
	global_position = destino
	distancia_restante -= passo
	if distancia_restante <= 0.0:
		queue_free()
