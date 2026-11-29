extends Control

@export_enum("menu", "dificuldade", "game_over", "kryon", "briefing", "creditos") var modo: String = "menu"

func _ready() -> void:
	Musica.tocar_menu()
	if modo == "game_over":
		$Status.text = "As cinco vidas acabaram.\n%s  •  PONTUAÇÃO FINAL  %06d" % [Partida.nome_dificuldade(), Partida.pontos]
	elif modo == "kryon":
		$Status.text = "A verdadeira missão começa agora.\nVIDAS  %d/5     •     PONTOS  %06d" % [Partida.vidas, Partida.pontos]

func _menu() -> void:
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func _jogar() -> void:
	Controles.iniciar_configuracao = true
	get_tree().change_scene_to_file("res://scenes/controles_v11.tscn")

func _configurar() -> void:
	Controles.iniciar_configuracao = false
	get_tree().change_scene_to_file("res://scenes/controles_v11.tscn")

func _voltar_controles() -> void:
	_jogar()

func _creditos() -> void:
	get_tree().change_scene_to_file("res://scenes/creditos_v11.tscn")

func _sair() -> void:
	get_tree().quit()

func _nivel0() -> void:
	_iniciar(0)

func _nivel1() -> void:
	_iniciar(1)

func _nivel2() -> void:
	_iniciar(2)

func _iniciar(nivel: int) -> void:
	Partida.iniciar(nivel)
	get_tree().change_scene_to_file("res://scenes/introducao.tscn")

func _kryton() -> void:
	get_tree().change_scene_to_file("res://scenes/briefing_kryon_v9.tscn")
