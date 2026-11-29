extends Node
signal pontos_alterados(valor: int)
var vidas: int = 5
var pontos: int = 0
var volume: float = 1.0
const FACIL = 0
const MEDIO = 1
const DIFICIL = 2
const NOMES = ["FÁCIL", "MÉDIO", "DIFÍCIL"]
var dificuldade: int = MEDIO
var mapa_atual: int = 1

func iniciar(modo: int = MEDIO) -> void:
	dificuldade = clampi(modo, FACIL, DIFICIL)
	mapa_atual = 1
	vidas = 5
	pontos = 0
	pontos_alterados.emit(pontos)

func entrar_mapa(numero: int) -> void:
	if numero != mapa_atual:
		if dificuldade != DIFICIL:
			vidas = 5
		mapa_atual = numero

func nome_dificuldade() -> String:
	return NOMES[dificuldade]

func somar(valor: int) -> void:
	pontos += valor
	pontos_alterados.emit(pontos)

func ajustar_volume(valor: float) -> void:
	volume = valor
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(valor, 0.001)))
	AudioServer.set_bus_mute(0, valor <= 0.0)
