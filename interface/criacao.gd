class_name Criacao
extends Control
## Criação de personagem: nome, classe e nível. O baralho inicial já sai dentro das regras.

signal criado(nome: String, montar: bool)
signal fechado

const DESCRICOES := {
	"soldado": "Luta de perto. Usa Força para golpes, escudo e investidas.",
	"mago": "Luta de longe. Usa Inteligência para magias, controle e proteção.",
}

var classe := "soldado"
var nivel := 1

var _nome := LineEdit.new()
var _sugestao := ""
var _descricao := Estilo.rotulo("", 15)
var _resumo := Estilo.rotulo("", 14, Estilo.APAGADO)
var _erro := Estilo.rotulo("", 14, Color("ff8a78"))
var _retrato := PanelContainer.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dialogo := Estilo.dialogo(self)
	var coluna: VBoxContainer = dialogo.get_meta("coluna")
	coluna.add_child(Estilo.titulo("Criar personagem", 28, Estilo.DESTAQUE))
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 22)
	coluna.add_child(lados)
	_retrato.custom_minimum_size = Vector2(230, 370)
	lados.add_child(_retrato)
	var campos := VBoxContainer.new()
	campos.custom_minimum_size.x = 440
	campos.add_theme_constant_override("separation", 10)
	lados.add_child(campos)

	campos.add_child(Estilo.titulo("Nome", 17))
	_nome.max_length = 28
	_nome.text_changed.connect(func(_t: String) -> void: _erro.text = "")
	campos.add_child(_nome)
	campos.add_child(Estilo.titulo("Classe", 17))
	var linha := _linha(campos)
	var grupo := ButtonGroup.new()
	for id in PersonagensDB.CLASSES:
		var b := _opcao(linha, grupo, PersonagensDB.NOMES_CLASSE[id], Estilo.MOLDURAS[id], id == classe)
		b.pressed.connect(func() -> void:
			classe = id
			_atualizar())
	_descricao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_descricao.custom_minimum_size.y = 42
	campos.add_child(_descricao)
	campos.add_child(Estilo.titulo("Nível", 17))
	linha = _linha(campos)
	grupo = ButtonGroup.new()
	for n in range(1, PersonagensDB.NIVEL_CRIACAO + 1):
		var b := _opcao(linha, grupo, str(n), Estilo.DESTAQUE, n == nivel)
		b.pressed.connect(func() -> void:
			nivel = n
			_atualizar())
	_resumo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_resumo.custom_minimum_size.y = 42
	campos.add_child(_resumo)

	_erro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(_erro)
	linha = _linha(coluna)
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_child(Estilo.colorir(Estilo.botao("Criar e montar baralho", _criar.bind(true)), Estilo.DESTAQUE))
	linha.add_child(Estilo.botao("Criar e usar", _criar.bind(false), "Usa o baralho inicial. Você pode mudá-lo depois."))
	linha.add_child(Estilo.botao("Cancelar", func() -> void: fechado.emit()))
	_atualizar()
	_nome.grab_focus()
	_nome.select_all()


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		fechado.emit()


func _linha(pai: Control) -> HBoxContainer:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	pai.add_child(linha)
	return linha


func _opcao(linha: Control, grupo: ButtonGroup, texto: String, cor: Color, ligada: bool) -> Button:
	var b := Estilo.botao_filtro(texto, cor)
	b.button_group = grupo
	b.button_pressed = ligada
	b.custom_minimum_size.y = 42
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 18)
	linha.add_child(b)
	return b


func _atualizar() -> void:
	# O nome sugerido acompanha a classe até o jogador escrever o seu.
	if _nome.text == _sugestao:
		_sugestao = BaralhosSalvos.nome_livre("Novo " + PersonagensDB.NOMES_CLASSE[classe])
		_nome.text = _sugestao
	_erro.text = ""
	var config := PersonagensDB.inicial(classe, nivel)
	config.nome = _nome.text
	_descricao.text = DESCRICOES[classe]
	var e := Estatisticas.calcular(config.baralho)
	_resumo.text = "Baralho inicial: %d cartas, %d de vigor, sendo %d %s. Habilidades até o nível %d." % [
		e.total, e.vigor, nivel, "melhorada" if nivel == 1 else "melhoradas", nivel]
	for filho in _retrato.get_children():
		filho.queue_free()
	_retrato.add_theme_stylebox_override("panel", Estilo.caixa(Estilo.MOLDURAS[classe].darkened(0.75), Estilo.MOLDURAS[classe], 2, 4, 6))
	var estudio := Tabuleiro.estudio_de(Personagem.criar(config), classe, Vector2i(460, 740), Vector3(0, 0.82, 0.03), 1.8)
	_retrato.add_child(estudio)
	_retrato.add_child(Estilo.imagem(estudio.get_texture(), Vector2(222, 362), false))


func _criar(montar: bool) -> void:
	var nome := _nome.text.strip_edges()
	_erro.text = BaralhosSalvos.motivo_nome(nome)
	if _erro.text != "":
		return
	var config := PersonagensDB.inicial(classe, nivel)
	config.nome = nome
	if BaralhosSalvos.salvar(config):
		criado.emit(nome, montar)
	else:
		_erro.text = "Não foi possível salvar o arquivo."
