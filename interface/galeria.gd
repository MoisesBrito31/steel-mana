class_name Galeria
extends Control
## Escolha de personagem: os criados pelo jogador e os prontos, com classe, nível e equipamento.

signal escolhido(modelo: String)
signal editar(modelo: String, copia: bool)
signal apagado(nome: String)
signal criar
signal fechado

const LARGURA := 222

## Filtros mantidos ao reabrir; "" e 0 mostram tudo.
static var classe := ""
static var nivel := 0
## Último nível visto nas fichas dos prontos, quando o filtro mostra todos.
static var _nivel_pronto := 3

var _time := 0
var _atual := ""
## Seção -> lista de {no, config, modelo}. As dos prontos também têm arquetipo, niveis, selos e contagem.
var _fichas := {"meus": [], "prontos": []}
var _titulos := {}
var _grades := {}
var _vazio := Estilo.rotulo("Você ainda não criou nenhum personagem.", 15, Estilo.APAGADO)
var _confirmacao: Control


static func criar_para(time: int, atual: String) -> Galeria:
	var g := Galeria.new()
	g._time = time
	g._atual = atual
	return g


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color(0.04, 0.02, 0.01, 0.75)
	add_child(fundo)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", Estilo.couro(22))
	add_child(painel)
	painel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 10)
	painel.add_child(coluna)
	coluna.add_child(_criar_topo())
	coluna.add_child(_criar_filtros())
	var rolagem := ScrollContainer.new()
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	coluna.add_child(rolagem)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 10)
	rolagem.add_child(lista)
	for secao: String in ["meus", "prontos"]:
		_titulos[secao] = Estilo.titulo("", 20, Estilo.DESTAQUE)
		lista.add_child(_titulos[secao])
		if secao == "meus":
			lista.add_child(_vazio)
		var grade := HFlowContainer.new()
		grade.add_theme_constant_override("h_separation", 14)
		grade.add_theme_constant_override("v_separation", 14)
		lista.add_child(grade)
		_grades[secao] = grade
	var salvos := BaralhosSalvos.todos()
	for nome: String in salvos:
		_adicionar("meus", Preparacao.SALVO + nome, salvos[nome])
	if PersonagensDB.MODELOS.has(_atual):
		_nivel_pronto = PersonagensDB.MODELOS[_atual].nivel
	for id: String in PersonagensDB.ARQUETIPOS:
		var modelo := PersonagensDB.id_modelo(id, _nivel_pronto)
		_adicionar("prontos", modelo, PersonagensDB.MODELOS[modelo], id)
	_filtrar()


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _confirmacao != null:
			_fechar_confirmacao()
		else:
			fechado.emit()


func _criar_topo() -> Control:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	var titulo := Estilo.titulo("Personagem do time " + Combate.NOMES_TIME[_time], 26, Estilo.TIMES[_time].lightened(0.25))
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(titulo)
	linha.add_child(Estilo.colorir(Estilo.botao("Criar personagem", func() -> void: criar.emit()), Estilo.DESTAQUE))
	linha.add_child(Estilo.botao("Voltar", func() -> void: fechado.emit()))
	return linha


func _criar_filtros() -> Control:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 6)
	linha.add_child(Estilo.rotulo("Classe", 14, Estilo.APAGADO))
	var opcoes := {"": "Todas"}
	for id in PersonagensDB.CLASSES:
		opcoes[id] = PersonagensDB.NOMES_CLASSE[id]
	var grupo := ButtonGroup.new()
	for id: String in opcoes:
		var b := Estilo.botao_filtro(opcoes[id], Estilo.MOLDURAS.get(id, Estilo.DESTAQUE))
		b.button_group = grupo
		b.button_pressed = classe == id
		b.pressed.connect(func() -> void:
			classe = id
			_filtrar())
		linha.add_child(b)
	linha.add_child(VSeparator.new())
	linha.add_child(Estilo.rotulo("Nível", 14, Estilo.APAGADO))
	grupo = ButtonGroup.new()
	for n in 6:
		var b := Estilo.botao_filtro("Todos" if n == 0 else str(n), Estilo.DESTAQUE)
		b.button_group = grupo
		b.button_pressed = nivel == n
		b.pressed.connect(func() -> void:
			nivel = n
			if n > 0:
				_nivel_pronto = n
				for ficha: Dictionary in _fichas.prontos:
					_mudar_nivel(ficha, n)
			_filtrar())
		linha.add_child(b)
	return linha


func _filtrar() -> void:
	for secao: String in _fichas:
		var visiveis := 0
		for ficha: Dictionary in _fichas[secao]:
			ficha.no.visible = classe in ["", ficha.config.classe] and (ficha.arquetipo != "" or nivel in [0, int(ficha.config.nivel)])
			visiveis += int(ficha.no.visible)
		_titulos[secao].text = "%s (%d)" % ["Seus personagens" if secao == "meus" else "Personagens prontos", visiveis]
	_vazio.visible = _fichas.meus.is_empty()


func _adicionar(secao: String, modelo: String, config: Dictionary, arquetipo := "") -> void:
	var dados := {"config": config, "modelo": modelo, "arquetipo": arquetipo}
	dados.no = _criar_ficha(dados)
	_grades[secao].add_child(dados.no)
	_fichas[secao].append(dados)
	_atualizar_ficha(dados)


## Troca a versão mostrada na ficha de um personagem pronto.
func _mudar_nivel(dados: Dictionary, n: int) -> void:
	dados.modelo = PersonagensDB.id_modelo(dados.arquetipo, n)
	dados.config = PersonagensDB.MODELOS[dados.modelo]
	dados.niveis[n - 1].button_pressed = true
	_atualizar_ficha(dados)


## Refaz o que muda com o nível: moldura, etiquetas e contagem de cartas.
func _atualizar_ficha(dados: Dictionary) -> void:
	var config: Dictionary = dados.config
	var cor: Color = Estilo.MOLDURAS[config.classe]
	var borda := Estilo.DESTAQUE if dados.modelo == _atual else cor.darkened(0.2)
	dados.botao.add_theme_stylebox_override("normal", Estilo.caixa(cor.darkened(0.75), borda, 3, 0, 6))
	for filho in dados.selos.get_children():
		filho.queue_free()
	dados.selos.add_child(Estilo.selos_personagem(config))
	var e := Estatisticas.calcular(config.baralho)
	dados.contagem.text = "%d cartas" % e.total
	var equipado: PackedStringArray = []
	for espaco: String in ["arma", "armadura", "escudo"]:
		if config[espaco] != "":
			equipado.append(CorposDB.ficha(espaco, config[espaco]).nome)
	dados.botao.tooltip_text = "%s, nível %d\n%s\n%d cartas, %d de vigor" % [config.nome, config.nivel, ", ".join(equipado), e.total, e.vigor]


## Clicar na ficha escolhe o personagem. Embaixo ficam os níveis, nos prontos, e as ações.
func _criar_ficha(dados: Dictionary) -> Control:
	var config: Dictionary = dados.config
	var meu: bool = dados.arquetipo == ""
	var cor: Color = Estilo.MOLDURAS[config.classe]
	var ficha := VBoxContainer.new()
	ficha.add_theme_constant_override("separation", 4)
	var b := Estilo.botao("", func() -> void: escolhido.emit(dados.modelo))
	dados.botao = b
	b.custom_minimum_size = Vector2(LARGURA, 232)
	b.clip_contents = true
	for estado: String in ["hover", "pressed"]:
		b.add_theme_stylebox_override(estado, Estilo.com_sombra(Estilo.caixa(cor.darkened(0.6), Estilo.DESTAQUE, 3, 0, 6), 8, Color(Estilo.DESTAQUE, 0.35)))
	ficha.add_child(b)
	var p := Personagem.criar(config)
	p.time = _time
	var estudio := Tabuleiro.estudio_de(p, config.classe, Vector2i(432, 300), Vector3(0, 1.0, 0), 1.35)
	b.add_child(estudio)
	var coluna := VBoxContainer.new()
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_theme_constant_override("separation", 4)
	b.add_child(coluna)
	coluna.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
	coluna.add_child(Estilo.imagem(estudio.get_texture(), Vector2(0, 146)))
	var nome := Estilo.titulo(config.nome, 17 if str(config.nome).length() < 20 else 14)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.clip_text = true
	coluna.add_child(nome)
	dados.selos = CenterContainer.new()
	dados.selos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(dados.selos)
	var itens := HBoxContainer.new()
	itens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	itens.alignment = BoxContainer.ALIGNMENT_CENTER
	itens.add_theme_constant_override("separation", 4)
	coluna.add_child(itens)
	for espaco: String in ["arma", "armadura", "escudo"]:
		if config[espaco] != "":
			itens.add_child(Estilo.imagem(Estilo.arte(config[espaco]), Vector2(44, 26)))
	dados.contagem = Estilo.rotulo("", 13, Estilo.APAGADO)
	itens.add_child(dados.contagem)
	if not meu:
		ficha.add_child(_criar_niveis(dados))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 4)
	ficha.add_child(linha)
	var botoes := [Estilo.botao("Copiar" if meu else "Usar como base", func() -> void: editar.emit(dados.modelo, true),
		"Abre uma cópia para você mudar e salvar com outro nome.")]
	if meu:
		botoes.push_front(Estilo.botao("Editar", func() -> void: editar.emit(dados.modelo, false)))
		botoes.append(Estilo.botao("Apagar", _confirmar.bind(config.nome, ficha)))
	for acao: Button in botoes:
		acao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		acao.add_theme_font_size_override("font_size", 13)
		linha.add_child(acao)
	return ficha


func _criar_niveis(dados: Dictionary) -> Control:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 4)
	linha.add_child(Estilo.rotulo("Nível", 13, Estilo.APAGADO))
	var grupo := ButtonGroup.new()
	dados.niveis = []
	for n in range(1, PersonagensDB.ARQUETIPOS[dados.arquetipo].niveis.size() + 1):
		var b := Estilo.botao_filtro(str(n), Estilo.DESTAQUE)
		b.button_group = grupo
		b.button_pressed = n == dados.config.nivel
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_mudar_nivel.bind(dados, n))
		linha.add_child(b)
		dados.niveis.append(b)
	return linha


# --- Apagar ---

func _confirmar(nome: String, ficha: Control) -> void:
	_confirmacao = Estilo.dialogo(self)
	var coluna: VBoxContainer = _confirmacao.get_meta("coluna")
	var titulo := Estilo.titulo("Apagar “%s”?" % nome, 22, Estilo.DESTAQUE)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(titulo)
	var texto := Estilo.rotulo("O personagem e o baralho dele serão apagados. Não dá para desfazer.")
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(texto)
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 12)
	coluna.add_child(linha)
	linha.add_child(Estilo.colorir(Estilo.botao("Sim, apagar", func() -> void:
		if not BaralhosSalvos.apagar(nome):
			texto.text = "Não foi possível apagar."
			return
		_fichas.meus = _fichas.meus.filter(func(f: Dictionary) -> bool: return f.no != ficha)
		ficha.queue_free()
		_filtrar()
		_fechar_confirmacao()
		apagado.emit(nome)), Color("a8321f")))
	linha.add_child(Estilo.botao("Cancelar", _fechar_confirmacao))


func _fechar_confirmacao() -> void:
	_confirmacao.queue_free()
	_confirmacao = null
