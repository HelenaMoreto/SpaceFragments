extends CharacterBody2D

const PROJETIL = preload("res://scenes/projetil_inimigo.tscn")
@export var vida_maxima: int = 320
@export var distancia_patrulha: float = 110.0
@export var velocidade: float = 65.0
@export var alcance: float = 420.0
@export var intervalo_tiro: float = 1.9
@export var pontos: int = 200
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var barra: ProgressBar = $BarraVida
var vida: int
var centro: Vector2
var tempo: float = 0.0
var recarga: float = 0.8
var flash: float = 0.0
var morto: bool = false

func _ready() -> void:
	add_to_group("inimigos")
	centro = global_position
	vida = vida_maxima
	barra.max_value = vida_maxima
	barra.value = vida
	sprite.play("voar")

func _physics_process(delta: float) -> void:
	if morto:
		return
	tempo += delta
	flash = maxf(0.0, flash - delta)
	recarga = maxf(0.0, recarga - delta)
	sprite.modulate = Color(1.0, 0.38, 0.32) if flash > 0 else Color.WHITE
	global_position = centro + Vector2(sin(tempo * velocidade / maxf(distancia_patrulha, 1.0)) * distancia_patrulha, sin(tempo * 1.6) * 20.0)
	var bob := get_tree().get_first_node_in_group("player") as Node2D
	if not is_instance_valid(bob) or bool(bob.get("morto")):
		return
	var alvo := bob.global_position - Vector2(0, 8)
	var dist := global_position.distance_to(alvo)
	sprite.flip_h = alvo.x < global_position.x
	if dist < 42.0:
		bob.call("receber_dano", 1)
	if dist <= alcance and recarga <= 0.0:
		_disparar(alvo)
		recarga = intervalo_tiro

func _disparar(alvo: Vector2) -> void:
	var dir := (alvo - global_position).normalized()
	if dir.is_zero_approx():
		return
	var origem := global_position + dir * 34.0
	$SomTiro.play()
	var bala = PROJETIL.instantiate()
	bala.direcao = dir
	bala.velocidade = 330.0
	bala.dano = 1
	get_tree().current_scene.add_child(bala)
	bala.global_position = origem
	bala.rotation = dir.angle()

func receber_tiro(dano: int = 80) -> void:
	if morto:
		return
	vida = maxi(0, vida - dano)
	barra.value = vida
	flash = 0.13
	if vida == 0:
		morto = true
		Partida.somar(pontos)
		collision_layer = 0
		barra.hide()
		var tween := create_tween().set_parallel(true)
		tween.tween_property(sprite, "modulate:a", 0.0, 0.24)
		tween.tween_property(sprite, "scale", Vector2(0.1, 0.1), 0.24)
		await tween.finished
		queue_free()
