class_name Preparacao
extends Control
## Escolha dos times antes da partida: até três personagens de cada lado, ou um grupo de monstros contra você.

signal pronto(configs: Array, mapa: String)
signal ajustar_som
signal campanha
signal editar(time: int, config: Dictionary, nome_salvo: String)

const SALVO := "salvo:"
const PADRAO: Array[String] = ["soldado_3", "mago_3"]
const EQUIPAMENTO: Array[String] = ["arma", "armadura", "escudo"]

## Últimas escolhas, mantidas entre partidas para repetir testes.
static var contra_ia := true
static var contra_monstros := false
## Quantos de cada monstro, na ordem de MonstrosDB.FICHAS.
static var grupo := {"lobo": 3}
## Versão de todos os monstros do grupo: "", "elite" ou "corrompido".
static var versao := ""
## Estilo do campo em MapasDB, ou "" para sortear.
static var campo := ""
## Personagens de cada time: {modelo, arma, armadura, escudo}. Sem o equipamento, vale o do modelo.
static var equipes: Array[Array] = [[{"modelo": "soldado_3"}], [{"modelo": "mago_3"}]]
## Qual personagem de cada time está aberto no painel. Igual ao tamanho do time enquanto um novo é escolhido.
static var abertos: Array[int] = [0, 0]

var _opcoes: Array[Dictionary] = [{}, {}]
var _fichas: Array[VBoxContainer] = [null, null]
## Galeria ou criação aberta por cima.
var _aberta: Control
var _aviso := Estilo.rotulo("", 16, Color("ffd9c2"))
var _vitrine := Tabuleiro.new()
var _resumos: Array[Label] = [null, null]
var _titulos: Array[Label] = [null, null]
var _vagas: Array[HBoxContainer] = [null, null]
var _tirar: Array[Button] = [null, null]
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
		_conferir(time)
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
	var campos := OptionButton.new()
	campos.alignment = HORIZONTAL_ALIGNMENT_CENTER
	for id: String in [""] + MapasDB.ESTILOS.keys():
		campos.add_item("Campo: sorteado" if id == "" else "Campo: " + MapasDB.nome(id))
		campos.set_item_metadata(-1, id)
	_selecionar(campos, campo)
	campos.item_selected.connect(func(i: int) -> void: campo = campos.get_item_metadata(i))
	base.add_child(campos)
	var comecar := Estilo.colorir(Estilo.botao("Começar partida", _comecar), Estilo.DESTAQUE)
	comecar.custom_minimum_size = Vector2(320, 58)
	comecar.add_theme_font_override("font", Estilo.fonte_titulo())
	comecar.add_theme_font_size_override("font_size", 24)
	base.add_child(comecar)
	var campanha_b := Estilo.colorir(Estilo.botao("Campanha", func() -> void: campanha.emit()), Color("8fae5a"))
	campanha_b.custom_minimum_size.y = 50
	campanha_b.add_theme_font_size_override("font_size", 21)
	base.add_child(campanha_b)
	_mostrar_modo()
	var som := Estilo.botao("Opções", func() -> void: ajustar_som.emit())
	add_child(som)
	som.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	som.grow_horizontal = Control.GROW_DIRECTION_BEGIN


func _criar_lado(time: int) -> Control:
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 10)
	_titulos[time] = Estilo.titulo("", 18, Estilo.TIMES[time].lightened(0.2))
	coluna.add_child(_titulos[time])
	_vagas[time] = HBoxContainer.new()
	_vagas[time].add_theme_constant_override("separation", 6)
	_vagas[time].custom_minimum_size.y = 72
	coluna.add_child(_vagas[time])
	_fichas[time] = VBoxContainer.new()
	_fichas[time].add_theme_constant_override("separation", 8)
	coluna.add_child(_fichas[time])
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	coluna.add_child(linha)
	var trocar := Estilo.colorir(Estilo.botao("Trocar personagem", func() -> void: _abrir_galeria(time, abertos[time])), Estilo.DESTAQUE)
	trocar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(trocar)
	_tirar[time] = Estilo.botao("Tirar", func() -> void:
		equipes[time].remove_at(abertos[time])
		_conferir(time), "Tira este personagem do time.")
	linha.add_child(_tirar[time])
	var grade := GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 12)
	grade.add_theme_constant_override("v_separation", 8)
	coluna.add_child(grade)
	_adicionar(grade, time, "arma", "Arma", CorposDB.ARMAS, "")
	_adicionar(grade, time, "armadura", "Armadura", CorposDB.ARMADURAS, "Nenhuma")
	_adicionar(grade, time, "escudo", "Escudo", CorposDB.ESCUDOS, "Nenhum")
	for chave in EQUIPAMENTO:
		_opcoes[time][chave].item_selected.connect(func(i: int) -> void:
			equipes[time][abertos[time]][chave] = _opcoes[time][chave].get_item_metadata(i)
			_atualizar_vagas(time)
			_atualizar_vitrine())
	_resumos[time] = Estilo.rotulo("", 13, Estilo.APAGADO)
	coluna.add_child(_resumos[time])
	var botoes := HBoxContainer.new()
	botoes.add_theme_constant_override("separation", 8)
	var montar := Estilo.botao("Montar baralho", _montar.bind(time), "Edita as cartas, a classe e o equipamento deste personagem.")
	montar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botoes.add_child(montar)
	botoes.add_child(Estilo.botao("Criar novo", func() -> void: _abrir_criacao(time, abertos[time])))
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
	var versoes := OptionButton.new()
	for id: String in [""] + MonstrosDB.VARIANTES.keys():
		versoes.add_item({"": "Versão comum", "elite": "Todos de elite", "corrompido": "Todos corrompidos"}[id])
		versoes.set_item_metadata(-1, id)
		if id == versao:
			versoes.select(versoes.item_count - 1)
	versoes.item_selected.connect(func(i: int) -> void:
		versao = versoes.get_item_metadata(i)
		_atualizar_monstros())
	coluna.add_child(versoes)
	var rolagem := ScrollContainer.new()
	rolagem.custom_minimum_size.y = 196
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	coluna.add_child(rolagem)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.add_child(lista)
	for id: String in MonstrosDB.FICHAS:
		lista.add_child(_criar_contador(id))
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


## O mesmo grupo na versão escolhida, no formato de MonstrosDB.
func _refs_grupo() -> Array:
	return _ids_grupo().map(func(id: String) -> String: return id if versao == "" else id + ":" + versao)


func _textos_tracos(ids: Array) -> Array:
	var textos: Array = []
	for id: String in ids:
		for traco: String in MonstrosDB.tracos(id):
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
		_contadores[id].mais.disabled = ids.size() >= Balanceamento.MONSTROS_MAXIMO
	for filho in _ficha_encontro.get_children():
		_ficha_encontro.remove_child(filho)
		filho.queue_free()
	var texto := "%d de no máximo %d monstros." % [ids.size(), Balanceamento.MONSTROS_MAXIMO]
	_prontos.select(0)
	for i in range(1, _prontos.item_count):
		var dados: Dictionary = MonstrosDB.ENCONTROS[_prontos.get_item_metadata(i)]
		if dados.monstros == ids:
			_prontos.select(i)
			texto = dados.texto
	_ficha_encontro.add_child(_paragrafo(texto, 14, Estilo.TEXTO))
	for linha: String in _textos_tracos(_refs_grupo()):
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


## Configuração de um personagem do time, com o equipamento escolhido no menu.
static func _config_equipada(escolha: Dictionary) -> Dictionary:
	var config := _config(escolha.modelo)
	for chave in EQUIPAMENTO:
		config[chave] = escolha.get(chave, config[chave])
	return config


## Troca por um personagem pronto quem não existe mais e mostra o que está aberto.
func _conferir(time: int) -> void:
	for i in equipes[time].size():
		if _config(equipes[time][i].modelo).is_empty():
			equipes[time][i] = {"modelo": PADRAO[time]}
	_mostrar(time, mini(abertos[time], equipes[time].size() - 1))


## Põe o personagem na vaga; a primeira vaga livre aumenta o time.
func _colocar(time: int, vaga: int, modelo: String) -> void:
	if vaga == equipes[time].size():
		equipes[time].append({})
	equipes[time][vaga] = {"modelo": modelo}
	_mostrar(time, vaga)


func _mostrar(time: int, vaga: int) -> void:
	abertos[time] = vaga
	var config := _config_equipada(equipes[time][vaga])
	for chave in EQUIPAMENTO:
		_selecionar(_opcoes[time][chave], config[chave])
	for filho in _fichas[time].get_children():
		filho.queue_free()
	var nome := Estilo.titulo(config.nome, 24 if str(config.nome).length() < 20 else 18, Estilo.DESTAQUE)
	nome.clip_text = true
	_fichas[time].add_child(nome)
	var selos := Estilo.selos_personagem(config)
	selos.alignment = BoxContainer.ALIGNMENT_BEGIN
	_fichas[time].add_child(selos)
	var e := Estatisticas.calcular(config.baralho)
	_resumos[time].text = "%d cartas, %d de vigor" % [e.total, e.vigor]
	var quantos := equipes[time].size()
	_titulos[time].text = "Time %s (%d de %d)" % [Combate.NOMES_TIME[time], quantos, Balanceamento.TIME_MAXIMO]
	_tirar[time].disabled = quantos == 1
	_aviso.text = ""
	_atualizar_vagas(time)
	_atualizar_vitrine()


## Retratos do time: clicar abre o personagem no painel, e o + chama mais um.
func _atualizar_vagas(time: int) -> void:
	for filho in _vagas[time].get_children():
		_vagas[time].remove_child(filho)
		filho.queue_free()
	for i in equipes[time].size():
		var config := _config_equipada(equipes[time][i])
		var b := _criar_vaga(time, i == abertos[time], _mostrar.bind(time, i))
		b.tooltip_text = "%s, nível %d" % [config.nome, config.nivel]
		var p := Personagem.criar(config)
		p.time = time
		var estudio := Tabuleiro.estudio_de(p, config.classe, Vector2i(136, 152), Vector3(0, 1.12 if config.classe == "mago" else 1.05, 0), 1.0)
		b.add_child(estudio)
		var foto := Estilo.imagem(estudio.get_texture(), Vector2.ZERO)
		foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(foto)
		foto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
	if equipes[time].size() < Balanceamento.TIME_MAXIMO:
		var mais := _criar_vaga(time, false, func() -> void: _abrir_galeria(time, equipes[time].size()))
		mais.text = "+"
		mais.tooltip_text = "Adiciona um personagem ao time."
		mais.add_theme_font_size_override("font_size", 30)


func _criar_vaga(time: int, aberta: bool, ao_clicar: Callable) -> Button:
	var b := Estilo.botao("", ao_clicar)
	b.custom_minimum_size = Vector2(66, 72)
	var cor: Color = Estilo.TIMES[time]
	b.add_theme_stylebox_override("normal", Estilo.caixa(Color("c8ab78") if aberta else cor.darkened(0.7), Estilo.DESTAQUE if aberta else cor.darkened(0.2), 3 if aberta else 2, 0, 4))
	for estado: String in ["hover", "pressed"]:
		b.add_theme_stylebox_override(estado, Estilo.caixa(cor.darkened(0.4), Estilo.DESTAQUE, 3, 0, 4))
	_vagas[time].add_child(b)
	return b


## Mostra no cenário os combatentes de cada lado.
func _atualizar_vitrine() -> void:
	_vitrine.mostrar_na_vitrine(equipes[0].map(_config_equipada),
		MonstrosDB.configs_de(_refs_grupo()) if contra_monstros else equipes[1].map(_config_equipada))


func _montar(time: int) -> void:
	var escolha: Dictionary = equipes[time][abertos[time]]
	editar.emit(time, _config_equipada(escolha), _nome_salvo(escolha.modelo))


## O personagem montado ou renomeado volta para a vaga aberta e para as outras que o usavam.
static func guardar_montado(time: int, antigo: String, nome: String) -> void:
	if abertos[time] == equipes[time].size():
		equipes[time].append({"modelo": ""})
	for lado in 2:
		for i in equipes[lado].size():
			if lado == time and i == abertos[time] or antigo != "" and equipes[lado][i].modelo == SALVO + antigo:
				equipes[lado][i] = {"modelo": SALVO + nome}


# --- Escolher e criar ---

func _abrir(tela: Control) -> void:
	_fechar()
	_aberta = tela
	add_child(tela)


func _fechar() -> void:
	if _aberta != null:
		_aberta.queue_free()
		_aberta = null


## vaga: posição do time que vai receber o personagem.
func _abrir_galeria(time: int, vaga: int) -> void:
	var g := Galeria.criar_para(time, equipes[time][vaga].modelo if vaga < equipes[time].size() else "")
	g.fechado.connect(_fechar)
	g.criar.connect(_abrir_criacao.bind(time, vaga))
	g.escolhido.connect(func(modelo: String) -> void:
		_fechar()
		_colocar(time, vaga, modelo))
	g.editar.connect(func(modelo: String, copia: bool) -> void:
		abertos[time] = vaga
		editar.emit(time, _config(modelo), "" if copia else _nome_salvo(modelo)))
	g.apagado.connect(func(_nome: String) -> void:
		for lado in 2:
			_conferir(lado))
	_abrir(g)


func _abrir_criacao(time: int, vaga: int) -> void:
	var c := Criacao.new()
	c.fechado.connect(_fechar)
	c.criado.connect(func(nome: String, montar: bool) -> void:
		_fechar()
		_colocar(time, vaga, SALVO + nome)
		if montar:
			_montar(time))
	_abrir(c)


func _comecar() -> void:
	var configs: Array = []
	for time in (1 if contra_monstros else 2):
		for i in equipes[time].size():
			var config := _config_equipada(equipes[time][i])
			config.time = time
			config.ia = contra_ia and time == 1
			var erros := Personagem.validar(config)
			if not erros.is_empty():
				_mostrar(time, i)
				_aviso.text = "%s: %s%s" % [config.nome, erros[0], "" if Personagem.excessos(config.baralho).is_empty() else " Ajuste em Montar baralho."]
				return
			configs.append(config)
	_diferenciar(configs)
	if not contra_monstros:
		pronto.emit(configs, _sortear_campo())
		return
	var ids := _ids_grupo()
	if ids.is_empty():
		_aviso.text = "Escolha pelo menos um monstro."
		return
	pronto.emit(configs + MonstrosDB.configs_de(_refs_grupo()), _sortear_campo())


static func _sortear_campo() -> String:
	return MapasDB.ESTILOS.keys().pick_random() if campo == "" else campo


## Nomes repetidos ganham um número, se estiverem no mesmo time, e o nome do time, se estiverem nos dois.
static func _diferenciar(configs: Array) -> void:
	var nomes := configs.map(func(c: Dictionary) -> String: return c.nome)
	var vistos := {}
	for i in configs.size():
		var do_time := range(configs.size()).filter(func(k: int) -> bool: return nomes[k] == nomes[i] and configs[k].time == configs[i].time).size()
		if do_time > 1:
			var chave := "%s/%d" % [nomes[i], configs[i].time]
			vistos[chave] = vistos.get(chave, 0) + 1
			configs[i].nome += " %d" % vistos[chave]
		if nomes.count(nomes[i]) > do_time:
			configs[i].nome += " " + Combate.NOMES_TIME[configs[i].time]
