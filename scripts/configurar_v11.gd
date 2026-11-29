extends Control

var capturando: String = ""

func _ready() -> void:
	Musica.tocar_menu()
	for acao in Controles.ACOES:
		var botao := get_node(acao) as Button
		botao.pressed.connect(_capturar.bind(acao))
	$Volume.value = Partida.volume
	$Volume.value_changed.connect(_volume)
	$Continuar.text = "CONTINUAR" if Controles.iniciar_configuracao else "SALVAR"
	_atualizar()

func _capturar(acao: String) -> void:
	capturando = acao
	$Mensagem.text = "Pressione uma tecla ou botão do mouse. Esc cancela."
	_atualizar()

func _atualizar() -> void:
	for acao in Controles.ACOES:
		var botao := get_node(acao) as Button
		botao.text = "Pressione..." if acao == capturando else Controles.nome_acao(acao)

func _input(event: InputEvent) -> void:
	if capturando.is_empty():
		return
	var novo: InputEvent
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			capturando = ""
			$Mensagem.text = "Alteração cancelada."
			_atualizar()
			get_viewport().set_input_as_handled()
			return
		var tecla := InputEventKey.new()
		tecla.physical_keycode = event.physical_keycode
		novo = tecla
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		# Mouse permitido para disparo; outros movimentos usam teclado.
		if capturando != "atirar":
			return
		var mouse := InputEventMouseButton.new()
		mouse.button_index = event.button_index
		novo = mouse
	else:
		return
	get_viewport().set_input_as_handled()
	if Controles.trocar(capturando, novo):
		capturando = ""
		$Mensagem.text = "Comando salvo."
	else:
		$Mensagem.text = "Este comando já está em uso. Escolha outro."
	_atualizar()

func _volume(valor: float) -> void:
	Partida.ajustar_volume(valor)
	Controles.salvar()

func _restaurar() -> void:
	capturando = ""
	Controles.restaurar()
	$Mensagem.text = "Controles originais restaurados."
	_atualizar()

func _voltar() -> void:
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func _continuar() -> void:
	Controles.salvar()
	if Controles.iniciar_configuracao:
		get_tree().change_scene_to_file("res://scenes/dificuldade_v10.tscn")
	else:
		_voltar()
