class_name TelaSaves
extends Control
## Campanhas guardadas: continuar, apagar ou começar outra.

signal escolhida(campanha: Campanha)
signal fechado

var _lista := VBoxContainer.new()
var _nome := LineEdit.new()
var _erro := Estilo.rotulo("", 14, Color("ff8a78"))
## Arquivo cujo botão de apagar já foi clicado uma vez.
var _apagando := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var janela := Estilo.dialogo(self)
	var coluna: VBoxContainer = janela.get_meta("coluna")
	coluna.custom_minimum_size.x = 700
	var topo := HBoxContainer.new()
	coluna.add_child(topo)
	var titulo := Estilo.titulo("Campanhas", 28, Estilo.DESTAQUE)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(titulo)
	topo.add_child(Estilo.botao("Voltar", func() -> void: fechado.emit()))
	var rolagem := ScrollContainer.new()
	rolagem.custom_minimum_size.y = 380
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	coluna.add_child(rolagem)
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 8)
	rolagem.add_child(_lista)
	coluna.add_child(Estilo.titulo("Nova campanha", 18))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	coluna.add_child(linha)
	_nome.placeholder_text = "Nome da sua guilda"
	_nome.max_length = 28
	_nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nome.text_submitted.connect(func(_t: String) -> void: _comecar())
	linha.add_child(_nome)
	linha.add_child(Estilo.colorir(Estilo.botao("Começar", _comecar), Estilo.DESTAQUE))
	coluna.add_child(_erro)
	_mostrar()


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		fechado.emit()


func _mostrar() -> void:
	for filho in _lista.get_children():
		_lista.remove_child(filho)
		filho.queue_free()
	var guardadas := Campanha.guardadas()
	if guardadas.is_empty():
		_lista.add_child(Estilo.rotulo("Nenhuma campanha guardada ainda.", 16, Estilo.APAGADO))
	for g: Dictionary in guardadas:
		_lista.add_child(_criar_linha(g))


func _criar_linha(g: Dictionary) -> Control:
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", Estilo.caixa(Color("2a1b10"), Estilo.BORDA, 1, 10, 5))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	painel.add_child(linha)
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.add_theme_constant_override("separation", 2)
	linha.add_child(textos)
	var legivel: bool = not g.has("ilegivel")
	textos.add_child(Estilo.titulo(g.nome if legivel else "Arquivo ilegível: " + g.arquivo, 19, Estilo.DESTAQUE if legivel else Color("ff9a86")))
	if legivel:
		textos.add_child(Estilo.rotulo("Dia %d, %d de ouro, %d %s, %d %s%s" % [g.dia, g.ouro, g.herois, "aventureiro" if g.herois == 1 else "aventureiros",
			g.selados, "calabouço selado" if g.selados == 1 else "calabouços selados", ". Em expedição" if g.viajando else ""], 14))
		if g.falida:
			textos.add_child(Estilo.rotulo("Fim de jogo: a guilda faliu", 14, Color("ff9a86")))
	textos.add_child(Estilo.rotulo("Jogada em " + _data(g.quando), 12, Estilo.APAGADO))
	if _apagando == g.arquivo:
		linha.add_child(Estilo.botao("Manter", func() -> void:
			_apagando = ""
			_mostrar()))
		linha.add_child(Estilo.colorir(Estilo.botao("Apagar de vez", func() -> void:
			_apagando = ""
			_erro.text = "" if Campanha.apagar(g.arquivo) else "Não foi possível apagar o arquivo."
			_mostrar()), Color("b43a2a")))
	else:
		linha.add_child(Estilo.botao("Apagar", func() -> void:
			_apagando = g.arquivo
			_mostrar()))
		if legivel:
			linha.add_child(Estilo.colorir(Estilo.botao("Ver o fim" if g.falida else "Continuar", func() -> void:
				var c := Campanha.carregar(g.arquivo)
				if c == null:
					_erro.text = "Não foi possível abrir esta campanha."
					_mostrar()
				else:
					escolhida.emit(c)), Estilo.DESTAQUE))
	return painel


static func _data(quando: int) -> String:
	var d := Time.get_datetime_dict_from_unix_time(quando + int(Time.get_time_zone_from_system().bias) * 60)
	return "%02d/%02d/%d às %02d:%02d" % [d.day, d.month, d.year, d.hour, d.minute]


func _comecar() -> void:
	var c := Campanha.nova()
	var nome := _nome.text.strip_edges()
	c.nome = nome if nome != "" else "Campanha de " + _data(int(Time.get_unix_time_from_system())).left(10)
	if c.salvar():
		escolhida.emit(c)
	else:
		_erro.text = "Não foi possível guardar a campanha no disco."
