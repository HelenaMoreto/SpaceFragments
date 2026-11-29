extends CharacterBody2D

signal derrotado

@export var distancia_patrulha: float = 0.0 # 0 = avanca somente para a esquerda
@export var velocidade: float = 48.0
@export var vida_maxima: int = 240
@export var animacao_andar: StringName = &"walk"
@export var animacao_morte: StringName = &"death"
@export var sprite_original_olha_direita: bool = true
@export_enum("Terrestre", "Saltador", "Voador") var movimento: int = 0
@export var invencivel: bool = false
@export var dano_contato: int = 1
@export var impulso_pulo: float = -280.0
@export var intervalo_pulo: float = 1.65
@export var amplitude_voo: float = 11.0
@export var frequencia_voo: float = 2.4

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var area: Area2D = $Area2D
@onready var som_morte: AudioStreamPlayer2D = $SomMorte
@onready var barra_vida: ProgressBar = $BarraVida

var vida: int
var morto: bool = false
var posicao_inicial: Vector2
var tempo: float = 0.0
var espera_pulo: float = 0.6
var flash: float = 0.0
var direcao_patrulha: int = -1

func _ready() -> void:
	add_to_group("inimigos")
	vida = vida_maxima
	posicao_inicial = global_position
	collision_layer = 0 if invencivel else 4
	collision_mask = 1
	area.collision_layer = 0
	area.collision_mask = 2
	area.monitoring = true
	area.body_entered.connect(_ao_encostar)
	sprite.flip_h = sprite_original_olha_direita
	if sprite.sprite_frames.has_animation(animacao_andar):
		sprite.sprite_frames.set_animation_loop(animacao_andar, true)
		sprite.play(animacao_andar)
	_atualizar_barra()

func _physics_process(delta: float) -> void:
	if morto:
		return
	tempo += delta
	flash = maxf(0.0, flash - delta)
	sprite.modulate = Color(1.0, 0.40, 0.32) if flash > 0.0 else Color.WHITE
	if distancia_patrulha > 0.0:
		if global_position.x <= posicao_inicial.x - distancia_patrulha:
			direcao_patrulha = 1
		elif global_position.x >= posicao_inicial.x + distancia_patrulha:
			direcao_patrulha = -1
		velocity.x = direcao_patrulha * velocidade
		sprite.flip_h = (direcao_patrulha < 0) == sprite_original_olha_direita
	else:
		velocity.x = -velocidade
	if movimento == 2:
		var alvo_y: float = posicao_inicial.y + sin(tempo * frequencia_voo) * amplitude_voo
		velocity.y = clampf((alvo_y - global_position.y) * 8.0, -80.0, 80.0)
	else:
		if not is_on_floor():
			velocity += get_gravity() * delta
		if movimento == 1:
			espera_pulo -= delta
			if is_on_floor() and espera_pulo <= 0.0:
				velocity.y = impulso_pulo
				espera_pulo = intervalo_pulo
	if invencivel and movimento == 0 and is_on_floor():
		var frente := global_position + Vector2(direcao_patrulha * 18.0, 0.0)
		var consulta := PhysicsRayQueryParameters2D.create(frente, frente + Vector2(0, 36), 1, [get_rid()])
		if get_world_2d().direct_space_state.intersect_ray(consulta).is_empty():
			direcao_patrulha *= -1
			velocity.x = direcao_patrulha * velocidade
	move_and_slide()
	if is_on_wall():
		if distancia_patrulha > 0.0:
			direcao_patrulha *= -1
		sprite.pause()
	else:
		var anim: StringName = animacao_andar
		if movimento == 1 and not is_on_floor() and sprite.sprite_frames.has_animation(&"jump"):
			anim = &"jump"
		if sprite.sprite_frames.has_animation(anim) and (sprite.animation != anim or not sprite.is_playing()):
			sprite.play(anim)
	for corpo in area.get_overlapping_bodies():
		_ao_encostar(corpo)
	if global_position.y > posicao_inicial.y + 1500.0:
		global_position = posicao_inicial
		velocity = Vector2.ZERO

func _ao_encostar(body: Node2D) -> void:
	if not morto and body.is_in_group("player") and body.has_method("receber_dano"):
		body.call("receber_dano", dano_contato)

func receber_tiro(dano: int = 80) -> void:
	if morto or invencivel:
		return
	vida = maxi(vida - dano, 0)
	flash = 0.12
	_atualizar_barra()
	print(name, " - HP: ", vida, "/", vida_maxima)
	if vida == 0:
		morrer()

func _atualizar_barra() -> void:
	barra_vida.max_value = vida_maxima
	barra_vida.value = vida
	barra_vida.visible = not morto and not invencivel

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
	som_morte.play()
	if sprite.sprite_frames.has_animation(animacao_morte):
		sprite.sprite_frames.set_animation_loop(animacao_morte, false)
		sprite.play(animacao_morte)
		await sprite.animation_finished
	else:
		sprite.pause()
		sprite.modulate = Color(1.8, 0.65, 0.3, 1.0)
		var tween = create_tween()
		tween.tween_property(sprite, "modulate:a", 0.0, 0.25)
		await tween.finished
	if som_morte.playing:
		await som_morte.finished
	queue_free()
