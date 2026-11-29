extends Node

const ACOES = ["esquerda", "direita", "pular", "abaixar", "atirar", "interagir"]
const ARQUIVO = "user://controles_space_fragments.cfg"
var iniciar_configuracao: bool = false

func _ready() -> void:
	restaurar(false)
	var cfg := ConfigFile.new()
	if cfg.load(ARQUIVO) == OK:
		for acao in ACOES:
			if cfg.has_section_key("teclas", acao):
				var eventos: Variant = cfg.get_value("teclas", acao)
				if eventos is Array and not eventos.is_empty():
					InputMap.action_erase_events(acao)
					for evento in eventos:
						if evento is InputEvent:
							InputMap.action_add_event(acao, evento)
		Partida.ajustar_volume(float(cfg.get_value("audio", "volume", 1.0)))

func _tecla(codigo: Key) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = codigo
	return ev

func restaurar(gravar: bool = true) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	var padrao = [[_tecla(KEY_A), _tecla(KEY_LEFT)], [_tecla(KEY_D), _tecla(KEY_RIGHT)], [_tecla(KEY_SPACE)], [_tecla(KEY_S), _tecla(KEY_DOWN)], [mouse], [_tecla(KEY_E)]]
	for i in range(ACOES.size()):
		var acao: String = ACOES[i]
		if not InputMap.has_action(acao):
			InputMap.add_action(acao)
		InputMap.action_erase_events(acao)
		for evento in padrao[i]:
			InputMap.action_add_event(acao, evento)
	if gravar:
		salvar()

func nome_evento(evento: InputEvent) -> String:
	if evento is InputEventKey:
		return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(evento.physical_keycode))
	if evento is InputEventMouseButton:
		return "Mouse esquerdo" if evento.button_index == MOUSE_BUTTON_LEFT else "Mouse direito"
	return evento.as_text()

func nome_acao(acao: String) -> String:
	var nomes: PackedStringArray = []
	for ev in InputMap.action_get_events(acao):
		nomes.append(nome_evento(ev))
	return " / ".join(nomes)

func trocar(acao: String, evento: InputEvent) -> bool:
	for outra in ACOES:
		if outra != acao and InputMap.action_has_event(outra, evento):
			return false
	InputMap.action_erase_events(acao)
	InputMap.action_add_event(acao, evento)
	salvar()
	return true

func salvar() -> void:
	var cfg := ConfigFile.new()
	for acao in ACOES:
		cfg.set_value("teclas", acao, InputMap.action_get_events(acao))
	cfg.set_value("audio", "volume", Partida.volume)
	cfg.save(ARQUIVO)
