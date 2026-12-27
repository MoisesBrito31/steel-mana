class_name Cidade
extends Control
## A cidade: cada prédio abre um local. O portão leva ao mapa da região.

const PREDIOS := {
	"guilda": ["Guilda", Vector2(395, 285), "Contrate, equipe e dispense aventureiros."],
	"treino": ["Centro de Treinamento", Vector2(800, 285), "Suba de nível e aprenda habilidades."],
	"mercado": ["Mercado", Vector2(600, 410), "Venda o que trouxe e compre equipamentos."],
	"enfermaria": ["Enfermaria", Vector2(395, 505), "Cuide de quem caiu."],
	"portao": ["Portão", Vector2(600, 650), "Saia para os calabouços."],
}

var _tela: TelaCampanha
var _local: Control


static func criar(tela: TelaCampanha) -> Cidade:
	var c := Cidade.new()
	c._tela = tela
	return c


func _ready() -> void:
	size = TelaCampanha.PALCO
	var fundo := Estilo.imagem(TelaCampanha.arte("cidade"), TelaCampanha.PALCO)
	add_child(fundo)
	for id: String in PREDIOS:
		var dados: Array = PREDIOS[id]
		add_child(TelaCampanha.marco(id, dados[1], Vector2(90, 140), dados[0] + _contagem(id), abrir.bind(id), dados[2]))
	if _tela.campanha.herois.is_empty():
		var dica := PanelContainer.new()
		dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dica.add_theme_stylebox_override("panel", Estilo.pergaminho(18))
		dica.add_child(Estilo.rotulo("Comece pela Guilda: contrate aventureiros.\nDepois, saia pelo Portão.", 16, Estilo.TINTA))
		add_child(dica)
		dica.position = Vector2(24, 76)
	if _tela.local_aberto != "":
		abrir(_tela.local_aberto)


func _contagem(id: String) -> String:
	var n := 0
	match id:
		"enfermaria": n = _tela.campanha.herois.filter(func(h: Dictionary) -> bool: return h.caido and h.ocupado.is_empty()).size()
	return " (%d)" % n if n > 0 else ""


func lugar_aberto() -> String:
	return "" if _local == null else _local.id


func abrir(id: String) -> void:
	_tela.local_aberto = ""
	if id == "portao":
		_tela.trocar(Regiao.criar(_tela))
		return
	if _local != null:
		_local.queue_free()
	_local = Local.criar(_tela, id)
	_local.fechado.connect(func() -> void: _tela.atualizar())
	add_child(_local)
