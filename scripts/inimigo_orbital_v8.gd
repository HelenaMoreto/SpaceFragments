extends CharacterBody2D

signal derrotado
const PROJETIL = preload("res://scenes/projetil_inimigo.tscn")
@export var chefao: bool = false
@export var vida_maxima: int = 240
@export var altura_corpo: float = 16.0
@export var voador: bool = false
@export var inicio_patrulha: Vector2
@export var fim_patrulha: Vector2
@export var centro_planeta: Vector2 = Vector2.ZERO
@export var raio_planeta: float = 0.0
@export var velocidade: float = 48.0
@export var intervalo_tiro: float = 1.65
@export var alcance_visao: float = 360.0
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var barra: ProgressBar = $BarraVida
@onready var area: Area2D = $Area2D
var vida: int
var morto: bool = false
var progresso: float = 0.5
var sentido: float = 1.0
var recarga: float = 0.8
var flash: float = 0.0
var tempo: float = 0.0
var ataque_pendente: bool = false
var ataque_restante: float = 0.0
var alvo_ataque: Vector2
var alternar: bool = false
var direcao_ataque: float = 1.0
var tipo_ataque: int = 0
var rodada: int = 0
var aviso: Line2D
var altura_laser: float = 0.0
var fase: int = 1
var pulso_visual: float = 0.0

func _ready() -> void:
	add_to_group("inimigos")
	if chefao:
		add_to_group("chefao_orbital")
	vida = vida_maxima
	barra.max_value = vida_maxima
	barra.value = vida
	global_position = _ponto_patrulha()
	sprite.play("walk")

func _physics_process(delta: float) -> void:
	if morto:
		return
	tempo += delta
	flash = maxf(0.0, flash - delta)
	recarga = maxf(0.0, recarga - delta)
	sprite.modulate = Color(1.0, 0.45, 0.4) if flash > 0 else Color.WHITE
	var jogador := get_tree().get_first_node_in_group("player") as Node2D
	fase = 3 if vida <= vida_maxima * 0.30 else (2 if vida <= vida_maxima * 0.70 else 1)
	var fase_dois: bool = chefao and fase >= 2
	if chefao:
		if aviso != null and is_instance_valid(aviso):
			aviso.modulate.a = 0.55 + sin(tempo * 25.0) * 0.35
		if flash <= 0.0 and fase == 3:
			sprite.modulate = Color(1.0, 0.77, 1.0)
	if ataque_pendente:
		ataque_restante -= delta
		if ataque_restante <= 0.0:
			ataque_pendente = false
			if is_instance_valid(jogador) and not bool(jogador.get("morto")):
				_disparar(alvo_ataque, fase_dois)
			if is_instance_valid(aviso):
				aviso.queue_free()
				aviso = null
			recarga = intervalo_tiro * (0.72 if fase == 3 and chefao else (0.86 if fase_dois else 1.0))
	else:
		var distancia: float = maxf(inicio_patrulha.distance_to(fim_patrulha), 1.0)
		progresso += sentido * velocidade * (1.25 if fase_dois else 1.0) * delta / distancia
		if progresso >= 1.0 or progresso <= 0.0:
			progresso = clampf(progresso, 0.0, 1.0)
			sentido = -sentido
		global_position = _ponto_patrulha()
		sprite.flip_h = sentido < 0.0
		if not sprite.is_playing() or sprite.animation != &"walk":
			sprite.play("walk")
		if is_instance_valid(jogador) and not bool(jogador.get("morto")) and recarga <= 0.0:
			var dist := jogador.global_position - global_position
			if absf(dist.x) <= alcance_visao and absf(dist.y) <= (230.0 if chefao else 140.0):
				alvo_ataque = jogador.global_position
				direcao_ataque = -1.0 if dist.x < 0.0 else 1.0
				sprite.flip_h = direcao_ataque < 0.0
				ataque_pendente = true
				ataque_restante = 0.30
				if chefao:
					# Três estágios: disparos, leques, laser alto/baixo e ondas.
					var padrao: Array = [0, 1, 2] if fase == 1 else ([1, 2, 3, 0, 4] if fase == 2 else [2, 4, 1, 3, 1, 0])
					tipo_ataque = int(padrao[rodada % padrao.size()])
					rodada += 1
					ataque_restante = 0.64 if tipo_ataque >= 2 else 0.42
					if tipo_ataque in [2, 3]:
						altura_laser = global_position.y + (-1.0 if tipo_ataque == 2 else 20.0)
						# Linha de aviso acima do chão ou perto dos pés.
						aviso = _linha_laser(Color(1.0, 0.55, 0.25, 0.65), 2.0)
					elif tipo_ataque == 4:
						aviso = _linha_laser(Color(0.9, 0.28, 1.0, 0.65), 2.0, true)
				sprite.play("attack2" if chefao and tipo_ataque >= 2 else "attack")
	for corpo in area.get_overlapping_bodies():
		if corpo.is_in_group("player") and corpo.has_method("receber_dano"):
			corpo.call("receber_dano", 1)

func _ponto_patrulha() -> Vector2:
	var ponto := inicio_patrulha.lerp(fim_patrulha, progresso)
	if raio_planeta > 0.0:
		var dx := ponto.x - centro_planeta.x
		if absf(dx) < raio_planeta:
			var topo := centro_planeta.y - sqrt(maxf(0.0, raio_planeta * raio_planeta - dx * dx))
			ponto.y = minf(ponto.y, topo)
	return ponto - Vector2(0.0, altura_corpo + (14.0 + sin(tempo * 2.0) * 8.0 if voador else 0.0))

func _linha_laser(cor: Color, largura: float, pulso: bool = false) -> Line2D:
	var linha := Line2D.new()
	linha.width = largura
	linha.default_color = cor
	linha.z_index = 12
	get_tree().current_scene.add_child(linha)
	if pulso:
		var pontos := PackedVector2Array()
		for i in range(49):
			pontos.append(global_position + Vector2.from_angle(TAU * float(i) / 48.0) * 100.0)
		linha.points = pontos
	else:
		linha.points = PackedVector2Array([Vector2(global_position.x, altura_laser), Vector2(global_position.x + direcao_ataque * 430.0, altura_laser)])
	return linha

func _disparar(alvo: Vector2, fase_dois: bool) -> void:
	$SomTiro.play()
	var origem := global_position + Vector2(direcao_ataque * (23.0 if chefao else 17.0), -5.0)
	var direcao := (alvo - origem).normalized()
	if direcao.is_zero_approx():
		direcao = Vector2(direcao_ataque, 0)
	if chefao and tipo_ataque in [2, 3, 4]:
		var jogador := get_tree().get_first_node_in_group("player") as Node2D
		var onda := tipo_ataque == 4
		var linha := _linha_laser(Color(0.99, 0.31, 0.72), 8.0, onda)
		var tween := linha.create_tween()
		tween.tween_property(linha, "modulate:a", 0.0, 0.32)
		tween.tween_callback(linha.queue_free)
		if is_instance_valid(jogador):
			var col := jogador.get_node("CollisionShape2D") as CollisionShape2D
			var forma := col.shape as RectangleShape2D
			var dx := (col.global_position.x - global_position.x) * direcao_ataque
			var atingido := col.global_position.distance_to(global_position) <= 110.0 if onda else (dx >= -8.0 and dx <= 430.0 and absf(col.global_position.y - altura_laser) <= forma.size.y / 2.0 + 4.0)
			if atingido:
				jogador.call("receber_dano", 1)
		return
	var angulos: Array = [0.0]
	if chefao and tipo_ataque == 1:
		angulos = [-0.38, -0.19, 0.0, 0.19, 0.38] if fase_dois else [-0.23, 0.0, 0.23]
	for angulo in angulos:
		var bala = PROJETIL.instantiate()
		bala.direcao = direcao.rotated(angulo)
		bala.velocidade = (370.0 if fase == 3 else 310.0) if chefao else 230.0
		bala.dano = 1
		get_tree().current_scene.add_child(bala)
		bala.global_position = origem
		bala.rotation = bala.direcao.angle()
		if chefao:
			bala.modulate = Color(1.0, 0.38, 0.93)

func receber_tiro(dano: int = 80) -> void:
	if morto:
		return
	# Escudo orbital fora da arena: evita derrotar o chefe de muito longe.
	if chefao:
		var jogador := get_tree().get_first_node_in_group("player") as Node2D
		if not is_instance_valid(jogador) or jogador.global_position.distance_to(global_position) > 455.0:
			return
	vida = maxi(0, vida - dano)
	barra.value = vida
	flash = 0.14
	if vida == 0:
		morrer()

func morrer() -> void:
	if morto:
		return
	morto = true
	ataque_pendente = false
	if is_instance_valid(aviso):
		aviso.queue_free()
	Partida.somar(1500 if chefao else 250)
	derrotado.emit()
	barra.hide()
	set_physics_process(false)
	set_deferred("collision_layer", 0)
	area.set_deferred("monitoring", false)
	$SomMorte.play()
	if sprite.sprite_frames.has_animation("death"):
		sprite.play("death")
		await sprite.animation_finished
	else:
		var tween := create_tween()
		tween.tween_property(sprite, "modulate:a", 0.0, 0.25)
		await tween.finished
	queue_free()
