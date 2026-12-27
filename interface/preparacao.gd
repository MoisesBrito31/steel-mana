class_name Preparacao
extends Control
## Escolha dos dois personagens, ou do herói e do grupo de monstros, antes da partida.

signal pronto(configs: Array, mapa: String)
signal ajustar_som
signal editar(time: int, config: Dictionary, nome_salvo: String)

const SALVO := "salvo:"

## Últimas escolhas, mantidas entre partidas para repetir testes.
static var contra_ia := true
static var contra_monstros := false
## Quantos de cada monstro, na ordem de MonstrosDB.FICHAS.
static var grupo := {"lobo": 3}
static var escolhas: Array[Dictionary] = [{"modelo": "soldado_3"}, {"modelo": "mago_3"}]

var _opcoes: Array[Dictionary] = [{}, {}]
var _modelos: Array[String] = ["", ""]
var _fichas: Array[VBoxContainer] = [null, null]
## Galeria ou criação aberta por cima.
var _aberta: Control
var _aviso := Estilo.rotulo("", 16, Color("ffd9c2"))
var _vitrine := Tabuleiro.new()
var _resumos: Array[Label] = [null, null]
## Lado direito: o segundo personagem ou os monstros.
var _rival: Control
var _monstros: Control
var _abas: Array[Button] = []
var _prontos := OptionButton.new()
var _contadores := {}
var _ficha_encontro := VBoxContainer.new()
var _opcao_modo := OptionButton.new()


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
		var lado := _criar_lado(time)
		if time == 0:
			painel.add_child(lado)
		else:
			_rival = lado
			_monstros = _criar_monstros()
			var coluna := VBoxContainer.new()
			coluna.add_theme_constant_override("separation", 10)
			painel.add_child(coluna)
			for no: Control in [_criar_abas(), _rival, _monstros]:
				coluna.add_child(no)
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
	_opcao_modo.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_opcao_modo.add_item("Contra a IA (você é o time Azul)")
	_opcao_modo.add_item("Controlar os dois lados")
	_opcao_modo.select(0 if contra_ia else 1)
	_opcao_modo.item_selected.connect(func(i: int) -> void: contra_ia = i == 0)
	base.add_child(_opcao_modo)
	var comecar := Estilo.colorir(Estilo.botao("Começar partida", _comecar), Estilo.DESTAQUE)
	comecar.custom_minimum_size = Vector2(320, 58)
	comecar.add_theme_font_override("font", Estilo.fonte_titulo())
	comecar.add_theme_font_size_override("font_size", 24)
	base.add_child(comecar)
	_mostrar_modo()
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


## Alterna o adversário entre um personagem e um grupo de monstros.
func _criar_abas() -> Control:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 6)
	var juntos := ButtonGroup.new()
	for i in 2:
		var b := Estilo.botao_filtro(["Personagem", "Monstros"][i], Color("b4536a"))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.button_group = juntos
		b.pressed.connect(func() -> void:
			contra_monstros = i == 1
			_mostrar_modo())
		_abas.append(b)
		linha.add_child(b)
	return linha


func _criar_monstros() -> Control:
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 6)
	_prontos.add_item("Grupo próprio")
	for id: String in MonstrosDB.ENCONTROS:
		_prontos.add_item("%s (nível %d)" % [MonstrosDB.ENCONTROS[id].nome, MonstrosDB.ENCONTROS[id].nivel])
		_prontos.set_item_metadata(-1, id)
	_prontos.item_selected.connect(func(i: int) -> void:
		if i > 0:
			grupo.clear()
			for id: String in MonstrosDB.ENCONTROS[_prontos.get_item_metadata(i)].monstros:
				grupo[id] = grupo.get(id, 0) + 1
		_atualizar_monstros())
	coluna.add_child(_prontos)
	for id: String in MonstrosDB.FICHAS:
		coluna.add_child(_criar_contador(id))
	_ficha_encontro.add_theme_constant_override("separation", 4)
	# Altura fixa: o painel é centralizado, e os botões não podem sair do lugar entre um clique e outro.
	_ficha_encontro.custom_minimum_size.y = 172
	coluna.add_child(_ficha_encontro)
	return coluna


func _criar_contador(id: String) -> Control:
	var ficha: Dictionary = MonstrosDB.FICHAS[id]
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 6)
	linha.tooltip_text = "%d de vida\n%s" % [ficha.vida, "\n".join(_textos_tracos([id]))]
	var nome := Estilo.titulo(ficha.nome, 15)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(nome)
	linha.add_child(Estilo.rotulo("nv. %d" % ficha.nivel, 12, Estilo.APAGADO))
	var menos := Estilo.botao_filtro("−", Color("b4536a"))
	var mais := Estilo.botao_filtro("+", Color("b4536a"))
	var numero := Estilo.titulo("0", 18, Estilo.DESTAQUE)
	numero.custom_minimum_size.x = 20
	numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for par: Array in [[menos, -1], [mais, 1]]:
		par[0].toggle_mode = false
		par[0].pressed.connect(func() -> void:
			grupo[id] = grupo.get(id, 0) + par[1]
			_atualizar_monstros())
	for no: Control in [menos, numero, mais]:
		linha.add_child(no)
	_contadores[id] = {"menos": menos, "mais": mais, "numero": numero}
	return linha


func _ids_grupo() -> Array:
	var ids: Array = []
	for id: String in MonstrosDB.FICHAS:
		for i in grupo.get(id, 0):
			ids.append(id)
	return ids


func _textos_tracos(ids: Array) -> Array:
	var textos: Array = []
	for id: String in ids:
		for traco: String in MonstrosDB.FICHAS[id].tracos:
			var texto := "%s: %s" % [MonstrosDB.TRACOS[traco].nome, MonstrosDB.TRACOS[traco].texto]
			if not texto in textos:
				textos.append(texto)
	return textos


func _atualizar_monstros() -> void:
	_aviso.text = ""
	var ids := _ids_grupo()
	for id: String in _contadores:
		var quantos: int = grupo.get(id, 0)
		_contadores[id].numero.text = str(quantos)
		_contadores[id].numero.modulate.a = 1.0 if quantos > 0 else 0.4
		_contadores[id].menos.disabled = quantos == 0
		_contadores[id].mais.disabled = ids.size() >= Balanceamento.TIME_MAXIMO
	for filho in _ficha_encontro.get_children():
		_ficha_encontro.remove_child(filho)
		filho.queue_free()
	var texto := "%d de no máximo %d monstros." % [ids.size(), Balanceamento.TIME_MAXIMO]
	_prontos.select(0)
	for i in range(1, _prontos.item_count):
		var dados: Dictionary = MonstrosDB.ENCONTROS[_prontos.get_item_metadata(i)]
		if dados.monstros == ids:
			_prontos.select(i)
			texto = dados.texto
	_ficha_encontro.add_child(_paragrafo(texto, 14, Estilo.TEXTO))
	for linha: String in _textos_tracos(ids):
		_ficha_encontro.add_child(_paragrafo(linha, 12, Estilo.APAGADO))
	_atualizar_vitrine()


func _paragrafo(texto: String, tamanho: int, cor: Color) -> Label:
	var l := Estilo.rotulo(texto, tamanho, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 290
	return l


func _mostrar_modo() -> void:
	_aviso.text = ""
	_rival.visible = not contra_monstros
	_monstros.visible = contra_monstros
	# Os monstros são sempre da IA.
	_opcao_modo.visible = not contra_monstros
	_abas[int(contra_monstros)].button_pressed = true
	if contra_monstros:
		_atualizar_monstros()
	else:
		_atualizar_vitrine()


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
	_vitrine.mostrar_na_vitrine([configs[0]] + MonstrosDB.configs_de(_ids_grupo()) if contra_monstros else configs)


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
	for time in (1 if contra_monstros else 2):
		var config := _config_com_equipamento(time)
		config.time = time
		config.ia = contra_ia and time == 1
		var erros := Personagem.validar(config)
		if not erros.is_empty():
			_aviso.text = "Time %s: %s%s" % [Combate.NOMES_TIME[time], erros[0], "" if Personagem.excessos(config.baralho).is_empty() else " Ajuste em Montar baralho."]
			return
		configs.append(config)
	if contra_monstros:
		var ids := _ids_grupo()
		if ids.is_empty():
			_aviso.text = "Escolha pelo menos um monstro."
			return
		_guardar()
		pronto.emit(configs + MonstrosDB.configs_de(ids), MonstrosDB.mapa_de(ids))
		return
	if configs[0].nome == configs[1].nome:
		configs[0].nome += " Azul"
		configs[1].nome += " Vermelho"
	_guardar()
	pronto.emit(configs, "arena")
