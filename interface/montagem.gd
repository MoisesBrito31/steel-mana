class_name Montagem
extends MarginContainer
## Tela de montagem: cartas ilustradas com filtros e, ao lado, a classe, o equipamento e o baralho.
## Os limites de nível só geram avisos, para permitir testes.

signal salvo(nome: String)
signal cancelado
## Só na campanha: o baralho pronto, que não vai para os baralhos salvos.
signal montado(cartas: Array)

const MAXIMO := 20
const ESCALA := 0.72
const ORIGENS := {"vigor": "Vigor", "truque": "Truques", "soldado": "Soldado", "mago": "Mago"}
const SUBTIPOS: Array[String] = ["ataque", "reacao", "defesa", "esquiva", "movimento", "tatica", "analise", "melhoria"]
const CUSTOS: Array[String] = ["Qualquer custo", "Custo 1", "Custo 2", "Custo 3", "Custo 4 ou mais"]
const ESPACOS := {"arma": ["Escolha a arma", ""], "armadura": ["Escolha a armadura", "Sem armadura"], "escudo": ["Escolha o escudo", "Sem escudo"]}
const ESCALA_EQUIPAMENTO := 0.85
const ORDENS: Array[String] = ["Ordem do catálogo", "Menor custo", "Maior custo", "Nome", "Nível"]

## Classe e equipamento mudam aqui na hora; nome, nível e cartas só ao salvar.
var config := {}
var quantidades := {}

var _nome_original := ""
## Na campanha, só entram as cartas aprendidas, e a classe, o nível e o equipamento são mudados na cidade.
var _na_campanha := false
## Filtros ligados. No mesmo grupo basta uma opção servir; grupos diferentes se somam.
var _filtros := {"origem": [], "vigor": [], "nivel": [], "subtipo": []}
var _botoes_filtro: Array[Button] = []
var _busca := LineEdit.new()
var _custo := OptionButton.new()
var _ordem := OptionButton.new()
var _so_baralho: Button
var _achadas := Estilo.rotulo("", 14, Estilo.APAGADO)
var _vazio := Estilo.rotulo("Nenhuma carta com estes filtros.", 18, Estilo.APAGADO)

var _rolagem := ScrollContainer.new()
var _grade := HFlowContainer.new()
var _ids: Array[String] = []
var _celulas := {}
var _contadores := {}
var _menos := {}
var _mais := {}
var _selos := {}
var _linhas := {}
var _copias := {}

var _catalogo: Control
var _arsenal := PanelContainer.new()
var _espaco_aberto := ""
var _rolagem_arsenal: ScrollContainer
var _espacos := {}
var _aviso_troca := ""
var _outra_classe := HBoxContainer.new()
## Vigor melhorado em cada espaço de nível ("" se vazio) e a carta comum que ele substituiu.
var _melhorias: Array[String] = ["", "", "", "", ""]
var _comuns: Array[String] = ["", "", "", "", ""]
var _botoes_melhoria: Array[Button] = []
var _melhoria_aberta := -1
var _nome := LineEdit.new()
var _nivel := SpinBox.new()
var _resumo := VBoxContainer.new()
var _avisos := Estilo.rotulo("", 13, Estilo.DESTAQUE)
var _previa: CartaVisual
var _erro := Estilo.rotulo("", 14, Color("ff8a78"))


## nome_salvo: nome do baralho em edição, ou "" se partir de um modelo pronto.
static func criar(base: Dictionary, nome_salvo: String) -> Montagem:
	var m := Montagem.new()
	m.config = base.duplicate(true)
	m._nome_original = nome_salvo
	for id: String in base.baralho:
		m.quantidades[id] = m.quantidades.get(id, 0) + 1
		for i in VigorDB.GRAUS.size():
			if m._melhorias[i] == "" and Cartas.obter(id).get("grau", 0) == VigorDB.GRAUS[i]:
				m._melhorias[i] = id
				break
	return m


static func criar_na_campanha(heroi: Dictionary) -> Montagem:
	var m := criar(heroi, heroi.nome)
	m._na_campanha = true
	return m


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for borda: String in ["left", "right", "top", "bottom"]:
		add_theme_constant_override("margin_" + borda, 12)
	for banco: Dictionary in [VigorDB.CARTAS, TruquesDB.CARTAS, HabilidadesDB.CARTAS]:
		_ids.append_array(banco.keys())
	if _na_campanha:
		_ids = _ids.filter(func(id: String) -> bool:
			var carta := Cartas.obter(id)
			return carta.get("classe", config.classe) == config.classe and (carta.tipo == "vigor" or id in config.habilidades))
	var colunas := HBoxContainer.new()
	colunas.add_theme_constant_override("separation", 10)
	add_child(colunas)
	_criar_catalogo(colunas)
	_criar_lateral(colunas)
	for b in _botoes_filtro:
		if _na_campanha and b.get_meta("filtro") == ["origem", "vigor"]:
			b.visible = false
	_filtrar_classe()
	_filtrar()
	_atualizar()


## Na campanha, o vigor só muda no Centro de Treinamento.
func _fixa(id: String) -> bool:
	return _na_campanha and Cartas.obter(id).tipo == "vigor"


func _draw() -> void:
	draw_texture_rect(Modelos.textura("madeira"), Rect2(Vector2.ZERO, size), true, Color(0.45, 0.42, 0.4))


# --- Catálogo ---

func _criar_catalogo(pai: Control) -> void:
	var painel := PanelContainer.new()
	painel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pai.add_child(painel)
	_catalogo = painel
	_arsenal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_arsenal.visible = false
	pai.add_child(_arsenal)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 7)
	painel.add_child(coluna)

	var linha := _linha(coluna)
	_busca.placeholder_text = "Buscar por nome ou texto"
	_busca.clear_button_enabled = true
	_busca.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_busca.text_changed.connect(func(_t: String) -> void: _filtrar())
	linha.add_child(_busca)
	for par: Array in [[_custo, CUSTOS], [_ordem, ORDENS]]:
		for opcao: String in par[1]:
			par[0].add_item(opcao)
		par[0].item_selected.connect(func(_i: int) -> void: _filtrar())
		linha.add_child(par[0])
	linha.add_child(Estilo.botao("Limpar filtros", _limpar_filtros))

	linha = _linha(coluna)
	for origem: String in ORIGENS:
		linha.add_child(_criar_filtro("origem", origem, ORIGENS[origem], Estilo.MOLDURAS.get(origem, Color("b98a2e"))))
	linha.add_child(VSeparator.new())
	for tipo: String in ["F", "D", "I"]:
		var b := _criar_filtro("vigor", tipo, "", Estilo.VIGOR[tipo])
		b.custom_minimum_size.x = 38
		b.tooltip_text = "Gera ou custa " + Estilo.NOMES_VIGOR[tipo]
		var gema := Gema.criar(tipo, "", 24)
		b.add_child(gema)
		gema.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
		linha.add_child(b)
	linha.add_child(VSeparator.new())
	linha.add_child(Estilo.rotulo("Nível", 14, Estilo.APAGADO))
	for nivel in range(1, 6):
		linha.add_child(_criar_filtro("nivel", nivel, str(nivel), Color("8a6a3a")))
	linha.add_child(VSeparator.new())
	_so_baralho = Estilo.botao_filtro("No baralho", Estilo.DESTAQUE.darkened(0.25))
	_so_baralho.toggled.connect(func(_l: bool) -> void: _filtrar())
	linha.add_child(_so_baralho)

	linha = _linha(coluna)
	for subtipo in SUBTIPOS:
		linha.add_child(_criar_filtro("subtipo", subtipo, Estilo.NOMES[subtipo], Estilo.SUBTIPOS[subtipo]))
	_achadas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_achadas.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	linha.add_child(_achadas)

	_vazio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(_vazio)
	_rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	coluna.add_child(_rolagem)
	_grade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grade.add_theme_constant_override("h_separation", 7)
	_grade.add_theme_constant_override("v_separation", 8)
	_rolagem.add_child(_grade)
	for id in _ids:
		_grade.add_child(_criar_celula(id))


func _linha(pai: Control) -> HBoxContainer:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 6)
	pai.add_child(linha)
	return linha


func _criar_filtro(grupo: String, valor: Variant, texto: String, cor: Color) -> Button:
	var b := Estilo.botao_filtro(texto, cor)
	b.set_meta("filtro", [grupo, valor])
	b.toggled.connect(func(ligado: bool) -> void:
		if ligado:
			_filtros[grupo].append(valor)
		else:
			_filtros[grupo].erase(valor)
		_filtrar())
	_botoes_filtro.append(b)
	return b


## Esconde as habilidades da outra classe. Vale ao abrir e ao trocar de classe.
func _filtrar_classe() -> void:
	_filtros.origem = ["vigor", "truque", config.classe]
	_acender_filtros()


func _acender_filtros() -> void:
	for b in _botoes_filtro:
		var filtro: Array = b.get_meta("filtro")
		b.set_pressed_no_signal(filtro[1] in _filtros[filtro[0]])


func _limpar_filtros() -> void:
	for grupo: String in _filtros:
		_filtros[grupo] = []
	_acender_filtros()
	_so_baralho.set_pressed_no_signal(false)
	_busca.text = ""
	_custo.select(0)
	_ordem.select(0)
	_filtrar()


func _filtrar() -> void:
	var lista := _ids.filter(_passa)
	match _ordem.selected:
		1: _ordenar(lista, _custo_total)
		2: _ordenar(lista, func(id: String) -> int: return -_custo_total(id))
		3: _ordenar(lista, func(id: String) -> String: return _simples(Cartas.nome(id)))
		4: _ordenar(lista, func(id: String) -> int: return Cartas.obter(id).get("nivel", 0))
	for id in _ids:
		_celulas[id].visible = id in lista
	for i in lista.size():
		_grade.move_child(_celulas[lista[i]], i)
	_achadas.text = "1 carta" if lista.size() == 1 else "%d cartas" % lista.size()
	_vazio.visible = lista.is_empty()
	_rolagem.scroll_vertical = 0
	_mostrar_previa("")


## Empates mantêm a ordem do catálogo.
func _ordenar(lista: Array, chave: Callable) -> void:
	lista.sort_custom(func(a: String, b: String) -> bool:
		var ka: Variant = chave.call(a)
		var kb: Variant = chave.call(b)
		return _ids.find(a) < _ids.find(b) if ka == kb else ka < kb)


func _passa(id: String) -> bool:
	if _fixa(id):
		return false
	var carta := Cartas.obter(id)
	var f := _filtros
	# Vigor melhorado é escolhido nos espaços ao lado.
	if carta.has("grau"):
		return false
	if not f.origem.is_empty() and not carta.get("classe", carta.tipo) in f.origem:
		return false
	if not f.vigor.is_empty() and not f.vigor.any(func(v: String) -> bool: return carta.custo.has(v) or carta.get("gera", {}).has(v) or carta.get("x", "") == v):
		return false
	if not f.nivel.is_empty() and not carta.get("nivel", 0) in f.nivel:
		return false
	if not f.subtipo.is_empty() and not carta.subtipo in f.subtipo:
		return false
	if _custo.selected > 0 and mini(_custo_total(id), 4) != _custo.selected:
		return false
	if _so_baralho.button_pressed and not quantidades.has(id):
		return false
	var texto := _simples("%s %s %s" % [carta.nome, carta.texto, Estilo.NOMES[carta.subtipo]])
	for palavra in _simples(_busca.text).split(" ", false):
		if not texto.contains(palavra):
			return false
	return true


func _custo_total(id: String) -> int:
	var total := 0
	for valor: int in Cartas.obter(id).custo.values():
		total += valor
	return total


## Minúsculas e sem acentos, para a busca aceitar "forca" ou "Força".
func _simples(texto: String) -> String:
	texto = texto.to_lower()
	for par: String in ["áa", "àa", "âa", "ãa", "ée", "êe", "íi", "óo", "ôo", "õo", "úu", "çc"]:
		texto = texto.replace(par[0], par[1])
	return texto


## Carta reduzida com o contador embaixo. Clique adiciona; botão direito retira.
func _criar_celula(id: String) -> Control:
	var celula := VBoxContainer.new()
	celula.add_theme_constant_override("separation", 3)
	_celulas[id] = celula
	var lugar := Control.new()
	lugar.custom_minimum_size = CartaVisual.TAMANHO * ESCALA
	celula.add_child(lugar)
	var carta := CartaVisual.da_mente(id, Cartas.obter(id).custo)
	carta.pivot_offset = Vector2.ZERO
	carta.scale = Vector2.ONE * ESCALA
	carta.pressed.connect(_mudar.bind(id, 1))
	carta.gui_input.connect(_clique_direito.bind(id))
	carta.mouse_entered.connect(_mostrar_previa.bind(id))
	carta.mouse_exited.connect(_mostrar_previa.bind(""))
	lugar.add_child(carta)
	var selo := Estilo.titulo("", 19, Color.WHITE)
	selo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selo.position = Vector2(5, 30)
	selo.custom_minimum_size = Vector2(36, 28)
	lugar.add_child(selo)
	_selos[id] = selo
	var linha := _linha(celula)
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	_contadores[id] = _criar_contador(linha, id, 28)
	return celula


func _clique_direito(e: InputEvent, id: String) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and quantidades.has(id):
		_mudar(id, -1)


func _criar_contador(pai: Control, id: String, lado: int) -> Label:
	var menos := Estilo.botao("−", _mudar.bind(id, -1))
	var numero := Estilo.titulo("0", 16)
	numero.custom_minimum_size.x = 22
	numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var mais := Estilo.botao("+", _mudar.bind(id, 1))
	for b: Button in [menos, mais]:
		b.custom_minimum_size = Vector2(lado, lado)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.visible = not _fixa(id)
		for estado: String in ["normal", "hover", "pressed", "disabled"]:
			var s: StyleBox = Estilo.madeira(2, {"hover": Color(1.35, 1.25, 1.1), "pressed": Color(0.68, 0.64, 0.6), "disabled": Color(0.5, 0.5, 0.5, 0.6)}.get(estado, Color.WHITE))
			b.add_theme_stylebox_override(estado, s)
	pai.add_child(menos)
	pai.add_child(numero)
	pai.add_child(mais)
	_mais.get_or_add(id, []).append(mais)
	if not _menos.has(id):
		_menos[id] = menos
	return numero


## Carta em tamanho real enquanto o mouse está sobre ela. Fica do lado oposto, sem cobrir o que se aponta.
func _mostrar_previa(id: String, da_lateral := false) -> void:
	if _previa != null:
		_previa.queue_free()
		_previa = null
	if id == "":
		return
	_previa = CartaVisual.da_mente(id, Cartas.obter(id).custo)
	_previa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_previa.top_level = true
	add_child(_previa)
	var x := size.x - 378 - CartaVisual.TAMANHO.x - 26 if da_lateral else size.x - 88 - CartaVisual.TAMANHO.x
	_previa.global_position = Vector2(x, size.y - CartaVisual.TAMANHO.y - 84)


# --- Classe e equipamento ---

var _nome_padrao: String:
	get: return BaralhosSalvos.nome_livre(("" if str(config.nome).begins_with("Meu ") else "Meu ") + str(config.nome))


## As cartas ficam. As habilidades da outra classe viram um aviso, com um botão para retirá-las.
func _trocar_classe(classe: String) -> void:
	if classe == config.classe:
		return
	var sem_nome := _nome_original == "" and _nome.text == _nome_padrao
	# Cada melhoria vira a equivalente da nova classe.
	for i in _melhorias.size():
		if _melhorias[i] != "":
			_somar(_melhorias[i], -1)
			_melhorias[i] = _melhorias[i].replace(config.classe, classe)
			_somar(_melhorias[i], 1)
	config.classe = classe
	if sem_nome:
		config.nome = ORIGENS[classe]
		_nome.text = _nome_padrao
	_filtrar_classe()
	_filtrar()
	_atualizar()
	if _melhoria_aberta >= 0:
		_abrir_melhoria(_melhoria_aberta)
	else:
		_abrir_arsenal(_espaco_aberto)


func _de_outra_classe() -> Array:
	return quantidades.keys().filter(func(id: String) -> bool: return Cartas.obter(id).get("classe", config.classe) != config.classe)


func _atualizar_outra_classe() -> void:
	_esvaziar(_outra_classe)
	var ids := _de_outra_classe()
	_outra_classe.visible = not ids.is_empty()
	if ids.is_empty():
		return
	var total := 0
	for id: String in ids:
		total += quantidades[id]
	var texto := Estilo.rotulo("%d %s de %s no baralho." % [total, "habilidade" if total == 1 else "habilidades", ORIGENS[Cartas.obter(ids[0]).classe]], 13, Estilo.DESTAQUE)
	texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_outra_classe.add_child(texto)
	var retirar := Estilo.botao("Retirar", func() -> void:
		for id: String in _de_outra_classe():
			quantidades.erase(id)
		_atualizar())
	retirar.add_theme_font_size_override("font_size", 13)
	_outra_classe.add_child(retirar)


## Avisa quando nenhuma carta gera o vigor de algum modo de ataque da arma.
func _aviso_arma() -> String:
	var arma: Dictionary = CorposDB.ARMAS.get(config.arma, {})
	if arma.is_empty() or quantidades.is_empty():
		return ""
	var pedidos: Array[String] = []
	for modo: Dictionary in arma.modos:
		var tipos: Array = modo.custo.keys() if not modo.custo.is_empty() else [modo.x]
		if tipos.all(func(t: String) -> bool: return quantidades.keys().any(func(id: String) -> bool: return Cartas.obter(id).get("gera", {}).has(t))):
			return ""
		for t: String in tipos:
			if not Estilo.NOMES_VIGOR[t] in pedidos:
				pedidos.append(Estilo.NOMES_VIGOR[t])
	return "%s: ataca com %s, e nenhuma carta gera esse vigor." % [arma.nome, " ou ".join(pedidos)]


## O que no baralho não combina com o equipamento escolhido.
func _avisos_equipamento() -> PackedStringArray:
	var lista: PackedStringArray = []
	var arma := _aviso_arma()
	if arma != "":
		lista.append(arma)
	var faltas := {
		"com_escudo": "" if config.escudo != "" else "só com escudo",
		"sem_armadura": "" if config.armadura == "" else "só sem armadura",
		"arma_corpo": "" if CorposDB.ARMAS.get(config.arma, {}).get("tipo", "") == "corpo" else "só com arma corpo a corpo",
	}
	for id in _ids:
		if quantidades.has(id):
			for requisito: String in Cartas.obter(id).get("requisitos", []):
				if faltas.get(requisito, "") != "":
					lista.append("%s: %s." % [Cartas.nome(id), faltas[requisito]])
	return lista


func _duas_maos() -> bool:
	return CorposDB.ARMAS.get(config.arma, {}).get("maos", 1) == 2


## Os três botões com o que está equipado.
func _atualizar_espacos() -> void:
	for espaco: String in _espacos:
		var b: Button = _espacos[espaco]
		_esvaziar(b)
		b.set_pressed_no_signal(espaco == _espaco_aberto)
		var id: String = config[espaco]
		var nome: String = ESPACOS[espaco][1]
		b.tooltip_text = "Troque na Guilda, em Equipar." if _na_campanha else "Clique para trocar."
		if id != "":
			var ficha := CorposDB.ficha(espaco, id)
			nome = ficha.nome
			b.tooltip_text = "%s\n%s" % [nome, ficha.texto]
			var arte := Estilo.imagem(Estilo.arte(id), Vector2.ZERO)
			arte.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
			b.add_child(arte)
			arte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 2)
		var l := Estilo.titulo(nome, 13 if nome.length() < 16 else 11, Estilo.TEXTO if id != "" else Estilo.APAGADO)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM if id != "" else VERTICAL_ALIGNMENT_CENTER
		l.clip_text = true
		l.add_theme_constant_override("outline_size", 6)
		l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02))
		b.add_child(l)
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 2)


## Mostra as opções de um espaço no lugar das cartas; "" volta às cartas.
func _abrir_arsenal(espaco: String) -> void:
	if espaco != _espaco_aberto:
		_aviso_troca = ""
	var rolado := 0
	if espaco == _espaco_aberto and _rolagem_arsenal != null:
		rolado = _rolagem_arsenal.scroll_vertical
	_rolagem_arsenal = null
	_espaco_aberto = espaco
	_melhoria_aberta = -1
	_atualizar_melhorias()
	_mostrar_previa("")
	_catalogo.visible = espaco == ""
	_arsenal.visible = espaco != ""
	_esvaziar(_arsenal)
	_atualizar_espacos()
	if espaco == "":
		return
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	_arsenal.add_child(coluna)
	var linha := _linha(coluna)
	var titulo := Estilo.titulo(ESPACOS[espaco][0], 24, Estilo.DESTAQUE)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(titulo)
	if ESPACOS[espaco][1] != "":
		var tirar := Estilo.botao(ESPACOS[espaco][1], _equipar.bind(espaco, ""))
		tirar.disabled = config[espaco] == ""
		linha.add_child(tirar)
	linha.add_child(Estilo.colorir(Estilo.botao("Voltar às cartas", _abrir_arsenal.bind("")), Estilo.DESTAQUE))
	var recusa := "Sua arma usa as duas mãos. Troque por uma arma de uma mão para usar escudo." if espaco == "escudo" and _duas_maos() else ""
	var recado := recusa if recusa != "" else _aviso_troca
	if recado != "":
		coluna.add_child(Estilo.rotulo(recado, 15, Estilo.DESTAQUE))
	linha = _linha(coluna)
	linha.size_flags_vertical = Control.SIZE_EXPAND_FILL
	linha.add_child(_criar_retrato())
	var rolagem := ScrollContainer.new()
	rolagem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	linha.add_child(rolagem)
	_rolagem_arsenal = rolagem
	var grade := HFlowContainer.new()
	grade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grade.add_theme_constant_override("h_separation", 10)
	grade.add_theme_constant_override("v_separation", 10)
	rolagem.add_child(grade)
	for id: String in CorposDB.ESPACOS[espaco]:
		var lugar := Control.new()
		lugar.custom_minimum_size = CartaVisual.TAMANHO * ESCALA_EQUIPAMENTO
		grade.add_child(lugar)
		var ficha := CorposDB.ficha(espaco, id)
		var carta := CartaVisual.do_corpo(id, ficha.nome, ficha.custo, ficha.texto, recusa, config[espaco] == id)
		carta.pivot_offset = Vector2.ZERO
		carta.scale = Vector2.ONE * ESCALA_EQUIPAMENTO
		carta.disabled = recusa != ""
		carta.pressed.connect(_equipar.bind(espaco, id))
		lugar.add_child(carta)
	if rolado > 0:
		# O limite da rolagem só existe depois que a lista é medida.
		await get_tree().process_frame
		if is_instance_valid(rolagem):
			rolagem.scroll_vertical = rolado


func _equipar(espaco: String, id: String) -> void:
	if config[espaco] == id:
		return
	Som.tocar("carta")
	config[espaco] = id
	_aviso_troca = ""
	if _duas_maos() and config.escudo != "":
		_aviso_troca = "%s usa as duas mãos: o escudo foi retirado." % CorposDB.ARMAS[config.arma].nome
		config.escudo = ""
	_atualizar()
	_abrir_arsenal(espaco)


# --- Vigor melhorado ---

func _somar(id: String, quanto: int) -> void:
	quantidades[id] = quantidades.get(id, 0) + quanto
	if quantidades[id] <= 0:
		quantidades.erase(id)


func _comum_principal() -> String:
	return "vigor_inteligencia" if config.classe == "mago" else "vigor_forca"


## A carta comum que cede lugar à melhoria: a do vigor principal da classe ou, sem ela, a mais numerosa.
func _comum_para_trocar() -> String:
	var principal := _comum_principal()
	var melhor := principal
	for id: String in ["vigor_forca", "vigor_destreza", "vigor_inteligencia"]:
		if not quantidades.has(principal) and quantidades.get(id, 0) > quantidades.get(melhor, 0):
			melhor = id
	return melhor


## Põe a melhoria no espaço, no lugar de uma carta comum; "" devolve a comum.
func _melhorar(i: int, id: String) -> void:
	var antiga := _melhorias[i]
	if antiga == id:
		return
	Som.tocar("carta")
	if antiga == "":
		_comuns[i] = _comum_para_trocar()
		_somar(_comuns[i], -1)
	else:
		_somar(antiga, -1)
	if id == "":
		_somar(_comuns[i] if _comuns[i] != "" else _comum_principal(), 1)
	else:
		_somar(id, 1)
	_melhorias[i] = id
	_atualizar()
	if _melhoria_aberta >= 0:
		_abrir_melhoria(_melhoria_aberta)


## Primeiro espaço liberado pelo nível que aceita este grau; -1 se não houver.
func _espaco_livre(grau: int) -> int:
	for i in mini(int(_nivel.value), _melhorias.size()):
		if _melhorias[i] == "" and VigorDB.GRAUS[i] == grau:
			return i
	return -1


func _atualizar_melhorias() -> void:
	for i in _botoes_melhoria.size():
		var b := _botoes_melhoria[i]
		_esvaziar(b)
		var id := _melhorias[i]
		var aberto: bool = i < int(_nivel.value)
		b.disabled = _na_campanha or not aberto and id == ""
		b.set_pressed_no_signal(i == _melhoria_aberta)
		b.tooltip_text = "Melhoria do nível %d: %s" % [i + 1, Cartas.nome(id) if id != "" else "escolha no Centro de Treinamento." if _na_campanha and aberto else "clique para escolher." if aberto else "liberada no nível %d." % (i + 1)]
		var centro := CenterContainer.new()
		centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(centro)
		centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if id == "":
			centro.add_child(Estilo.rotulo("Nv. %d" % (i + 1), 13, Estilo.TEXTO if aberto else Estilo.APAGADO.darkened(0.3)))
			continue
		var gemas := HBoxContainer.new()
		gemas.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gemas.add_theme_constant_override("separation", 0)
		centro.add_child(gemas)
		var gera: Dictionary = Cartas.obter(id).gera
		for tipo: String in gera:
			gemas.add_child(Gema.criar(tipo, "+%d" % gera[tipo], 27))


## Mostra as três versões de um espaço no lugar das cartas.
func _abrir_melhoria(i: int) -> void:
	_abrir_arsenal("")
	_melhoria_aberta = i
	_atualizar_melhorias()
	_catalogo.visible = false
	_arsenal.visible = true
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 14)
	_arsenal.add_child(coluna)
	var linha := _linha(coluna)
	var titulo := Estilo.titulo("Melhoria de vigor do nível %d" % (i + 1), 24, Estilo.DESTAQUE)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(titulo)
	var tirar := Estilo.botao("Sem melhoria", _melhorar.bind(i, ""))
	tirar.disabled = _melhorias[i] == ""
	linha.add_child(tirar)
	linha.add_child(Estilo.colorir(Estilo.botao("Voltar às cartas", _abrir_arsenal.bind("")), Estilo.DESTAQUE))
	coluna.add_child(Estilo.rotulo("A carta escolhida entra no lugar de uma carta comum de vigor. O tamanho do baralho não muda.", 15))
	linha = _linha(coluna)
	linha.add_theme_constant_override("separation", 18)
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for id: String in VigorDB.CARTAS:
		var dados: Dictionary = VigorDB.CARTAS[id]
		if dados.get("grau", 0) == VigorDB.GRAUS[i] and dados.classe == config.classe:
			var carta := CartaVisual.da_mente(id, {}, "", _melhorias[i] == id)
			carta.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			carta.pressed.connect(_melhorar.bind(i, id))
			linha.add_child(carta)


## O personagem de corpo inteiro com o que está equipado.
func _criar_retrato() -> Control:
	var quadro := PanelContainer.new()
	quadro.add_theme_stylebox_override("panel", Estilo.caixa(Color("1a120c"), Estilo.BORDA, 2, 4, 6))
	var estudio := Tabuleiro.estudio_de(Personagem.criar(config), config.classe, Vector2i(440, 880), Vector3(0, 0.82, 0.03), 2.6)
	quadro.add_child(estudio)
	quadro.add_child(Estilo.imagem(estudio.get_texture(), Vector2(210, 0), false))
	return quadro


func _esvaziar(no: Node) -> void:
	for filho in no.get_children():
		no.remove_child(filho)
		filho.queue_free()


# --- Baralho ---

func _criar_lateral(pai: Control) -> void:
	var painel := PanelContainer.new()
	painel.custom_minimum_size.x = 370
	pai.add_child(painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 7)
	painel.add_child(coluna)
	var linha := _linha(coluna)
	_nome.text = _nome_original if _nome_original != "" else _nome_padrao
	_nome.max_length = 28
	_nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nome.editable = not _na_campanha
	linha.add_child(_nome)
	linha = _linha(coluna)
	linha.visible = not _na_campanha
	if _na_campanha:
		coluna.add_child(Estilo.rotulo("%s, nível %d\nVigor e cartas novas: no Centro de Treinamento." % [config.estilo, config.nivel], 14, Estilo.APAGADO))
	linha.add_child(Estilo.rotulo("Classe", 14))
	var grupo := ButtonGroup.new()
	for classe in PersonagensDB.CLASSES:
		var b := Estilo.botao_filtro(ORIGENS[classe], Estilo.MOLDURAS[classe])
		b.button_group = grupo
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.button_pressed = classe == config.classe
		b.pressed.connect(_trocar_classe.bind(classe))
		linha.add_child(b)
	linha.add_child(Estilo.rotulo("Nível", 14))
	_nivel.get_line_edit().add_theme_constant_override("minimum_character_width", 2)
	_nivel.min_value = 1
	_nivel.max_value = 20
	_nivel.value = config.nivel
	_nivel.value_changed.connect(func(v: float) -> void:
		_atualizar()
		if _melhoria_aberta >= int(v):
			_abrir_arsenal(""))
	linha.add_child(_nivel)
	linha = _linha(coluna)
	for espaco: String in ESPACOS:
		var b := Estilo.botao_filtro("", Estilo.BORDA)
		b.custom_minimum_size.y = 52
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_contents = true
		b.pressed.connect(func() -> void: _abrir_arsenal("" if _espaco_aberto == espaco else espaco))
		b.disabled = _na_campanha
		linha.add_child(b)
		_espacos[espaco] = b
	_atualizar_espacos()
	linha = _linha(coluna)
	linha.add_child(Estilo.rotulo("Vigor", 14))
	for i in _melhorias.size():
		var b := Estilo.botao_filtro("", Estilo.DESTAQUE.darkened(0.25))
		b.custom_minimum_size.y = 36
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			if _melhoria_aberta == i:
				_abrir_arsenal("")
			else:
				_abrir_melhoria(i))
		linha.add_child(b)
		_botoes_melhoria.append(b)
	_resumo.add_theme_constant_override("separation", 5)
	coluna.add_child(_resumo)
	_avisos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(_avisos)
	coluna.add_child(_outra_classe)
	var rolagem := ScrollContainer.new()
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	coluna.add_child(rolagem)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 3)
	rolagem.add_child(lista)
	for id in _ids:
		lista.add_child(_criar_linha(id))
	_erro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(_erro)
	var botoes := _linha(coluna)
	var salvar := Estilo.colorir(Estilo.botao("Salvar e usar", _salvar), Estilo.DESTAQUE)
	salvar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botoes.add_child(salvar)
	botoes.add_child(Estilo.botao("Voltar sem salvar", func() -> void: cancelado.emit()))


## Tira do baralho: ilustração ao fundo, custo, nome e quantidade.
func _criar_linha(id: String) -> Control:
	var carta := Cartas.obter(id)
	var cor: Color = Estilo.VIGOR[carta.gera.keys()[0]] if carta.tipo == "vigor" else Estilo.SUBTIPOS[carta.subtipo]
	var tira := PanelContainer.new()
	tira.clip_contents = true
	tira.custom_minimum_size.y = 32
	var fundo := cor.darkened(0.7).lerp(Color("1c120a"), 0.45)
	var caixa := Estilo.caixa(fundo, cor.darkened(0.25), 1, 2, 3)
	caixa.border_width_left = 4
	tira.add_theme_stylebox_override("panel", caixa)
	var arte := Control.new()
	arte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arte.clip_contents = true
	tira.add_child(arte)
	var imagem := Estilo.imagem(Estilo.arte(id), Vector2.ZERO)
	arte.add_child(imagem)
	imagem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	imagem.anchor_left = 0.42
	imagem.anchor_right = 0.76
	var transicao := GradientTexture2D.new()
	transicao.gradient = Gradient.new()
	transicao.gradient.set_color(0, fundo)
	transicao.gradient.set_color(1, fundo)
	transicao.gradient.add_point(0.55, Color(fundo, 0.0))
	transicao.gradient.add_point(0.8, Color(fundo, 0.0))
	transicao.width = 64
	transicao.height = 1
	var veu := Estilo.imagem(transicao, Vector2.ZERO)
	veu.stretch_mode = TextureRect.STRETCH_SCALE
	arte.add_child(veu)
	veu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veu.anchor_left = 0.415
	veu.anchor_right = 0.765
	veu.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
	var linha := HBoxContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_theme_constant_override("separation", 4)
	tira.add_child(linha)
	var custo := HBoxContainer.new()
	custo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	custo.custom_minimum_size.x = 50
	custo.add_theme_constant_override("separation", 0)
	linha.add_child(custo)
	if carta.tipo == "vigor":
		for tipo: String in carta.gera:
			custo.add_child(Gema.criar(tipo, "+%d" % carta.gera[tipo], 25))
	for tipo: String in carta.custo:
		custo.add_child(Gema.criar(tipo, str(carta.custo[tipo]), 25))
	var nome := Estilo.titulo(carta.nome, 15)
	nome.add_theme_color_override("font_outline_color", Color(fundo.darkened(0.4), 0.9))
	nome.add_theme_constant_override("outline_size", 5)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nome.clip_text = true
	linha.add_child(nome)
	_copias[id] = _criar_contador(linha, id, 24)
	_copias[id].add_theme_constant_override("outline_size", 6)
	_copias[id].add_theme_color_override("font_outline_color", Color.BLACK)
	tira.mouse_entered.connect(_mostrar_previa.bind(id, true))
	tira.mouse_exited.connect(_mostrar_previa.bind(""))
	tira.gui_input.connect(_clique_direito.bind(id))
	_linhas[id] = tira
	return tira


func _mudar(id: String, quanto: int) -> void:
	if _fixa(id):
		return
	var antes: int = quantidades.get(id, 0)
	var limite := _limite(id)
	if quanto > 0 and antes >= limite:
		_erro.text = "%s: o limite é de %d %s por baralho." % [Cartas.nome(id), limite, "cópia" if limite == 1 else "cópias"]
		return
	var grau: int = Cartas.obter(id).get("grau", 0)
	if grau > 0:
		var espaco := _espaco_livre(grau) if quanto > 0 else _melhorias.rfind(id)
		if espaco >= 0:
			_melhorar(espaco, id if quanto > 0 else "")
			return
	quantidades[id] = clampi(antes + quanto, 0, MAXIMO)
	if quantidades[id] != antes:
		Som.tocar("carta")
	if quantidades[id] == 0:
		quantidades.erase(id)
		if _linhas[id].visible:
			_mostrar_previa("")
	_atualizar()


func _limite(id: String) -> int:
	var grau: int = Cartas.obter(id).get("grau", 0)
	if grau > 0:
		return quantidades.get(id, 0) + (1 if _espaco_livre(grau) >= 0 else 0)
	var limite := Cartas.limite_copias(id)
	return limite if limite > 0 else MAXIMO


func baralho() -> Array:
	var cartas: Array = []
	for id in _ids:
		for i in quantidades.get(id, 0):
			cartas.append(id)
	return cartas


func _atualizar() -> void:
	for id in _ids:
		var n: int = quantidades.get(id, 0)
		_contadores[id].text = str(n)
		_contadores[id].add_theme_color_override("font_color", Estilo.DESTAQUE if n > 0 else Estilo.APAGADO)
		_menos[id].disabled = n == 0
		_copias[id].text = str(n)
		_linhas[id].visible = n > 0
		_selos[id].visible = n > 0
		_selos[id].text = "×%d" % n
		var demais := n > _limite(id)
		for b: Button in _mais[id]:
			b.disabled = n >= _limite(id)
			b.tooltip_text = "Limite de cópias atingido." if b.disabled else ""
		_selos[id].add_theme_stylebox_override("normal", Estilo.com_sombra(Estilo.caixa(Color("a8321f") if demais else Color("8a5f14"), Color("ffe7a8"), 2, 2, 6), 4))
	_erro.text = ""
	_esvaziar(_resumo)
	var cartas := baralho()
	_mostrar_resumo(Estatisticas.calcular(cartas), cartas)
	var avisos := Personagem.avisos({"nivel": int(_nivel.value), "baralho": cartas})
	var texto := "" if avisos.is_empty() else ("Corrija para salvar:\n" if _na_campanha else "Fora das regras (permitido para teste):\n") + "\n".join(avisos)
	var excessos := Personagem.excessos(cartas)
	if not excessos.is_empty():
		texto = "Retire as cópias a mais para salvar:\n" + "\n".join(excessos) + ("" if texto == "" else "\n" + texto)
	for aviso in _avisos_equipamento():
		texto += ("" if texto == "" else "\n") + aviso
	_avisos.visible = texto != ""
	_avisos.text = texto
	_atualizar_outra_classe()
	_atualizar_melhorias()


func _mostrar_resumo(e: Dictionary, cartas: Array) -> void:
	var topo := _linha(_resumo)
	var total := Estilo.titulo("%d cartas" % e.total, 21, Estilo.DESTAQUE)
	total.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(total)
	if e.total == 0:
		_resumo.add_child(Estilo.rotulo("Clique em uma carta para adicionar.", 14, Estilo.APAGADO))
		return
	_resumo.add_child(_barra(e))
	var legenda := _linha(_resumo)
	for par: Array in _partes():
		var n: int = e[par[0]]
		var texto: String = "%s %d" % [par[2], n]
		if par[0] == "vigor":
			texto += " (%d%%)" % roundi(100.0 * n / e.total)
		var l := Estilo.rotulo(texto, 13, par[1].lightened(0.25))
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		legenda.add_child(l)
	var numeros := _linha(_resumo)
	var vigores := VBoxContainer.new()
	vigores.add_theme_constant_override("separation", 2)
	vigores.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	numeros.add_child(vigores)
	for tipo: String in e.gera:
		if e.gera[tipo] > 0 or e.custa[tipo] > 0:
			var linha := _linha(vigores)
			linha.add_child(Gema.criar(tipo, "", 20))
			linha.add_child(Estilo.rotulo("gera %d, custa %d" % [e.gera[tipo], e.custa[tipo]], 13, Estilo.VIGOR[tipo].lightened(0.35)))
	var curva := Curva.new()
	for id: String in cartas:
		if Cartas.obter(id).tipo != "vigor":
			curva.colunas[clampi(_custo_total(id), 1, 5) - 1] += 1
	numeros.add_child(curva)
	_resumo.add_child(Estilo.rotulo(("Mão inicial: %.1f cartas de vigor, que geram %.1f" % [e.vigor_por_mao, e.pontos_por_mao]).replace(".", ","), 13, Color("e2d3b2")))
	_resumo.add_child(Estilo.rotulo("Chance de vir sem vigor: %d%%" % roundi(e.mao_sem_vigor * 100), 13,
		Color("ff8a78") if e.mao_sem_vigor > 0.15 else Color("6fd08c")))


func _partes() -> Array:
	return [["vigor", Estilo.DESTAQUE, "Vigor"], ["truque", Estilo.MOLDURAS.truque, "Truques"], ["habilidade", Estilo.SUBTIPOS.tatica, "Habilidades"]]


## Proporção entre vigor, truques e habilidades, com a marca do mínimo de vigor.
func _barra(e: Dictionary) -> Control:
	var barra := Control.new()
	barra.custom_minimum_size.y = 16
	barra.tooltip_text = "A marca branca é o mínimo de vigor: %d%% do baralho." % roundi(Balanceamento.VIGOR_MINIMO * 100)
	barra.draw.connect(func() -> void:
		var x := 0.0
		for par: Array in _partes():
			var largura: float = barra.size.x * e[par[0]] / e.total
			barra.draw_rect(Rect2(x, 2, largura, 12), par[1])
			barra.draw_rect(Rect2(x, 2, largura, 12), Color(0, 0, 0, 0.6), false, 1)
			x += largura
		var minimo := barra.size.x * Balanceamento.VIGOR_MINIMO
		barra.draw_rect(Rect2(minimo - 2.5, 0, 5, 16), Color.BLACK)
		barra.draw_rect(Rect2(minimo - 1.5, 0, 3, 16), Color.WHITE))
	return barra


func _salvar() -> void:
	var nome := _nome.text.strip_edges()
	var cartas := baralho()
	if _na_campanha:
		var recusas := Campanha.recusas_baralho(config, cartas)
		if recusas.is_empty():
			montado.emit(cartas)
		else:
			_erro.text = recusas[0]
		return
	var recusa := BaralhosSalvos.motivo_nome(nome, _nome_original)
	if recusa != "":
		_erro.text = recusa
	elif cartas.size() < Balanceamento.MAO:
		_erro.text = "O baralho precisa de pelo menos %d cartas." % Balanceamento.MAO
	elif not Personagem.excessos(cartas).is_empty():
		_erro.text = "Há cartas acima do limite de cópias."
	else:
		config.nome = nome
		config.nivel = int(_nivel.value)
		config.baralho = cartas
		if BaralhosSalvos.salvar(config):
			if _nome_original not in ["", nome]:
				BaralhosSalvos.apagar(_nome_original)
			salvo.emit(nome)
		else:
			_erro.text = "Não foi possível salvar o arquivo."


## Quantas cartas de ação há de cada custo.
class Curva extends Control:
	var colunas: Array[int] = [0, 0, 0, 0, 0]

	func _init() -> void:
		custom_minimum_size = Vector2(150, 72)
		tooltip_text = "Cartas de ação por custo"

	func _draw() -> void:
		var maior := maxi(3, colunas.max())
		var passo := size.x / colunas.size()
		var fonte := Estilo.fonte_numero()
		var base := size.y - 15
		for i in colunas.size():
			var altura := (base - 14) * colunas[i] / maior
			var x := i * passo + 3
			draw_rect(Rect2(x, base - altura, passo - 6, altura), Color("b98a3a"))
			draw_string(fonte, Vector2(i * passo, size.y - 2), "5+" if i == 4 else str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, passo, 12, Estilo.APAGADO)
			if colunas[i] > 0:
				draw_string(fonte, Vector2(i * passo, base - altura - 3), str(colunas[i]), HORIZONTAL_ALIGNMENT_CENTER, passo, 13, Estilo.TEXTO)
		draw_line(Vector2(0, base), Vector2(size.x, base), Estilo.BORDA, 1.0)
