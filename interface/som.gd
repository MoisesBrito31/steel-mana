class_name Som
extends Node
## Efeitos sonoros, música e ambiente. Os arquivos ficam em arte/sons; um .ogg com o mesmo nome tem preferência.

## Guarda também as outras opções do jogador.
const ARQUIVO := "user://som.cfg"
const CANAIS := ["Efeitos", "Musica"]

static var volumes := {"Efeitos": 0.8, "Musica": 0.45}
static var _eu: Som

var _vozes: Array[AudioStreamPlayer] = []
var _proxima := 0
var _carregados := {}


func _ready() -> void:
	_eu = self
	for canal: String in CANAIS:
		if AudioServer.get_bus_index(canal) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, canal)
	var config := ConfigFile.new()
	if config.load(ARQUIVO) == OK:
		for canal: String in CANAIS:
			volumes[canal] = clampf(float(config.get_value("volume", canal, volumes[canal])), 0.0, 1.0)
		Tabuleiro.velocidade = clampf(float(config.get_value("combate", "velocidade", Tabuleiro.velocidade)), 0.5, 3.0)
		Tabuleiro.aproximar = bool(config.get_value("combate", "aproximar", Tabuleiro.aproximar))
	for canal: String in CANAIS:
		_aplicar(canal)
	for i in 14:
		var voz := AudioStreamPlayer.new()
		voz.bus = "Efeitos"
		add_child(voz)
		_vozes.append(voz)
	for par: Array in [["musica", 0.0], ["ambiente", -4.0]]:
		var fundo := AudioStreamPlayer.new()
		fundo.bus = "Musica"
		fundo.volume_db = par[1]
		fundo.stream = _abrir(par[0], true)
		add_child(fundo)
		fundo.play()


func _abrir(nome: String, laco := false) -> AudioStream:
	if not _carregados.has(nome):
		var som: AudioStream = null
		for extensao: String in ["ogg", "wav"]:
			var caminho := "res://arte/sons/%s.%s" % [nome, extensao]
			if ResourceLoader.exists(caminho):
				som = load(caminho)
				break
		if som == null:
			push_warning("Som não encontrado: " + nome)
		elif laco and som is AudioStreamWAV:
			som.loop_mode = AudioStreamWAV.LOOP_FORWARD
			som.loop_begin = 0
			som.loop_end = int(som.get_length() * som.mix_rate)
		elif laco and som is AudioStreamOggVorbis:
			som.loop = true
		_carregados[nome] = som
	return _carregados[nome]


## variacao: muda um pouco o tom a cada vez, para sons repetidos não soarem iguais.
static func tocar(nome: String, variacao := 0.06, volume := 0.0) -> void:
	if _eu == null or not is_instance_valid(_eu) or volumes.Efeitos <= 0.0:
		return
	var som := _eu._abrir(nome)
	if som == null:
		return
	var voz := _eu._vozes[_eu._proxima]
	_eu._proxima = (_eu._proxima + 1) % _eu._vozes.size()
	voz.stream = som
	voz.pitch_scale = 1.0 + randf_range(-variacao, variacao)
	voz.volume_db = volume
	voz.play()


static func mudar_volume(canal: String, valor: float) -> void:
	volumes[canal] = valor
	_aplicar(canal)


static func guardar() -> void:
	var config := ConfigFile.new()
	for canal: String in CANAIS:
		config.set_value("volume", canal, volumes[canal])
	config.set_value("combate", "velocidade", Tabuleiro.velocidade)
	config.set_value("combate", "aproximar", Tabuleiro.aproximar)
	config.save(ARQUIVO)


static func _aplicar(canal: String) -> void:
	var i := AudioServer.get_bus_index(canal)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, volumes[canal])))
		AudioServer.set_bus_mute(i, volumes[canal] <= 0.0)
