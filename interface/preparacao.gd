class_name Preparacao
extends Control
## Escolha dos dois personagens antes da partida.

signal pronto(configs: Array)
signal ajustar_som
signal editar(time: int, config: Dictionary, nome_salvo: String)

const SALVO := "salvo:"

## Últimas escolhas, mantidas entre partidas para repetir testes.
static var contra_ia := true
static var escolhas: Array[Dictionary] = [{"modelo": "soldado_3"}, {"modelo": "mago_3"}]

var _opcoes: Array[Dictionary] = [{}, {}]
var _modelos: Array[String] = ["", ""]
var _fichas: Array[VBoxContainer] = [null, null]
## Galeria ou criação aberta por cima.
var _aberta: Control
var _aviso := Estilo.rotulo("", 16, Color("ffd9c2"))
var _vitrine := Tabuleiro.new()
var _resumos: Array[Label] = [null, null]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_vitrine)
	_vitrine.preparar_vitrine()
	var cabeca := VBoxContainer.new()
	cabeca.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cabeca.add_theme_constant_override("separation", -4)
	add_child(cabeca)
	cabeca.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	cabeca.offset_top = 22
	for l: Label in [Estilo.titulo("Steel & Mana", 60, Estilo.DESTAQUE), Estilo.titulo("Duelos de aço e magia", 20, Color("f7e6bf"))]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_constant_override("outline_size", 10)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
		cabeca.add_child(l)
	for time in 2:
		var painel := PanelContainer.new()
		painel.custom_minimum_size.x = 350
		painel.add_theme_stylebox_override("panel", Estilo.couro(24))
		add_child(painel)
		painel.add_child(_criar_lado(time))
		painel.anchor_left = time
		painel.anchor_right = time
		painel.anchor_top = 0.5
		painel.anchor_bottom = 0.5
		painel.grow_vertical = Control.GROW_DIRECTION_BOTH
		painel.grow_horizontal = Control.GROW_DIRECTION_END if time == 0 else Control.GROW_DIRECTION_BEGIN
		painel.offset_left = 34 if time == 0 else -34
		painel.offset_right = painel.offset_left
		painel.offset_top = 40
		painel.offset_bottom = 40
	for time in 2:
		_restaurar(time)
	var base := VBoxContainer.new()
	base.add_theme_constant_override("separation", 10)
	add_child(base)
	base.anchor_left = 0.5
	base.anchor_right = 0.5
	base.anchor_top = 1
	base.anchor_bottom = 1
	base.grow_horizontal = Control.GROW_DIRECTION_BOTH
	base.grow_vertical = Control.GROW_DIRECTION_BEGIN
	base.offset_bottom = -34
	base.offset_top = -34
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.add_theme_constant_override("outline_size", 8)
	_aviso.add_theme_color_override("font_outline_color", Color("3a0f08"))
	base.add_child(_aviso)
	var opcao_modo := OptionButton.new()
	opcao_modo.alignment = HORIZONTAL_ALIGNMENT_CENTER
	opcao_modo.add_item("Contra a IA (você é o time Azul)")
	opcao_modo.add_item("Controlar os dois lados")
	opcao_modo.select(0 if contra_ia else 1)
	opcao_modo.item_selected.connect(func(i: int) -> void: contra_ia = i == 0)
	base.add_child(opcao_modo)
	var comecar := Estilo.colorir(Estilo.botao("Começar partida", _comecar), Estilo.DESTAQUE)
	comecar.custom_minimum_size = Vector2(320, 58)
	comecar.add_theme_font_override("font", Estilo.fonte_titulo())
	comecar.add_theme_font_size_override("font_size", 24)
	base.add_child(comecar)
	var som := Estilo.botao("Som", func() -> void: ajustar_som.emit())
	add_child(som)
	som.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	som.grow_horizontal = Control.GROW_DIRECTION_BEGIN


func _criar_lado(time: int) -> Control:
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 10)
	coluna.add_child(Estilo.titulo("Time " + Combate.NOMES_TIME[time], 18, Estilo.TIMES[time].lightened(0.2)))
	_fichas[time] = VBoxContainer.new()
	_fichas[time].add_theme_constant_override("separation", 8)
	coluna.add_child(_fichas[time])
	var trocar := Estilo.colorir(Estilo.botao("Escolher personagem", _abrir_galeria.bind(time)), Estilo.DESTAQUE)
	coluna.add_child(trocar)
	var grade := GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 12)
	grade.add_theme_constant_override("v_separation", 8)
	coluna.add_child(grade)
	_adicionar(grade, time, "arma", "Arma", CorposDB.ARMAS, "")
	_adicionar(grade, time, "armadura", "Armadura", CorposDB.ARMADURAS, "Nenhuma")
	_adicionar(grade, time, "escudo", "Escudo", CorposDB.ESCUDOS, "Nenhum")
	for chave: String in ["arma", "armadura", "escudo"]:
		_opcoes[time][chave].item_selected.connect(func(_i: int) -> void: _atualizar_vitrine())
	_resumos[time] = Estilo.rotulo("", 13, Estilo.APAGADO)
	coluna.add_child(_resumos[time])
	var botoes := HBoxContainer.new()
	botoes.add_theme_constant_override("separation", 8)
	var montar := Estilo.botao("Montar baralho", _montar.bind(time), "Edita as cartas, a classe e o equipamento deste personagem.")
	montar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botoes.add_child(montar)
	botoes.add_child(Estilo.botao("Criar novo", _abrir_criacao.bind(time)))
	coluna.add_child(botoes)
	return coluna


func _adicionar(grade: GridContainer, time: int, chave: String, titulo: String, banco: Dictionary, vazio: String) -> void:
	grade.add_child(Estilo.rotulo(titulo))
	var o := OptionButton.new()
	o.custom_minimum_size.x = 220
	if vazio != "":
		o.add_item(vazio)
		o.set_item_metadata(0, "")
	for id: String in banco:
		o.add_item(banco[id].nome)
		o.set_item_metadata(o.item_count - 1, id)
	grade.add_child(o)
	_opcoes[time][chave] = o


func _selecionar(o: OptionButton, valor: String) -> bool:
	for i in o.item_count:
		if o.get_item_metadata(i) == valor:
			o.select(i)
			return true
	return false


## Nome do personagem salvo, ou "" se for um dos prontos.
static func _nome_salvo(modelo: String) -> String:
	return modelo.trim_prefix(SALVO) if modelo.begins_with(SALVO) else ""


## Configuração do modelo, ou vazia se ele não existir mais.
static func _config(modelo: String) -> Dictionary:
	var nome := _nome_salvo(modelo)
	var banco: Dictionary = PersonagensDB.MODELOS if nome == "" else BaralhosSalvos.todos()
	return banco.get(modelo if nome == "" else nome, {}).duplicate(true)


func _aplicar_modelo(time: int, modelo: String) -> void:
	_modelos[time] = modelo
	var config := _config(modelo)
	for chave: String in ["arma", "armadura", "escudo"]:
		_selecionar(_opcoes[time][chave], config[chave])
	for filho in _fichas[time].get_children():
		filho.queue_free()
	var nome := Estilo.titulo(config.nome, 24 if str(config.nome).length() < 20 else 18, Estilo.DESTAQUE)
	nome.clip_text = true
	_fichas[time].add_child(nome)
	var selos := Estilo.selos_personagem(config)
	selos.alignment = BoxContainer.ALIGNMENT_BEGIN
	_fichas[time].add_child(selos)
	_aviso.text = ""
	_atualizar_vitrine()


## Mostra no cenário o combatente de cada lado e resume os baralhos.
func _atualizar_vitrine() -> void:
	var configs: Array = []
	for time in 2:
		if _modelos[time] == "":
			return
		var config := _config_com_equipamento(time)
		configs.append(config)
		var e := Estatisticas.calcular(config.baralho)
		_resumos[time].text = "%d cartas, %d de vigor" % [e.total, e.vigor]
	_vitrine.mostrar_na_vitrine(configs)


func _restaurar(time: int) -> void:
	var escolha := escolhas[time]
	if _config(escolha.modelo).is_empty():
		escolha = {"modelo": ["soldado_3", "mago_3"][time]}
	_aplicar_modelo(time, escolha.modelo)
	for chave: String in ["arma", "armadura", "escudo"]:
		if escolha.has(chave):
			_selecionar(_opcoes[time][chave], escolha[chave])
	_atualizar_vitrine()


func _guardar() -> void:
	for time in 2:
		escolhas[time].modelo = _modelos[time]
		for chave: String in _opcoes[time]:
			escolhas[time][chave] = _opcoes[time][chave].get_selected_metadata()


func _config_com_equipamento(time: int) -> Dictionary:
	var config := _config(_modelos[time])
	for chave: String in ["arma", "armadura", "escudo"]:
		config[chave] = _opcoes[time][chave].get_selected_metadata()
	return config


func _montar(time: int) -> void:
	_guardar()
	editar.emit(time, _config_com_equipamento(time), _nome_salvo(_modelos[time]))


# --- Escolher e criar ---

func _abrir(tela: Control) -> void:
	_fechar()
	_aberta = tela
	add_child(tela)


func _fechar() -> void:
	if _aberta != null:
		_aberta.queue_free()
		_aberta = null


func _abrir_galeria(time: int) -> void:
	var g := Galeria.criar_para(time, _modelos[time])
	g.fechado.connect(_fechar)
	g.criar.connect(_abrir_criacao.bind(time))
	g.escolhido.connect(func(modelo: String) -> void:
		_fechar()
		_aplicar_modelo(time, modelo))
	g.editar.connect(func(modelo: String, copia: bool) -> void:
		_guardar()
		editar.emit(time, _config(modelo), "" if copia else _nome_salvo(modelo)))
	g.apagado.connect(func(_nome: String) -> void:
		for lado in 2:
			if _config(_modelos[lado]).is_empty():
				_aplicar_modelo(lado, ["soldado_3", "mago_3"][lado]))
	_abrir(g)


func _abrir_criacao(time: int) -> void:
	var c := Criacao.new()
	c.fechado.connect(_fechar)
	c.criado.connect(func(nome: String, montar: bool) -> void:
		_fechar()
		_aplicar_modelo(time, SALVO + nome)
		if montar:
			_montar(time))
	_abrir(c)


func _comecar() -> void:
	var configs: Array = []
	for time in 2:
		var config := _config_com_equipamento(time)
		config.time = time
		config.ia = contra_ia and time == 1
		var erros := Personagem.validar(config)
		if not erros.is_empty():
			_aviso.text = "Time %s: %s%s" % [Combate.NOMES_TIME[time], erros[0], "" if Personagem.excessos(config.baralho).is_empty() else " Ajuste em Montar baralho."]
			return
		configs.append(config)
	if configs[0].nome == configs[1].nome:
		configs[0].nome += " Azul"
		configs[1].nome += " Vermelho"
	_guardar()
	pronto.emit(configs)
