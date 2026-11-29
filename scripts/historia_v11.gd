extends Control

const IMAGENS = [preload("res://sprites/historiafinal/img1.png"), preload("res://sprites/historiafinal/img2.png"), preload("res://sprites/historiafinal/img3.png"), preload("res://sprites/historiafinal/img4.png"), preload("res://sprites/historiafinal/img5.png"), preload("res://sprites/historiafinal/img6.png")]
const TITULOS = ["01 / UM NOVO SINAL", "02 / A ESCOLHA", "03 / A ARMADILHA", "04 / KRYTON", "05 / A REVELAÇÃO", "06 / TRANSMISSÃO INTERCEPTADA"]
const NARRACAO = [
	"Depois de escapar da base invadida e atravessar o espaço, Bob finalmente encontra abrigo. Três astronautas o recebem. Pela primeira vez, voltar para casa parece possível.",
	"Três portais ligam aquela estação a bases em planetas diferentes. Um deles promete levá-lo de volta à Terra. Bob não hesita.",
	"A passagem para a Terra era uma miragem. O chão desaparece sob seus pés e uma força desconhecida o arrasta para um vórtice. Era uma armadilha.",
	"Bob desperta em Kryton, um planeta de horizontes violetas. A estação ficou para trás. Agora, sozinho em território desconhecido, ele precisa sobreviver.",
	"Enquanto isso, na estação, os três astronautas retiram os capacetes. Nunca foram humanos. A base que parecia segura fazia parte da emboscada.",
	"Uma transmissão chega ao líder alienígena: 'O alvo chegou a Kryton. A operação foi concluída.' Do outro lado do holograma, a resposta é breve: 'Iniciem a próxima fase.'"
]
var indice: int = 0
var tempo_quadro: float = 0.0
var transicao: bool = false
@onready var cena_imagem: TextureRect = $Imagem
@onready var titulo_cena: Label = $Titulo
@onready var narracao: Label = $Narracao
@onready var progresso: Label = $Progresso
@onready var cortina: ColorRect = $Cortina
@onready var botao_avancar: Button = $Avancar
@onready var musica_camadas: Array[AudioStreamPlayer] = [$Trilha1, $Trilha2, $Trilha3]

func _ready() -> void:
	Musica.stop()
	for som in musica_camadas:
		var trilha := som.stream as AudioStreamOggVorbis
		trilha.loop = true
		som.play()
	_mostrar_quadro()
	botao_avancar.grab_focus()

func _mostrar_quadro() -> void:
	transicao = true
	tempo_quadro = 0.0
	cena_imagem.texture = IMAGENS[indice]
	titulo_cena.text = TITULOS[indice]
	narracao.text = NARRACAO[indice]
	narracao.visible_characters = 0
	progresso.text = "%02d / 06   •   ESPAÇO" % (indice + 1)
	botao_avancar.text = "CONTINUAR  ›" if indice == 5 else "AVANÇAR  ›"
	var mix: Array = [[-16.0, -55.0, -60.0], [-14.0, -35.0, -60.0], [-13.0, -18.0, -28.0], [-14.0, -15.0, -32.0], [-12.0, -13.0, -17.0], [-10.0, -11.0, -10.0]]
	for i in range(musica_camadas.size()):
		create_tween().tween_property(musica_camadas[i], "volume_db", mix[indice][i], 1.2)
	var tween := create_tween()
	tween.tween_property(cortina, "modulate:a", 0.0, 0.65)
	await tween.finished
	transicao = false

func _avancar_historia() -> void:
	if transicao:
		return
	if narracao.visible_characters != -1 and narracao.visible_characters < narracao.text.length():
		narracao.visible_characters = -1
		tempo_quadro = maxf(tempo_quadro, 4.0)
		return
	if indice == IMAGENS.size() - 1:
		_fim_historia()
		return
	transicao = true
	var tween := create_tween()
	tween.tween_property(cortina, "modulate:a", 1.0, 0.48)
	await tween.finished
	indice += 1
	_mostrar_quadro()

func _fim_historia() -> void:
	if transicao:
		return
	transicao = true
	var tween := create_tween().set_parallel(true)
	tween.tween_property(cortina, "modulate:a", 1.0, 0.70)
	for som in musica_camadas:
		tween.tween_property(som, "volume_db", -60.0, 0.70)
	await tween.finished
	get_tree().change_scene_to_file("res://scenes/kryon_v9.tscn")

func _process(delta: float) -> void:
	if not transicao:
		tempo_quadro += delta
		if narracao.visible_characters != -1:
			narracao.visible_characters = mini(narracao.text.length(), int(tempo_quadro * 48.0))
		if tempo_quadro > 11.5:
			_avancar_historia()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_SPACE or event.physical_keycode == KEY_RIGHT:
			_avancar_historia()
			get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_ESCAPE:
			_fim_historia()
