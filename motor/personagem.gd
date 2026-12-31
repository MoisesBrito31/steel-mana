class_name Personagem
extends RefCounted
## Estado de um personagem durante o combate.

var indice := 0
var time := 0
var nome := ""
var nivel := 1
var vida := Balanceamento.VIDA
var vida_max := Balanceamento.VIDA
var pos := Vector2i.ZERO

var reserva := {"F": 0, "D": 0, "I": 0}
var baralho: Array[String] = []
var mao: Array[String] = []
var descarte: Array[String] = []
var melhorias: Array[String] = []
## Cartas de uso único já jogadas: saíram do jogo.
var gastas: Array[String] = []

## Só dos monstros: ficha em MonstrosDB e valores que substituem os dos personagens.
var monstro := ""
var variante := ""
var tracos: Array = []
## Dano ganho com a Vingança.
var vinganca := 0
var movimento_base := Balanceamento.MOVIMENTO
var tamanho_mao := Balanceamento.MAO
var agilidade := 0
var remontou := false
var furioso := false

var arma := ""
var armadura := ""
var escudo := ""

## Efeitos temporários: {chave, valor, de, ate} (números de turno).
var temps: Array[Dictionary] = []
## Condição -> último turno em que vale.
var condicoes := {}
var compra_ate := 0

# Reiniciados a cada turno.
var mov_gasto := 0
## Já recebeu o movimento da trilha neste turno.
var trilha := false
var modos_usados := {}
var acumulos := {}
var atacou := false
var causou_dano := false
var usou_magia_ataque := false


static func criar(config: Dictionary) -> Personagem:
	var p := Personagem.new()
	p.nome = config.nome
	p.nivel = config.get("nivel", Balanceamento.NIVEL)
	p.arma = config.get("arma", "")
	p.armadura = config.get("armadura", "")
	p.escudo = config.get("escudo", "")
	for id: String in config.baralho:
		p.baralho.append(id)
	p.monstro = config.get("monstro", "")
	if p.monstro != "":
		var ficha: Dictionary = MonstrosDB.FICHAS[p.monstro]
		p.variante = config.get("variante", "")
		p.tracos = MonstrosDB.tracos(p.monstro + (":" + p.variante if p.variante != "" else ""))
		p.vida = ficha.vida
		p.vida_max = ficha.vida
		p.movimento_base = ficha.movimento
		p.tamanho_mao = ficha.mao
		p.agilidade = ficha.agilidade
		p.reserva.M = 0
	# A campanha traz a vida que sobrou da sala anterior e chefes mais resistentes.
	p.vida_max = config.get("vida_max", p.vida_max)
	p.vida = mini(config.get("vida", p.vida_max), p.vida_max)
	return p


## Cartas de Fadiga que o personagem carrega, em qualquer lugar.
func fadigas() -> int:
	return baralho.count("fadiga") + mao.count("fadiga") + descarte.count("fadiga")


func traco(id: String) -> bool:
	return id in tracos


## Problemas que impedem a partida; vazio se estiver tudo certo.
static func validar(config: Dictionary) -> PackedStringArray:
	var erros := excessos(config.baralho)
	if config.baralho.size() < Balanceamento.MAO:
		erros.append("O baralho precisa de pelo menos %d cartas." % Balanceamento.MAO)
	if config.get("escudo", "") != "" and config.get("arma", "") != "" and CorposDB.ARMAS[config.arma].maos == 2:
		erros.append("Arma de duas mãos impede o uso de escudo.")
	return erros


## Cartas com mais cópias do que o permitido.
static func excessos(baralho: Array) -> PackedStringArray:
	var lista: PackedStringArray = []
	var vistas := {}
	for id: String in baralho:
		vistas[id] = vistas.get(id, 0) + 1
	for id: String in vistas:
		var limite := Cartas.limite_copias(id)
		if limite > 0 and vistas[id] > limite:
			lista.append("%s: %d cópias, limite %d." % [Cartas.nome(id), vistas[id], limite])
	return lista


## Limites de construção ultrapassados. Durante os testes, não impedem a partida.
static func avisos(config: Dictionary) -> PackedStringArray:
	var lista: PackedStringArray = []
	var nivel_base: int = config.get("nivel", Balanceamento.NIVEL)
	var vigor := 0
	var total_truques := 0
	var acima: PackedStringArray = []
	var melhorados := {}
	for id: String in config.baralho:
		match Cartas.obter(id).get("tipo", ""):
			"vigor":
				vigor += 1
				var grau: int = Cartas.obter(id).get("grau", 0)
				melhorados[grau] = melhorados.get(grau, 0) + 1
			"truque":
				total_truques += 1
			"habilidade":
				if Cartas.obter(id).nivel > nivel_base and not Cartas.nome(id) in acima:
					acima.append(Cartas.nome(id))
	var total: int = config.baralho.size()
	var minimo := ceili(total * Balanceamento.VIGOR_MINIMO - 0.0001)
	if vigor < minimo:
		lista.append("Vigor: %d cartas, mínimo %d (%d%% do baralho)." % [vigor, minimo, roundi(Balanceamento.VIGOR_MINIMO * 100)])
	for grau: int in melhorados:
		if grau > 0 and melhorados[grau] > VigorDB.espacos(grau, nivel_base):
			lista.append("Melhorias de vigor de %s: %d no baralho, limite %d." % [["nível 1 e 2", "nível 3 e 4", "nível 5"][grau - 1], melhorados[grau], VigorDB.espacos(grau, nivel_base)])
	if total_truques > nivel_base:
		lista.append("Truques: %d cartas, limite %d." % [total_truques, nivel_base])
	if not acima.is_empty():
		lista.append("Acima do nível %d: %s." % [nivel_base, ", ".join(acima)])
	return lista


func clonar() -> Personagem:
	var n := Personagem.new()
	for campo: String in ["indice", "time", "nome", "nivel", "vida", "vida_max", "pos", "arma", "armadura", "escudo",
			"monstro", "variante", "tracos", "vinganca", "movimento_base", "tamanho_mao", "agilidade", "remontou", "furioso", "compra_ate", "mov_gasto", "trilha", "atacou", "causou_dano", "usou_magia_ataque"]:
		n.set(campo, get(campo))
	n.reserva = reserva.duplicate()
	n.baralho = baralho.duplicate()
	n.mao = mao.duplicate()
	n.descarte = descarte.duplicate()
	n.melhorias = melhorias.duplicate()
	n.gastas = gastas.duplicate()
	n.temps = temps.duplicate()
	n.condicoes = condicoes.duplicate()
	n.modos_usados = modos_usados.duplicate()
	n.acumulos = acumulos.duplicate()
	return n


## Cartas na mão que contam para o tamanho dela. As de uso único não ocupam lugar.
func mao_ocupada() -> int:
	return mao.filter(func(id: String) -> bool: return not Cartas.obter(id).get("unica", false)).size()


func vivo() -> bool:
	return vida > 0


func soma(chave: String, turno: int) -> int:
	var total := 0
	for t in temps:
		if t.chave == chave and t.de <= turno and turno <= t.ate:
			total += t.valor
	return total


## Soma e remove: usado por bônus que valem só para o próximo golpe.
func consumir(chave: String, turno: int) -> int:
	var total := soma(chave, turno)
	temps = temps.filter(func(t: Dictionary) -> bool: return t.chave != chave or t.de > turno)
	return total


func com_condicao(condicao: String, turno: int) -> bool:
	return condicoes.get(condicao, 0) >= turno


func dados_arma() -> Dictionary:
	return CorposDB.ARMAS.get(arma, MonstrosDB.ARMAS.get(arma, {}))


func movimento_maximo(turno: int) -> int:
	var total := movimento_base + soma("movimento", turno)
	total += CorposDB.ARMADURAS.get(armadura, {}).get("movimento", 0)
	total += CorposDB.ESCUDOS.get(escudo, {}).get("movimento", 0)
	if com_condicao("lento", turno):
		total -= Balanceamento.LENTIDAO
	return maxi(0, total)


func movimento_disponivel(turno: int) -> int:
	if com_condicao("enraizado", turno) or com_condicao("atordoado", turno):
		return 0
	return maxi(0, movimento_maximo(turno) - mov_gasto)


func novo_turno(turno: int) -> void:
	mov_gasto = 0
	trilha = false
	modos_usados = {}
	acumulos = {}
	atacou = false
	causou_dano = false
	usou_magia_ataque = false
	temps = temps.filter(func(t: Dictionary) -> bool: return t.ate >= turno)
	for condicao: String in condicoes.keys():
		if condicoes[condicao] < turno:
			condicoes.erase(condicao)
