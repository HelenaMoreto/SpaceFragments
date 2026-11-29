extends CharacterBody2D

signal vida_alterada(vida_atual: int, vida_maxima: int)

const SPEED = 250.0
const JUMP_VELOCITY = -450.0
const LIMITE_QUEDA = 1500.0
const VIDA_MAXIMA = 5
const MASCARA_TIRO = 5 # Cenário (1) e inimigos (3).
const Projetil = preload("res://scenes/projetil.tscn")

@export var velocidade_movimento: float = SPEED
@export var impulso_pulo: float = JUMP_VELOCITY
@export var velocidade_tiro: float = 900.0
@export var alcance_tiro: float = 1000.0
@export var dano_tiro: int = 80
@export var intervalo_tiro: float = 0.25
@export var protecao_dano: float = 1.0
@export var disparo_continuo: bool = false
@export var protecao_respawn: float = 1.0
@export var usar_wall_jump: bool = true
@export var velocidade_deslize_parede: float = 90.0
@export var impulso_lateral_parede: float = 245.0
@export var trava_controle_parede: float = 0.12

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var saida_tiro: Marker2D = $saidaTiro
@onready var som_tiro: AudioStreamPlayer2D = $SomTiro
@onready var som_morte: AudioStreamPlayer2D = $SomMorte

var atirando = false
var morto = false
var tiro_pressionado = false
var direcao_atual: int = 1
var vida: int = VIDA_MAXIMA
var posicao_inicial: Vector2
var recarga: float = 0.0
var tiro_buffer: float = 0.0
var invulneravel: float = 0.0
var trava_parede: float = 0.0
var abaixado: bool = false
var voltando: bool = false
const INTERVALO_REGENERACAO: float = 3.0
var tempo_regeneracao: float = 3.0
@onready var colisao: CollisionShape2D = $CollisionShape2D
var forma_corpo: RectangleShape2D
var tamanho_em_pe: Vector2
var centro_em_pe: Vector2

func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1
	posicao_inicial = global_position
	vida = Partida.vidas
	forma_corpo = colisao.shape.duplicate() as RectangleShape2D
	colisao.shape = forma_corpo
	tamanho_em_pe = forma_corpo.size
	centro_em_pe = colisao.position
	sprite.sprite_frames = sprite.sprite_frames.duplicate() as SpriteFrames
	sprite.sprite_frames.add_animation("crouch")
	sprite.sprite_frames.add_frame("crouch", preload("res://sprites/Versao_9/abaixar_0.png"))
	sprite.sprite_frames.add_frame("crouch", preload("res://sprites/Versao_9/abaixar_1.png"))
	sprite.sprite_frames.set_animation_speed("crouch", 3.0)
	sprite.sprite_frames.set_animation_loop("crouch", true)
	for anim in ["stop", "walk"]:
		sprite.sprite_frames.set_animation_loop(anim, true)
	for anim in ["jump", "shoot", "death"]:
		sprite.sprite_frames.set_animation_loop(anim, false)
	sprite.animation_finished.connect(_fim_animacao)
	tocar_animacao("stop")

func _physics_process(delta: float) -> void:
	var apertou_tiro: bool = Input.is_action_pressed("atirar")
	var novo_tiro: bool = apertou_tiro and not tiro_pressionado
	tiro_pressionado = apertou_tiro
	if morto or voltando:
		return

	if Partida.dificuldade == Partida.FACIL and vida < VIDA_MAXIMA:
		tempo_regeneracao -= delta
		if tempo_regeneracao <= 0.0:
			_atualizar_vida(vida + 1)
			tempo_regeneracao = INTERVALO_REGENERACAO

	recarga = maxf(0.0, recarga - delta)
	tiro_buffer = maxf(0.0, tiro_buffer - delta)
	trava_parede = maxf(0.0, trava_parede - delta)
	if novo_tiro:
		tiro_buffer = 0.18
	invulneravel = maxf(0.0, invulneravel - delta)
	sprite.modulate.a = 0.55 if invulneravel > 0.0 else 1.0

	var esquerda: bool = Input.is_action_pressed("esquerda")
	var direita: bool = Input.is_action_pressed("direita")
	var direction: float = float(int(direita) - int(esquerda))
	var quer_abaixar := (Input.is_action_pressed("abaixar")) and is_on_floor()
	if quer_abaixar != abaixado:
		_mudar_postura(quer_abaixar)

	if not is_on_floor():
		velocity += get_gravity() * delta

	var pulou_agora: bool = Input.is_action_just_pressed("pular")
	if pulou_agora and not abaixado:
		if is_on_floor():
			velocity.y = impulso_pulo
		elif usar_wall_jump and is_on_wall_only():
			var normal := get_wall_normal()
			velocity.y = impulso_pulo * 0.95
			velocity.x = normal.x * impulso_lateral_parede
			direcao_atual = int(sign(normal.x)) if normal.x != 0.0 else direcao_atual
			trava_parede = trava_controle_parede

	if trava_parede <= 0.0:
		velocity.x = direction * velocidade_movimento * (0.38 if abaixado else 1.0)
	elif absf(velocity.x) < velocidade_movimento * 0.4:
		velocity.x = float(direcao_atual) * velocidade_movimento * 0.4

	if direction != 0.0 and trava_parede <= 0.0:
		direcao_atual = int(direction)

	if usar_wall_jump and not is_on_floor() and is_on_wall_only() and velocity.y > velocidade_deslize_parede:
		velocity.y = velocidade_deslize_parede

	atualizar_direcao()
	move_and_slide()

	if global_position.y > posicao_inicial.y + LIMITE_QUEDA:
		cair()
		return

	if (tiro_buffer > 0.0 or (disparo_continuo and apertou_tiro)) and recarga <= 0.0:
		tiro_buffer = 0.0
		atirar()
	if abaixado:
		tocar_animacao("crouch")
		return
	if atirando:
		return
	if not is_on_floor():
		tocar_animacao("jump")
	elif direction != 0.0:
		tocar_animacao("walk")
	else:
		tocar_animacao("stop")

func atualizar_direcao() -> void:
	sprite.flip_h = direcao_atual == -1
	match String(sprite.animation):
		"shoot":
			sprite.position = Vector2(14.0 * direcao_atual, -7.0)
		"jump":
			sprite.position = Vector2(0.0, 0.0)
		"death":
			sprite.position = Vector2(-12.0 * direcao_atual, 0.0)
		_:
			sprite.position = Vector2(11.0 * direcao_atual, -7.0)

func tocar_animacao(nome: String) -> void:
	if sprite.animation != nome or (nome in ["stop", "walk", "crouch"] and not sprite.is_playing()):
		sprite.play(nome)
	atualizar_direcao()

func atirar() -> void:
	if morto:
		return
	atirando = true
	recarga = intervalo_tiro
	som_tiro.play()
	sprite.stop()
	if abaixado:
		atirando = false
		tocar_animacao("crouch")
	else:
		sprite.play("shoot")
	atualizar_direcao()

	var altura_tiro := saida_tiro.position.y + (10.0 if abaixado else 0.0)
	var origem: Vector2 = to_global(Vector2(0.0, altura_tiro))
	var direcao_tiro := (get_global_mouse_position() - origem).normalized()
	if direcao_tiro.is_zero_approx():
		direcao_tiro = Vector2(direcao_atual, 0)
	if absf(direcao_tiro.x) > 0.05:
		direcao_atual = 1 if direcao_tiro.x > 0 else -1
	atualizar_direcao()
	var boca: Vector2 = origem + direcao_tiro * absf(saida_tiro.position.x)
	var excluidos: Array[RID] = [get_rid()]
	var consulta = PhysicsRayQueryParameters2D.create(origem, boca, MASCARA_TIRO, excluidos)
	consulta.hit_from_inside = true
	var resultado: Dictionary = get_world_2d().direct_space_state.intersect_ray(consulta)
	if not resultado.is_empty():
		var alvo = resultado.get("collider")
		if is_instance_valid(alvo) and alvo.has_method("receber_tiro"):
			alvo.call("receber_tiro", dano_tiro)
		return

	var bala = Projetil.instantiate()
	bala.direcao = direcao_tiro
	bala.velocidade = velocidade_tiro
	bala.distancia_restante = alcance_tiro
	bala.mascara = MASCARA_TIRO
	bala.rid_bob = get_rid()
	bala.dano = dano_tiro
	get_tree().current_scene.add_child(bala)
	bala.global_position = boca

func _fim_animacao() -> void:
	if sprite.animation == "shoot":
		atirando = false
	elif sprite.animation == "death":
		get_tree().call_deferred("change_scene_to_file", "res://scenes/game_over_v9.tscn")

func _mudar_postura(valor: bool) -> void:
	if not valor and abaixado:
		# Testa somente o espaço acima do corpo agachado antes de levantar.
		var forma_teste := RectangleShape2D.new()
		forma_teste.size = Vector2(tamanho_em_pe.x - 1.0, 12.0)
		var consulta := PhysicsShapeQueryParameters2D.new()
		consulta.shape = forma_teste
		consulta.transform = Transform2D(0.0, to_global(centro_em_pe + Vector2(0, -10)))
		consulta.collision_mask = 1
		consulta.exclude = [get_rid()]
		if not get_world_2d().direct_space_state.intersect_shape(consulta, 1).is_empty():
			return
	abaixado = valor
	forma_corpo.size = Vector2(tamanho_em_pe.x, 19.0) if valor else tamanho_em_pe
	colisao.position = centro_em_pe + Vector2(0, (tamanho_em_pe.y - forma_corpo.size.y) / 2.0)
	if valor:
		atirando = false

func _atualizar_vida(valor: int) -> void:
	vida = clampi(valor, 0, VIDA_MAXIMA)
	Partida.vidas = vida
	vida_alterada.emit(vida, VIDA_MAXIMA)

func _zerou_vida() -> void:
	if Partida.dificuldade == Partida.FACIL:
		_atualizar_vida(VIDA_MAXIMA)
		tempo_regeneracao = INTERVALO_REGENERACAO
		voltando = true
		call_deferred("respawn")
	else:
		morrer(true)

func receber_dano(dano: int = 1) -> void:
	if morto or voltando or invulneravel > 0.0:
		return
	if vida == VIDA_MAXIMA:
		tempo_regeneracao = INTERVALO_REGENERACAO
	_atualizar_vida(vida - dano)
	if vida <= 0:
		_zerou_vida()
	else:
		invulneravel = protecao_dano

func cair() -> void:
	if morto or voltando:
		return
	# Cair custa um coração, mesmo durante a breve invulnerabilidade.
	if vida == VIDA_MAXIMA:
		tempo_regeneracao = INTERVALO_REGENERACAO
	_atualizar_vida(vida - 1)
	if vida == 0:
		_zerou_vida()
	else:
		voltando = true
		call_deferred("respawn")

func morrer(forcar: bool = false) -> void:
	if morto or (invulneravel > 0.0 and not forcar):
		return
	if Partida.dificuldade == Partida.FACIL:
		_zerou_vida()
		return
	morto = true
	atirando = false
	vida = 0
	Partida.vidas = 0
	vida_alterada.emit(vida, VIDA_MAXIMA)
	velocity = Vector2.ZERO
	sprite.modulate.a = 1.0
	som_morte.play()
	sprite.stop()
	sprite.play("death")
	atualizar_direcao()

func respawn() -> void:
	if morto or vida <= 0:
		return
	voltando = false
	global_position = posicao_inicial
	velocity = Vector2.ZERO
	abaixado = false
	forma_corpo.size = tamanho_em_pe
	colisao.position = centro_em_pe
	atirando = false
	direcao_atual = 1
	recarga = 0.0
	tiro_buffer = 0.0
	trava_parede = 0.0
	invulneravel = protecao_respawn
	tocar_animacao("stop")
	$Camera2D.reset_smoothing()

func definir_checkpoint(ponto: Vector2) -> void:
	posicao_inicial = ponto
	invulneravel = maxf(invulneravel, 1.0)
