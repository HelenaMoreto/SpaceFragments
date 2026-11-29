
extends CharacterBody2D

signal derrotado

const EnemyProjectile = preload("res://scenes/projetil_inimigo.tscn")

@export var vida_maxima: int = 180
@export var velocidade: float = 26.0
@export var distancia_patrulha: float = 48.0
@export var alcance_visao: float = 360.0
@export var intervalo_tiro: float = 1.35
@export var velocidade_tiro: float = 260.0
@export var dano_tiro: int = 1
@export var dano_contato: int = 1
@export var sprite_original_olha_direita: bool = true

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var area: Area2D = $Area2D
@onready var barra_vida: ProgressBar = $BarraVida
@onready var saida_tiro: Marker2D = $SaidaTiro
@onready var som_tiro: AudioStreamPlayer2D = $SomTiro
@onready var som_morte: AudioStreamPlayer2D = $SomMorte

var vida: int
var morto: bool = false
var origem: Vector2
var recarga: float = 0.4
var direcao_patrulha: int = -1
var flash: float = 0.0
var recarga_contato: float = 0.0


func _ready() -> void:

	add_to_group("inimigos")

	origem = global_position
	vida = vida_maxima

	collision_layer = 4
	collision_mask = 1

	area.collision_layer = 0
	area.collision_mask = 2
	area.monitoring = true

	area.body_entered.connect(_ao_encostar)

	if sprite.sprite_frames.has_animation(&"walk"):
		sprite.sprite_frames.set_animation_loop(&"walk", true)
		sprite.play(&"walk")

	_atualizar_barra()


func _physics_process(delta: float) -> void:

	if morto:
		return

	recarga = maxf(0.0, recarga - delta)
	flash = maxf(0.0, flash - delta)
	recarga_contato = maxf(0.0, recarga_contato - delta)

	sprite.modulate = Color(1.0, 0.45, 0.32) if flash > 0.0 else Color.WHITE

	# Patrulha automática
	if distancia_patrulha > 0.0:

		if global_position.x <= origem.x - distancia_patrulha:
			direcao_patrulha = 1

		elif global_position.x >= origem.x + distancia_patrulha:
			direcao_patrulha = -1

		velocity.x = direcao_patrulha * velocidade

	else:
		velocity.x = 0.0

	# Gravidade
	if not is_on_floor():
		velocity += get_gravity() * delta

	move_and_slide()

	if is_on_wall():
		direcao_patrulha *= -1

	# Encontrar o BOB
	var jogador: Node2D = get_tree().get_first_node_in_group("player") as Node2D

	if is_instance_valid(jogador):

		var delta_pos: Vector2 = jogador.global_position - global_position

		if absf(delta_pos.x) <= alcance_visao and absf(delta_pos.y) <= 150.0:

			var olhando_direita: bool = delta_pos.x >= 0.0

			sprite.flip_h = olhando_direita != sprite_original_olha_direita

			if recarga <= 0.0 and not bool(jogador.get("morto")):
				atirar_ao_jogador(jogador.global_position)

		else:

			if velocity.x != 0.0:
				sprite.flip_h = (velocity.x > 0.0) != sprite_original_olha_direita

	# Dano por contato
	for corpo in area.get_overlapping_bodies():
		_ao_encostar(corpo)


func _ao_encostar(body: Node2D) -> void:

	if morto:
		return

	if recarga_contato > 0.0:
		return

	if body.is_in_group("player") and body.has_method("receber_dano"):

		recarga_contato = 0.8
		body.call("receber_dano", dano_contato)


# Atirar na direção do jogador
func atirar_ao_jogador(alvo: Vector2) -> void:

	recarga = intervalo_tiro

	var lado: float = 1.0

	if alvo.x < global_position.x:
		lado = -1.0

	var posicao_tiro: Vector2 = to_global(
		Vector2(
			absf(saida_tiro.position.x) * lado,
			saida_tiro.position.y
		)
	)

	var direcao_tiro: Vector2 = (
		alvo - posicao_tiro
	).normalized()

	if som_tiro.stream != null:
		som_tiro.play()

	var bala = EnemyProjectile.instantiate()

	bala.direcao = direcao_tiro
	bala.velocidade = velocidade_tiro
	bala.dano = dano_tiro

	get_tree().current_scene.add_child(bala)

	bala.global_position = posicao_tiro
	bala.rotation = direcao_tiro.angle()


# Receber tiros do BOB
func receber_tiro(dano: int = 80) -> void:

	if morto:
		return

	vida = maxi(vida - dano, 0)
	flash = 0.12

	_atualizar_barra()

	if vida == 0:
		morrer()


# Atualizar barra de vida
func _atualizar_barra() -> void:

	barra_vida.max_value = vida_maxima
	barra_vida.value = vida
	barra_vida.visible = not morto


# Morte do inimigo
func morrer() -> void:

	if morto:
		return

	morto = true
	Partida.somar(100 if vida_maxima < 400 else 175)
	derrotado.emit()

	_atualizar_barra()

	velocity = Vector2.ZERO

	set_physics_process(false)

	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)

	area.set_deferred("monitoring", false)

	if som_morte.stream != null:
		som_morte.play()

	var tween = create_tween()

	tween.tween_property(
		sprite,
		"modulate:a",
		0.0,
		0.25
	)

	await tween.finished

	if som_morte.playing:
		await som_morte.finished

	queue_free()
