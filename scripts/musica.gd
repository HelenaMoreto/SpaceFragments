extends AudioStreamPlayer

const MENU = preload("res://sons/orbita_profunda_v8.ogg")
const ESPACO = preload("res://sons/Versao_11/warped_vehicles.ogg")

func _ready() -> void:
	tocar_menu()

func _tocar(trilha: AudioStreamOggVorbis) -> void:
	if stream == trilha and playing:
		return
	stop()
	stream = trilha
	trilha.loop = true
	play()

func tocar_menu() -> void:
	_tocar(MENU)

func tocar_espaco() -> void:
	_tocar(ESPACO)
