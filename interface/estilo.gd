class_name Estilo
## Cores, fontes e estilos compartilhados da interface.

const FUNDO := Color("1c130c")
const PAINEL := Color(0.125, 0.085, 0.055, 0.95)
const BORDA := Color("7a5c30")
const TEXTO := Color("f3e6c8")
const APAGADO := Color("b8a587")
const DESTAQUE := Color("e8bb58")
const TIMES: Array[Color] = [Color("4a86d0"), Color("d0503f")]
## Tinta usada sobre pergaminho.
const TINTA := Color("2e1d10")
const TINTA_TITULO := Color("6e1a10")
const VIGOR := {"F": Color("d9574a"), "D": Color("4caf6d"), "I": Color("5b8def"), "M": Color("b04fc4")}
const NOMES_VIGOR := {"F": "Força", "D": "Destreza", "I": "Inteligência", "M": MonstrosDB.ENERGIA}
const SUBTIPOS := {
	"esquiva": Color("4caf6d"), "movimento": Color("4caf6d"), "defesa": Color("c78a3b"),
	"ataque": Color("d9574a"), "reacao": Color("e08a3c"), "analise": Color("5b8def"), "tatica": Color("8a6fd6"),
	"melhoria": Color("c9a93c"), "fadiga": Color("6b7280"), "equipamento": Color("7d8a9c"),
}
const NOMES := {
	"esquiva": "Esquiva", "movimento": "Movimento", "defesa": "Defesa", "ataque": "Ataque",
	"reacao": "Reação de ataque",
	"analise": "Análise", "tatica": "Tática", "melhoria": "Melhoria", "fadiga": "Desvantagem",
	"vigor": "Vigor", "equipamento": "Equipamento",
}
## Cor da moldura da carta: aço para o soldado, mana para o mago, bronze para truques.
const MOLDURAS := {"soldado": Color("8f979f"), "mago": Color("7a5cb8"), "truque": Color("a87a3c"), "monstro": Color("8a4468")}

static var _fontes := {}


static func _fonte(chave: String, nomes: PackedStringArray, peso: int) -> Font:
	if not _fontes.has(chave):
		var f := SystemFont.new()
		f.font_names = nomes
		f.font_weight = peso
		# Mantém o texto nítido quando as cartas são reduzidas na mão.
		f.generate_mipmaps = true
		_fontes[chave] = f
	return _fontes[chave]


static func fonte_titulo() -> Font:
	return _fonte("titulo", ["Palatino Linotype", "Book Antiqua", "Palatino", "Georgia", "serif"], 700)


static func fonte_texto() -> Font:
	return _fonte("texto", ["Palatino Linotype", "Book Antiqua", "Palatino", "Georgia", "serif"], 400)


static func fonte_numero() -> Font:
	return _fonte("numero", ["Palatino Linotype", "Book Antiqua", "Palatino", "serif"], 700)


static func cor_vida(fracao: float) -> Color:
	return Color("d9483b").lerp(Color("e0b040"), clampf(fracao * 2, 0, 1)).lerp(Color("55c878"), clampf(fracao * 2 - 1, 0, 1))


static func caixa(fundo: Color, borda := BORDA, largura := 1, margem := 10, canto := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fundo
	s.border_color = borda
	s.set_border_width_all(largura)
	s.set_corner_radius_all(canto)
	s.set_content_margin_all(margem)
	return s


static func com_sombra(s: StyleBoxFlat, tamanho := 8, cor := Color(0, 0, 0, 0.45)) -> StyleBoxFlat:
	s.shadow_size = tamanho
	s.shadow_color = cor
	return s


## Moldura feita de textura, dividida em nove partes para não deformar os cantos.
static func quadro(nome: String, lado: int, borda: int, margem: int, tom := Color.WHITE) -> StyleBoxTexture:
	var chave := "%s%d" % [nome, lado]
	if not _fontes.has(chave):
		var imagem: Image = (load("res://arte/texturas/%s.png" % nome) as Texture2D).get_image()
		imagem.resize(lado, lado, Image.INTERPOLATE_LANCZOS)
		_fontes[chave] = ImageTexture.create_from_image(imagem)
	var s := StyleBoxTexture.new()
	s.texture = _fontes[chave]
	s.set_texture_margin_all(borda)
	s.set_content_margin_all(margem)
	s.modulate_color = tom
	return s


static func couro(margem := 16) -> StyleBoxTexture:
	return quadro("couro", 176, 25, margem)


static func madeira(margem := 9, tom := Color.WHITE) -> StyleBoxTexture:
	return quadro("madeira_ui", 104, 10, margem, tom)


static func pergaminho(margem := 24) -> StyleBoxTexture:
	return quadro("pergaminho", 256, 26, margem)


static func tema() -> Theme:
	var t := Theme.new()
	t.default_font = fonte_texto()
	t.default_font_size = 16
	t.set_color("font_color", "Label", TEXTO)
	t.set_stylebox("panel", "PanelContainer", couro())
	for classe: String in ["Button", "OptionButton"]:
		t.set_stylebox("normal", classe, madeira(9, Color(0.92, 0.92, 0.92)))
		t.set_stylebox("hover", classe, madeira(9, Color(1.35, 1.25, 1.1)))
		t.set_stylebox("pressed", classe, madeira(9, Color(0.68, 0.64, 0.6)))
		t.set_stylebox("disabled", classe, madeira(9, Color(0.5, 0.5, 0.5, 0.8)))
		t.set_stylebox("focus", classe, StyleBoxEmpty.new())
		t.set_font("font", classe, fonte_titulo())
		t.set_color("font_color", classe, TEXTO)
		t.set_color("font_hover_color", classe, Color("fff4d6"))
		t.set_color("font_disabled_color", classe, Color("8c7c66"))
	t.set_stylebox("panel", "PopupMenu", caixa(Color("2a1b10"), Color("a27a3e"), 2, 8, 2))
	t.set_stylebox("hover", "PopupMenu", caixa(Color("6b4522"), DESTAQUE, 1, 4, 2))
	t.set_color("font_color", "PopupMenu", TEXTO)
	t.set_stylebox("normal", "LineEdit", caixa(Color("120b07"), BORDA, 1, 8, 2))
	t.set_stylebox("focus", "LineEdit", caixa(Color("120b07"), DESTAQUE, 1, 8, 2))
	t.set_stylebox("panel", "TooltipPanel", pergaminho(16))
	t.set_font_size("font_size", "TooltipLabel", 15)
	t.set_color("font_color", "TooltipLabel", TINTA)
	t.set_color("font_shadow_color", "TooltipLabel", Color.TRANSPARENT)
	var trilho := caixa(Color("120b07"), BORDA, 1, 4, 3)
	t.set_stylebox("slider", "HSlider", trilho)
	t.set_stylebox("grabber_area", "HSlider", caixa(Color("a27a3e"), BORDA, 1, 4, 3))
	t.set_stylebox("grabber_area_highlight", "HSlider", caixa(DESTAQUE, BORDA, 1, 4, 3))
	return t


static func rotulo(texto: String, tamanho := 15, cor := TEXTO) -> Label:
	var l := Label.new()
	l.text = texto
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	return l


static func titulo(texto: String, tamanho := 20, cor := TEXTO) -> Label:
	var l := rotulo(texto, tamanho, cor)
	l.add_theme_font_override("font", fonte_titulo())
	return l


static func botao(texto: String, acao: Callable, dica := "") -> Button:
	var b := Button.new()
	b.text = texto
	b.tooltip_text = dica
	b.pressed.connect(func() -> void: Som.tocar("botao"))
	b.pressed.connect(acao)
	return b


## Botão que fica aceso, na cor do que filtra, enquanto está ligado.
static func botao_filtro(texto: String, cor: Color) -> Button:
	var b := botao(texto, func() -> void: pass)
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(32, 32)
	b.add_theme_font_size_override("font_size", 14)
	var apagado := caixa(cor.darkened(0.78), cor.darkened(0.3), 1, 0, 5)
	var aceso := caixa(cor.darkened(0.25), Color("fff0c4"), 2, 0, 5)
	for s: StyleBoxFlat in [apagado, aceso]:
		s.content_margin_left = 10
		s.content_margin_right = 10
	var sobre := apagado.duplicate()
	sobre.bg_color = cor.darkened(0.6)
	b.add_theme_stylebox_override("normal", apagado)
	b.add_theme_stylebox_override("hover", sobre)
	b.add_theme_stylebox_override("pressed", aceso)
	b.add_theme_stylebox_override("hover_pressed", aceso)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	return b


## Etiqueta colorida com um texto curto.
static func selo(texto: String, cor: Color) -> PanelContainer:
	var s := PanelContainer.new()
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fundo := caixa(cor.darkened(0.45), cor.lightened(0.2), 1, 1, 5)
	fundo.content_margin_left = 9
	fundo.content_margin_right = 9
	s.add_theme_stylebox_override("panel", fundo)
	s.add_child(titulo(texto, 14, Color("fff4d6")))
	return s


## Classe e nível lado a lado.
static func selos_personagem(config: Dictionary) -> HBoxContainer:
	var linha := HBoxContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 6)
	linha.add_child(selo(PersonagensDB.NOMES_CLASSE[config.classe], MOLDURAS[config.classe]))
	linha.add_child(selo("Nível %d" % config.nivel, Color("b98a2e")))
	return linha


## Janela centralizada sobre um fundo escuro. O conteúdo entra em get_meta("coluna").
static func dialogo(pai: Control) -> Control:
	var tela := ColorRect.new()
	tela.color = Color(0.04, 0.02, 0.01, 0.75)
	pai.add_child(tela)
	tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centro := CenterContainer.new()
	tela.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", couro(26))
	centro.add_child(painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 14)
	painel.add_child(coluna)
	tela.set_meta("coluna", coluna)
	return tela


## Pinta o botão com uma cor própria, para a ação principal ou um tipo de vigor.
static func colorir(b: Button, cor: Color) -> Button:
	var tom := Color(cor.r * 1.5 + 0.35, cor.g * 1.5 + 0.35, cor.b * 1.5 + 0.35)
	b.add_theme_stylebox_override("normal", madeira(9, tom))
	b.add_theme_stylebox_override("hover", madeira(9, Color(tom.r * 1.3, tom.g * 1.3, tom.b * 1.3)))
	b.add_theme_stylebox_override("pressed", madeira(9, Color(tom.r * 0.7, tom.g * 0.7, tom.b * 0.7)))
	return b


static func arte(id: String) -> Texture2D:
	# Uma imagem PNG com o mesmo nome tem preferência sobre o desenho padrão.
	for extensao: String in ["png", "svg"]:
		var caminho := "res://arte/cartas/%s.%s" % [id, extensao]
		if ResourceLoader.exists(caminho):
			return load(caminho)
	return null


static func imagem(textura: Texture2D, tamanho: Vector2, cobrir := true) -> TextureRect:
	var i := TextureRect.new()
	i.texture = textura
	i.custom_minimum_size = tamanho
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cobrir else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i
