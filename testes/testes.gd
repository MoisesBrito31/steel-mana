extends SceneTree
## Regras:   godot --headless --path <projeto> --script res://testes/testes.gd
## IA:       o mesmo comando seguido de "-- ia=0" (0 a 5)
## Partidas: o mesmo comando seguido de "-- lote=0" (lotes 0 a 3, 4 com os monstros e 5 com times; podem rodar em paralelo)

var falhas := 0
var total := 0


func _initialize() -> void:
	var lote := -1
	var ia := -1
	for argumento in OS.get_cmdline_user_args():
		if argumento.begins_with("lote="):
			lote = argumento.trim_prefix("lote=").to_int()
		elif argumento.begins_with("ia="):
			ia = argumento.trim_prefix("ia=").to_int()
	if ia >= 0:
		partidas_ia(ia)
	elif lote >= 0:
		partidas_aleatorias(lote)
	else:
		for metodo in get_method_list():
			if str(metodo.name).begins_with("teste_"):
				call(metodo.name)
	print("%d verificações, %d falhas" % [total, falhas])
	quit(1 if falhas > 0 else 0)


func ok(condicao: bool, texto: String) -> void:
	total += 1
	if not condicao:
		falhas += 1
		print("FALHOU: ", texto)


func igual(obtido: Variant, esperado: Variant, texto: String) -> void:
	ok(obtido == esperado, "%s (esperado %s, obtido %s)" % [texto, esperado, obtido])


# --- Campanha ---

func teste_campanha_guilda_e_dias() -> void:
	var c := Campanha.nova(3)
	igual(c.candidatos.size(), CampanhaDB.CANDIDATOS, "a guilda abre com candidatos")
	igual(c.calaboucos.size(), CampanhaDB.ABERTOS_INICIAIS, "calabouços iniciais")
	ok(c.candidatos[0].classe == "soldado" and c.candidatos[1].classe == "mago", "há sempre um soldado e um mago")
	ok(c.candidatos[0].preco + c.candidatos[1].preco <= CampanhaDB.OURO_INICIAL, "o ouro inicial paga dois aventureiros")
	var h: Dictionary = c.candidatos[0]
	var antes := c.ouro
	igual(c.contratar(h.id), "", "contratar")
	igual(c.ouro, antes - h.preco, "a contratação é paga")
	ok(c.contratar(h.id) != "", "não se contrata duas vezes")
	c.ouro = 1000
	h.caido = true
	ok(c.treinar(h.id) != "", "caído não treina")
	igual(c.curar(h.id), "", "enfermaria")
	igual(c.ouro, 1000 - c.custo_cura(h), "a cura é paga")
	ok(c.curar(h.id) != "", "não se paga a cura duas vezes")
	for i in CampanhaDB.DIAS_CURA:
		ok(h.caido, "a cura leva dias")
		c.passar_dia()
	ok(not h.caido and c.pronto(h), "a cura termina")
	igual(c.treinar(h.id), "", "treino de nível")
	for i in CampanhaDB.DIAS_TREINO:
		c.passar_dia()
	igual(h.nivel, 2, "o treino sobe o nível")
	var carta: String = c.licoes(h)[0]
	igual(c.aprender(h.id, carta), "", "aprender habilidade")
	c.passar_dia()
	ok(carta in h.habilidades and not carta in c.licoes(h), "a habilidade entra no arsenal")
	c.ouro = 0
	ok(c.dispensar(h.id) != "", "a dispensa tem multa")
	c.ouro = c.multa(h)
	igual(c.dispensar(h.id), "", "dispensar")
	igual([c.ouro, c.herois.size()], [0, 0], "a multa é paga e o aventureiro sai")
	ok(c.faliu(), "sem ninguém e sem ouro, a campanha acaba")
	c.deposito = {"coroa_perdida": 1}
	ok(not c.faliu(), "o que há para vender ainda conta")


func teste_campanha_mercado_e_baralho() -> void:
	var c := Campanha.nova(3)
	c.ouro = 1000
	var h := c._criar_candidato(1, "soldado")
	h.merge({"arma": "espada", "escudo": "escudo_madeira", "armadura": ""}, true)
	c.herois.append(h)
	ok(c.equipar(h.id, "arma", "martelo") != "", "só se equipa o que está no depósito")
	igual(c.comprar("martelo"), "", "comprar")
	igual(c.ouro, 1000 - CampanhaDB.PRECOS.martelo, "a compra é paga")
	igual(c.equipar(h.id, "arma", "martelo"), "", "equipar")
	igual([h.arma, h.escudo], ["martelo", ""], "a arma de duas mãos tira o escudo")
	igual(c.deposito, {"espada": 1, "escudo_madeira": 1}, "o que saiu volta ao depósito")
	ok(c.equipar(h.id, "escudo", "escudo_madeira") != "", "duas mãos impedem o escudo")
	ok(c.equipar(h.id, "arma", "") != "", "ninguém fica desarmado")
	var antes := c.ouro
	c.deposito.pele_lobo = 3
	igual(c.vender("pele_lobo", 3), "", "vender")
	igual(c.ouro, antes + 3 * CampanhaDB.ITENS.pele_lobo.valor, "a venda é recebida")
	ok(c.vender("pele_lobo") != "", "não se vende o que não se tem")
	ok(c.montar(h.id, h.baralho + ["combo"]) != "", "só entram habilidades aprendidas")
	igual(c.montar(h.id, h.baralho), "", "o baralho de origem é válido")
	for id: String in CampanhaDB.PRECOS:
		ok(CampanhaDB.valor(id) < CampanhaDB.PRECOS[id], "revender dá prejuízo: " + id)
		ok(CampanhaDB.espaco(id) != "", "o mercado só vende equipamento que existe: " + id)
	for espaco: String in CorposDB.ESPACOS:
		for id: String in CorposDB.ESPACOS[espaco]:
			ok(CampanhaDB.PRECOS.has(id), "todo equipamento tem preço: " + id)
	for id: String in MonstrosDB.FICHAS:
		igual(CampanhaDB.ESPOLIOS[id].size(), 2, "cada monstro deixa dois itens: " + id)
	# Os baralhos prontos precisam caber nas regras obrigatórias da campanha.
	for id: String in PersonagensDB.MODELOS:
		var m: Dictionary = PersonagensDB.MODELOS[id].duplicate(true)
		m.habilidades = m.baralho
		igual(Campanha.recusas_baralho(m, m.baralho), PackedStringArray(), "baralho pronto válido na campanha: " + id)


func teste_campanha_salarios() -> void:
	var c := Campanha.nova(3)
	var h: Dictionary = c.candidatos[0]
	var g: Dictionary = c.candidatos[1]
	c.ouro = 5000
	c.contratar(h.id)
	igual(h.salario, Campanha.salario_de(h), "contratado no começo da semana, recebe por ela inteira")
	for i in 4:
		c.passar_dia()
	c.herois.append(g)
	c.candidatos.erase(g)
	g.salario = c.salario_proporcional(g)
	igual([c.dias_ate_pagamento(), g.salario], [3, ceili(Campanha.salario_de(g) * 3 / 7.0)], "quem chega no meio recebe pelos dias que faltam")
	var combinado: int = h.salario
	h.nivel = 2
	var carta: String = c.licoes(h)[0]
	h.habilidades.append(carta)
	igual(h.salario, combinado, "o que muda na semana não mexe no valor combinado")
	c.passar_dia()
	c.passar_dia()
	igual([c.ouro, c.folha], [5000 - h.preco, {}], "antes do sétimo dia não se paga")
	c.passar_dia()
	igual(c.ouro, 5000 - h.preco - combinado - ceili(Campanha.salario_de(g) * 3 / 7.0), "no sétimo dia, paga o combinado")
	igual([c.dia, c.folha.pagos.size()], [8, 2], "a folha conta o que foi pago")
	ok(h.salario > combinado and h.salario == Campanha.salario_de(h) and g.salario == Campanha.salario_de(g), "e reajusta para o próximo")
	# Falta de pagamento.
	c.ouro = h.salario
	for i in 7:
		c.passar_dia()
	igual([c.ouro, h.atraso, g.atraso], [0, 0, Campanha.salario_de(g)], "paga quem dá e deve ao resto")
	ok(c.pronto(h) and not c.pronto(g) and c.treinar(g.id) != "", "sem salário, não treina nem parte")
	igual(c.custo_dispensa(g), c.multa(g) + g.atraso, "a dispensa quita o que se deve")
	ok(c.pagar_atraso(g.id) != "", "sem ouro, não quita")
	c.ouro = g.atraso
	igual(c.pagar_atraso(g.id), "", "quita depois")
	ok(c.pronto(g) and c.ouro == 0, "e volta ao trabalho")
	for i in 7:
		c.passar_dia()
	igual(c.herois.size(), 2, "a primeira falta não manda ninguém embora")
	c.expedicao = {"grupo": [h.id]}
	c.dia += 6
	c.passar_dia()
	igual([c.herois, c.folha.sairam], [[h], [g.nome]], "a segunda manda, mas não no meio de uma expedição")
	c.expedicao = {}
	c.dia += 6
	c.passar_dia()
	ok(c.herois.is_empty(), "de volta à cidade, também vai")


func teste_campanha_truques_e_vigor() -> void:
	var c := Campanha.nova(3)
	c.ouro = 1000
	var h := c._criar_candidato(1, "soldado")
	h.baralho = ["vigor_soldado_1_puro", "vigor_forca", "vigor_forca", "vigor_forca", "golpe_oportuno", "posicao_ofensiva"]
	h.habilidades = ["golpe_oportuno", "posicao_ofensiva"]
	c.herois.append(h)
	var acoes := ["golpe_oportuno", "posicao_ofensiva"]
	ok(c.montar(h.id, h.baralho.slice(0, 5) + ["evasao"]) != "", "truque não aprendido não entra")
	ok("evasao" in c.licoes(h) and not "posicao_ofensiva" in c.licoes(h), "os truques estão entre as lições")
	igual(c.aprender(h.id, "evasao"), "", "aprender truque")
	igual(c.ouro, 1000 - CampanhaDB.LICAO_TRUQUE, "o truque é pago")
	c.passar_dia()
	igual(c.montar(h.id, h.baralho.slice(0, 5) + ["evasao"]), "", "depois de aprendido, entra de graça")
	igual(c.montar(h.id, h.baralho.slice(0, 4) + acoes), "", "e sai de graça")
	ok(c.montar(h.id, h.baralho + ["vigor_forca"]) != "" and c.montar(h.id, h.baralho.slice(1)) != "", "a montagem não muda o vigor")
	var antes := c.ouro
	ok(c.treinar_vigor(h.id, h.baralho.slice(0, 4)) != "", "treino sem mudança é recusado")
	ok(c.treinar_vigor(h.id, ["vigor_forca", "vigor_forca"]) != "" and c.ouro == antes, "nem o que deixa o baralho inválido")
	ok(c.treinar_vigor(h.id, ["vigor_mago_1_puro", "vigor_forca", "vigor_forca", "vigor_forca"]) != "", "nem vigor de outra classe")
	var novas := ["vigor_soldado_1_puro", "vigor_forca", "vigor_forca", "vigor_destreza", "vigor_destreza"]
	igual(Campanha.custo_vigor(h, novas), 3 * CampanhaDB.VIGOR_COMUM, "duas postas e uma tirada")
	igual(Campanha.custo_vigor(h, ["vigor_soldado_1_misto", "vigor_forca", "vigor_forca", "vigor_forca"]), CampanhaDB.VIGOR_MELHORIA, "trocar a melhoria")
	igual(Campanha.custo_vigor(h, ["vigor_soldado_1_puro", "vigor_soldado_2_puro", "vigor_forca", "vigor_forca"]), 2 * CampanhaDB.VIGOR_MELHORIA, "a melhoria já inclui tirar uma comum")
	igual(c.treinar_vigor(h.id, novas), "", "treinar vigor")
	igual([c.ouro, h.baralho], [antes - 3 * CampanhaDB.VIGOR_COMUM, novas + acoes], "é pago e muda o baralho")
	ok(not c.pronto(h), "e toma o dia")
	c.passar_dia()
	ok(c.pronto(h), "só um dia")


func _expedicao(semente: int) -> Campanha:
	var c := Campanha.nova(semente)
	for i in 3:
		c.herois.append(c._criar_candidato(1))
	igual(c.partir(c.calaboucos[0].id, c.herois.map(func(h: Dictionary) -> int: return h.id)), "", "partir")
	c.expedicao.combate = {}
	igual(c.chegar(), "", "chegar")
	return c


func teste_campanha_expedicao() -> void:
	var c := _expedicao(5)
	igual(c.dia, 2, "a viagem leva um dia")
	ok(not c.pronto(c.herois[0]), "quem viaja não está à disposição")
	ok(c.descer() != "", "é preciso achar a escada para descer")
	for andar: Array in c.expedicao.andares.slice(0, -1):
		var tipos := andar.map(func(x: Dictionary) -> String: return x.tipo)
		ok(tipos.size() == 5 and tipos.count("escada") == 1 and tipos.count("encontro") >= CampanhaDB.ENCONTROS_MINIMO, "cinco salas, com uma escada: %s" % [tipos])
	c.expedicao.andares[0] = [{"tipo": "tesouro", "aberta": false}, {"tipo": "descanso", "aberta": false}, {"tipo": "encontro", "aberta": false}, {"tipo": "escada", "aberta": false}]
	ok(not c.revelar(0).itens.is_empty() and not c.expedicao.mochila.is_empty(), "o tesouro vai para a mochila")
	ok(c.revelar(0).erro != "", "a sala não se repete")
	ok(not c.pode_descer(), "outra sala não serve de escada")
	c.herois[0].vida = 10
	c.herois[0].fadigas = 2
	igual(c.revelar(1).curas[c.herois[0].nome], [CampanhaDB.DESCANSO, 1], "o descanso cura e tira uma Fadiga")
	igual(c.herois[0].vida, 10 + CampanhaDB.DESCANSO, "o descanso cura")
	c.revelar(2)
	ok(c.voltar() != "" and c.descer() != "", "não se foge de um encontro aberto")
	var configs := c.configs_combate()
	igual(configs[0].vida, 10 + CampanhaDB.DESCANSO, "o combate usa a vida que sobrou")
	var luta := Combate.new()
	luta.iniciar(configs, c.expedicao.combate.mapa, 1)
	igual([luta.personagens[0].vida, luta.personagens[0].vida_max], [15, 30], "a vida atual não muda a máxima")
	igual([luta.personagens[0].fadigas(), luta.personagens[2].fadigas()], [1, 0], "a Fadiga acompanha o baralho no combate seguinte")
	var r := c.resolver_combate(true, [5, 0, 20], [3, 0, 1])
	igual(c.herois[0].fadigas, 3, "a Fadiga ganha na luta continua")
	c.revelar(3)
	ok(c.pode_descer(), "a escada libera a descida")
	ok(r.caidos.size() == 1 and c.herois[1].caido, "quem zera a vida cai")
	ok(not r.itens.is_empty(), "os monstros deixam itens")
	igual(c.de_pe().size(), 2, "o caído não luta mais nesta expedição")
	igual(c.voltar(), "", "voltar")
	c.expedicao.combate = {}
	var mochila: Dictionary = c.expedicao.mochila.duplicate()
	c.chegar()
	igual(c.deposito, mochila, "a mochila chega ao depósito")
	igual([c.herois[0].vida, c.herois[0].fadigas, c.herois[1].caido, c.expedicao], [30, 0, true, {}], "quem está de pé se recupera, e o caído precisa de cura")


func teste_campanha_derrota_chefe_e_ladroes() -> void:
	var c := _expedicao(6)
	c.expedicao.mochila = {"joia_lapidada": 1}
	c.expedicao.combate = {"tipo": "encontro", "inimigos": [{"id": "lobo"}], "mapa": "clareira"}
	var r := c.resolver_combate(false, [0, 0, 0], [0, 0, 0])
	igual(r.perdidos, {"joia_lapidada": 1}, "a derrota perde a mochila")
	ok(c.expedicao.is_empty() and c.deposito.is_empty() and c.herois.all(func(h: Dictionary) -> bool: return h.caido), "todos caem e voltam à cidade")
	c = _expedicao(7)
	var alvo: int = c.expedicao.calabouco
	c.expedicao.andar = c.expedicao.andares.size() - 1
	igual(c.revelar(0).tipo, "chefe", "o chefe guarda o último andar")
	var configs := c.configs_combate()
	igual([configs[3].nome, configs[3].vida], ["Alfa Ancião", 30], "o chefe é mais resistente")
	var antes := c.ouro
	r = c.resolver_combate(true, [30, 30, 30], [0, 0, 0])
	ok(c.calabouco(alvo).is_empty() and c.selados == 1, "vencer o chefe sela o calabouço")
	igual([c.ouro, c.expedicao.fase], [antes + r.recompensa, "volta"], "a recompensa é paga e o grupo volta")
	c._sortear_ladroes(1.0)
	igual(c.configs_combate().size(), 6, "com a mochila cheia, os ladrões vêm em número igual ao do grupo")
	ok(c.chegar() != "", "os ladrões barram o caminho")
	c.ceder()
	ok(c.expedicao.is_empty() and c.deposito.is_empty() and not c.herois[0].caido, "entregar a mochila evita a luta")


func teste_campanha_bando() -> void:
	var c := _expedicao(5)
	igual(c.bando_de_ladroes(), {"quantos": 2, "nivel": 0}, "no começo, um a menos que o grupo e sem habilidades")
	c.expedicao.mochila = {"calice_prata": 1}
	igual(c.bando_de_ladroes(), {"quantos": 3, "nivel": 0}, "a mochila boa atrai mais um")
	c.expedicao.mochila = {"calice_prata": 3}
	igual(c.bando_de_ladroes(), {"quantos": 3, "nivel": 1}, "a rica atrai um bando mais forte")
	c.herois[1].caido = true
	c.herois[2].caido = true
	igual(c.bando_de_ladroes(), {"quantos": 1, "nivel": 1}, "só conta quem está de pé")
	c.herois[1].caido = false
	c.herois[0].nivel = 5
	c.herois[1].nivel = 3
	igual(c.bando_de_ladroes(), {"quantos": 1, "nivel": 3}, "o nível é a média do grupo, e a mesma mochila já não chama atenção")
	for nivel in 6:
		c.expedicao.combate = {"tipo": "ladroes", "inimigos": ["soldado"], "nivel": nivel, "mapa": "clareira"}
		var ladrao: Dictionary = c.configs_combate()[2]
		igual([ladrao.vida, ladrao.vida_max], [CampanhaDB.VIDA_LADRAO[nivel], CampanhaDB.VIDA_LADRAO[nivel]], "vida do ladrão de nível %d" % nivel)
		igual(Personagem.validar(ladrao).size(), 0, "baralho do ladrão de nível %d" % nivel)


func teste_campanha_falencia() -> void:
	var c := Campanha.nova(3)
	c.ouro = 17
	var h := c._criar_candidato(1, "soldado")
	h.merge({"arma": "arco_curto", "armadura": "", "escudo": "", "caido": true}, true)
	var g := c._criar_candidato(2, "mago")
	g.merge({"arma": "adaga", "armadura": "", "escudo": "", "atraso": 0}, true)
	c.herois = [h, g]
	ok(not c.faliu(), "um aventureiro pronto ainda dá lucro")
	g.atraso = 40
	igual(c.saida_mais_barata(), {"custo": CampanhaDB.CURA, "tipo": "heroi", "nome": h.nome}, "a saída é curar o caído")
	ok(c.faliu(), "parado por salário e sem ouro para a cura, acabou")
	h.escudo = "broquel_runico"
	ok(not c.faliu(), "o equipamento em uso também se vende")
	h.escudo = ""
	h.arma = "arco_longo"
	igual(c.fundos(), 17, "sem ouro para uma adaga, não dá para vender a única arma")
	c.deposito = {"adaga": 1}
	igual(c.fundos(), 17 + CampanhaDB.valor("arco_longo"), "com uma no depósito, vende o arco e usa a adaga")
	c.deposito = {}
	h.ocupado = {"tipo": "cura", "dias": 2, "carta": ""}
	ok(not c.faliu(), "quem está em tratamento vai voltar")
	h.atraso = 90
	ok(c.faliu(), "a menos que também esteja com o salário atrasado")
	c.expedicao = {"grupo": [g.id]}
	ok(not c.faliu(), "no meio de uma expedição, ainda há esperança")
	c.expedicao = {}
	c.herois = []
	c.candidatos = []
	c.ouro = Campanha._contrato_minimo()
	ok(not c.faliu(), "dá para esperar um aventureiro barato aparecer")
	c.ouro -= 1
	ok(c.faliu(), "com menos que isso, não")


func teste_campanha_arquivos() -> void:
	var antes := [Campanha.pasta, Campanha.antiga]
	Campanha.pasta = "user://teste_campanhas"
	Campanha.antiga = "user://teste_campanha_antiga.json"
	for g: Dictionary in Campanha.guardadas():
		Campanha.apagar(g.arquivo)
	var c := _expedicao(8)
	c.nome = "Primeira"
	c.herois[0].fadigas = 2
	c.revelar(0)
	ok(c.salvar(), "guardar a campanha")
	var outra := Campanha.nova(9)
	outra.nome = "Segunda"
	outra.salvar()
	ok(c.arquivo != outra.arquivo and Campanha.guardadas().size() == 2, "cada campanha tem o seu arquivo")
	var d := Campanha.carregar(c.arquivo)
	for campo in Campanha.CAMPOS:
		igual(d.get(campo), c.get(campo), "campo guardado: " + campo)
	d.ouro = 7
	d.salvar()
	igual([Campanha.guardadas().size(), Campanha.carregar(c.arquivo).ouro, Campanha.carregar(outra.arquivo).ouro], [2, 7, outra.ouro], "guardar de novo não mexe nas outras")
	# A campanha única de antes, sem nome nem Fadiga e com três salas por andar.
	var velha: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Campanha.pasta.path_join(outra.arquivo)))
	velha.erase("nome")
	velha.ouro = 123
	for h: Dictionary in velha.candidatos:
		h.erase("fadigas")
		h.erase("salario")
		h.erase("atraso")
		h.habilidades = h.habilidades.filter(func(id: String) -> bool: return Cartas.obter(id).tipo == "habilidade")
	velha.erase("folha")
	var arquivo := FileAccess.open(Campanha.antiga, FileAccess.WRITE)
	arquivo.store_string(JSON.stringify(velha))
	arquivo.close()
	igual(Campanha.guardadas().size(), 3, "a campanha antiga entra na lista")
	ok(not FileAccess.file_exists(Campanha.antiga), "e muda de lugar uma vez só")
	d = Campanha.carregar("campanha_3.json")
	igual([d.ouro, d.nome, d.candidatos[0].fadigas], [123, "Campanha", 0], "a antiga abre com os campos novos")
	for h: Dictionary in d.candidatos:
		ok(h.atraso == 0 and h.salario > 0 and Campanha.recusas_baralho(h, h.baralho).is_empty(), "e quem já usava um truque continua sabendo")
	c.expedicao.combate = {}
	c.expedicao.andares[0] = [{"tipo": "tesouro", "aberta": false}, {"tipo": "encontro", "aberta": false}]
	c.revelar(0)
	ok(c.pode_descer(), "um andar antigo, sem escada, não prende o grupo")
	arquivo = FileAccess.open(Campanha.pasta.path_join(c.arquivo), FileAccess.WRITE)
	arquivo.store_string("estragado")
	arquivo.close()
	ok(Campanha.carregar(c.arquivo) == null and Campanha.guardadas().any(func(g: Dictionary) -> bool: return g.has("ilegivel")), "um arquivo ilegível aparece na lista e não trava o jogo")
	for g: Dictionary in Campanha.guardadas():
		ok(Campanha.apagar(g.arquivo), "apagar")
	igual(Campanha.guardadas(), [], "apagadas")
	DirAccess.remove_absolute(Campanha.pasta)
	Campanha.pasta = antes[0]
	Campanha.antiga = antes[1]


## Dois personagens lado a lado, sem cartas, com 20 de cada vigor e prioridade do time 0.
func cena(a := {}, b := {}, distancia := 1) -> Combate:
	var c := Combate.new()
	var base := {"nome": "A", "arma": "espada", "armadura": "", "escudo": "", "baralho": [], "time": 0}
	var outro := {"nome": "B", "arma": "espada", "armadura": "", "escudo": "", "baralho": [], "time": 1}
	base.merge(a, true)
	outro.merge(b, true)
	c.iniciar([base, outro], "arena", 1)
	c.inicial = 0
	c.prioridade = 0
	c.personagens[0].pos = Vector2i(1, 0)
	c.personagens[1].pos = Vector2i(1 + distancia, 0)
	for p in c.personagens:
		p.reserva = {"F": 20, "D": 20, "I": 20}
	return c


func dar(c: Combate, p: int, ids: Array) -> void:
	for id: String in ids:
		c.personagens[p].mao.append(id)


func carta(c: Combate, p: int, id: String, extra := {}) -> String:
	var comando := {"acao": "carta", "p": p, "i": c.personagens[p].mao.find(id)}
	comando.merge(extra)
	return c.executar(comando)


func atacar(c: Combate, p := 0, modo := 0, x := 0) -> String:
	return c.executar({"acao": "atacar", "p": p, "modo": modo, "x": x, "casa": c.personagens[1 - p].pos})


func teste_dados() -> void:
	for id: String in PersonagensDB.MODELOS:
		igual(Personagem.validar(PersonagensDB.MODELOS[id]).size(), 0, "modelo válido: " + id)
		igual(Personagem.avisos(PersonagensDB.MODELOS[id]).size(), 0, "modelo nos limites: " + id)
		for c: String in PersonagensDB.MODELOS[id].baralho:
			ok(not Cartas.obter(c).is_empty(), "carta existe: " + c)
	igual(TruquesDB.CARTAS.size(), 13, "13 truques")
	igual(HabilidadesDB.CARTAS.size(), 43, "43 habilidades")


func teste_estatisticas() -> void:
	var e := Estatisticas.calcular(["vigor_forca", "vigor_forca", "vigor_forca", "vigor_forca", "vigor_forca",
		"evasao", "evasao", "evasao", "evasao", "contra_atacar"])
	igual([e.vigor, e.truque, e.habilidade], [5, 4, 1], "conta por tipo")
	igual(e.gera.F, 10, "vigor gerado")
	igual(e.custa, {"F": 1, "D": 13, "I": 0, "M": 0}, "custo por tipo")
	ok(is_equal_approx(e.vigor_por_mao, 2.5), "vigor por mão")
	ok(is_equal_approx(e.mao_sem_vigor, 1.0 / 252.0), "chance de mão sem vigor")
	igual(Estatisticas.calcular([]).total, 0, "baralho vazio")


func teste_baralhos_salvos() -> void:
	BaralhosSalvos.caminho = "user://teste_baralhos.json"
	var config: Dictionary = PersonagensDB.MODELOS.soldado_3.duplicate(true)
	config.nome = "Teste"
	config.baralho.append("carta_que_nao_existe")
	ok(BaralhosSalvos.salvar(config), "salva")
	var lido: Dictionary = BaralhosSalvos.todos().Teste
	igual(lido.baralho, PersonagensDB.MODELOS.soldado_3.baralho, "lê de volta e ignora carta desconhecida")
	igual(typeof(lido.nivel), TYPE_INT, "nível continua inteiro")
	BaralhosSalvos.apagar("Teste")
	ok(BaralhosSalvos.todos().is_empty(), "apaga")
	config.classe = "mago"
	BaralhosSalvos.salvar(config)
	igual(BaralhosSalvos.todos().Teste.classe, "mago", "guarda a classe escolhida")
	var antigo: Dictionary = PersonagensDB.MODELOS.mago_3.duplicate(true)
	antigo.nome = "Antigo"
	antigo.erase("classe")
	BaralhosSalvos.salvar(antigo)
	igual(BaralhosSalvos.todos().Antigo.classe, "mago", "baralho antigo recebe a classe das habilidades")
	DirAccess.remove_absolute(BaralhosSalvos.caminho)


func teste_vigor() -> void:
	var c := cena()
	dar(c, 0, ["vigor_forca"])
	igual(carta(c, 0, "vigor_forca"), "", "joga vigor")
	igual(c.personagens[0].reserva.F, 22, "soma o número da carta")
	igual(c.prioridade, 0, "vigor não passa prioridade")


func teste_ataque_e_limite() -> void:
	var c := cena()
	igual(atacar(c, 0, 0, 2), "", "ataca")
	igual(c.personagens[1].vida, 24, "4 + 2 de dano")
	igual(c.personagens[0].reserva.F, 15, "paga 3 + 2")
	igual(c.prioridade, 1, "ataque passa prioridade")
	c.executar({"acao": "passar"})
	ok(atacar(c, 0, 0) != "", "modo 1/turno bloqueado")
	igual(atacar(c, 0, 1), "", "outro modo liberado")
	igual(c.personagens[1].vida, 21, "golpe ágil causa 3")


func teste_reducao_minimo_e_quebra() -> void:
	var c := cena({}, {"armadura": "placas"})
	atacar(c)
	igual(c.personagens[1].vida, 29, "dano mínimo 1")
	c = cena({"arma": "martelo"}, {"armadura": "couro_reforcado"})
	dar(c, 0, ["posicao_ofensiva"])
	atacar(c)
	carta(c, 0, "posicao_ofensiva")
	igual(c.personagens[1].vida, 12, "20 - 2 de dano")
	igual(c.personagens[1].armadura, "", "limiar 10 quebra o couro")


func teste_defesa_fisica_e_arcana() -> void:
	for caso: Array in [["couro_reforcado", 30 - 5, 30 - 2], ["manto_runico", 30 - 3, 30 - 4]]:
		var c := cena({}, {"armadura": caso[0]})
		c.personagens[0].reserva.I = 20
		dar(c, 0, ["lanca_arcana"])
		carta(c, 0, "lanca_arcana", {"casa": c.personagens[1].pos, "x": 0})
		igual(c.personagens[1].vida, caso[1], "magia contra " + caso[0])
		c = cena({}, {"armadura": caso[0]})
		atacar(c)
		igual(c.personagens[1].vida, caso[2], "espada contra " + caso[0])
	# Só o tipo de dano defendido quebra o item.
	var c := cena({"arma": "martelo"}, {"armadura": "manto_runico"})
	atacar(c)
	igual([c.personagens[1].vida, c.personagens[1].armadura], [20, "manto_runico"], "martelo não quebra o manto")
	for caso: Array in [["manto_runico", ""], ["couro_reforcado", "couro_reforcado"]]:
		c = cena({}, {"armadura": caso[0]})
		c.personagens[0].reserva.I = 20
		dar(c, 0, ["lanca_arcana"])
		carta(c, 0, "lanca_arcana", {"casa": c.personagens[1].pos, "x": 4})
		igual(c.personagens[1].armadura, caso[1], "magia de 9 contra " + caso[0])
	# Escudos arcanos só respondem a magia; o orbe é pago com Inteligência.
	c = cena({}, {"escudo": "orbe_protetor"})
	atacar(c)
	ok(not c.em_janela(), "orbe não responde a espada")
	c = cena({}, {"escudo": "escudo_metal"})
	c.personagens[0].reserva.I = 20
	dar(c, 0, ["lanca_arcana"])
	carta(c, 0, "lanca_arcana", {"casa": c.personagens[1].pos, "x": 0})
	ok(not c.em_janela(), "escudo físico não responde a magia")
	c = cena({}, {"escudo": "orbe_protetor"})
	c.personagens[0].reserva.I = 20
	c.personagens[1].reserva = {"F": 0, "D": 0, "I": 2}
	dar(c, 0, ["lanca_arcana"])
	carta(c, 0, "lanca_arcana", {"casa": c.personagens[1].pos, "x": 0})
	igual(c.executar({"acao": "escudo", "p": 1}), "", "ergue o orbe")
	igual([c.personagens[1].vida, c.personagens[1].reserva.I, c.personagens[1].escudo], [28, 0, "orbe_protetor"], "5 - 3")


func teste_escudo() -> void:
	var c := cena({}, {"escudo": "escudo_metal"})
	atacar(c)
	ok(c.em_janela(), "abre janela de resposta")
	igual(c.quem_decide(), 1, "defensor decide")
	igual(c.executar({"acao": "escudo", "p": 1}), "", "ergue o escudo")
	igual(c.personagens[1].vida, 29, "4 - 3")
	igual(c.prioridade, 1, "prioridade vai ao defensor")


func teste_evasao() -> void:
	var c := cena()
	dar(c, 1, ["evasao"])
	atacar(c)
	igual(carta(c, 1, "evasao"), "", "esquiva")
	igual(c.personagens[1].vida, 30, "sem dano")
	c = cena({}, {"armadura": "couro_reforcado"})
	dar(c, 1, ["evasao"])
	atacar(c)
	ok(not c.em_janela(), "armadura impede esquiva")


func teste_vigor_da_mao_na_resposta() -> void:
	var c := cena()
	c.personagens[1].reserva = {"F": 0, "D": 1, "I": 0}
	dar(c, 1, ["evasao", "vigor_destreza"])
	atacar(c)
	ok(c.em_janela(), "janela considera vigor da mão")
	ok(carta(c, 1, "evasao") != "", "ainda sem vigor")
	carta(c, 1, "vigor_destreza")
	igual(carta(c, 1, "evasao"), "", "paga após gerar")


func teste_aparar() -> void:
	var c := cena({"arma": "machado"})
	dar(c, 1, ["aparar"])
	atacar(c)
	carta(c, 1, "aparar")
	igual(c.personagens[1].vida, 28, "6 - 4")
	ok(atacar(c, 1) != "", "quem apara não ataca")


func teste_contra_ataque() -> void:
	var c := cena()
	dar(c, 1, ["contra_atacar"])
	atacar(c)
	igual(c.topo().janela, "antes_do_dano", "janela certa")
	carta(c, 1, "contra_atacar")
	igual(c.personagens[0].vida, 26, "contra-ataque causa 4")
	igual(c.personagens[1].vida, 26, "ataque original continua")
	igual(c.prioridade, 1, "prioridade segue o autor da ação")


func teste_transpassar() -> void:
	var c := cena()
	dar(c, 0, ["transpassar"])
	atacar(c)
	igual(c.quem_decide(), 0, "atacante decide")
	carta(c, 0, "transpassar")
	igual(c.personagens[1].vida, 23, "4 + 3")


func teste_golpe_oportuno() -> void:
	var c := cena()
	dar(c, 1, ["golpe_oportuno"])
	dar(c, 0, ["evasao"])
	igual(c.executar({"acao": "mover", "p": 0, "casa": Vector2i(0, 0)}), "", "move")
	igual(c.topo().get("janela", ""), "saiu_do_alcance", "janela de oportunidade")
	carta(c, 1, "golpe_oportuno")
	ok(not c.em_janela(), "não pode esquivar")
	igual(c.personagens[0].vida, 26, "golpe acerta")
	igual(c.prioridade, 1, "mover passa prioridade")


## Um só personagem de cada lado, nas linhas dadas. O personagem 0 fica em "origem" com 3 de movimento.
func cena_terreno(linhas: Array, origem: Vector2i, inimigo := Vector2i(8, 8)) -> Combate:
	var c := cena({"arma": "arco_curto"}, {"arma": "arco_curto"})
	c.mapa = Mapa.new()
	c.mapa.tamanho = Vector2i(9, 9)
	for y in linhas.size():
		for x in str(linhas[y]).length():
			var letra := str(linhas[y])[x]
			if letra == "#":
				c.mapa.obstaculos[Vector2i(x, y)] = true
			elif MapasDB.LETRAS.has(letra):
				c.mapa.terrenos[Vector2i(x, y)] = MapasDB.LETRAS[letra]
	c.personagens[0].pos = origem
	c.personagens[1].pos = inimigo
	return c


func teste_terreno_agua() -> void:
	var c := cena_terreno([".~~..", "#####"], Vector2i(0, 0))
	igual(c.casas_movimento(c.personagens[0]), {Vector2i(1, 0): 2}, "com 3, só cabe uma casa de água")
	c = cena_terreno([".~...", "#####"], Vector2i(0, 0))
	igual(c.casas_movimento(c.personagens[0]), {Vector2i(1, 0): 2, Vector2i(2, 0): 3}, "sair da água custa o normal")
	igual(c.executar({"acao": "mover", "p": 0, "casa": Vector2i(2, 0)}), "", "atravessa")
	igual([c.personagens[0].pos, c.personagens[0].mov_gasto], [Vector2i(2, 0), 3], "gastou 2 + 1")
	# Com um desvio seco do mesmo tamanho ou mais barato, desvia.
	c = cena_terreno([".~.", "..."], Vector2i(0, 0))
	c._temp(c.personagens[0], "movimento", 1)
	igual(c.casas_movimento(c.personagens[0])[Vector2i(2, 0)], 3, "por dentro, 3")
	c.personagens[0].mov_gasto = 2
	ok(not c.casas_movimento(c.personagens[0]).has(Vector2i(2, 0)), "sem movimento para atravessar")


func teste_terreno_trilha() -> void:
	var c := cena_terreno(["=======", "#######"], Vector2i(0, 0))
	var p := c.personagens[0]
	igual([c.movimento(p), c.casas_movimento(p).size()], [4, 4], "começar nela dá +1")
	c.executar({"acao": "mover", "p": 0, "casa": Vector2i(1, 0)})
	igual([p.trilha, c.movimento(p), c.casas_movimento(p).size()], [true, 3, 4], "o bônus fica para o resto do turno")
	c.prioridade = 0
	c.executar({"acao": "mover", "p": 0, "casa": Vector2i(4, 0)})
	igual([p.pos, c.movimento(p)], [Vector2i(4, 0), 0], "e não se repete")
	p.novo_turno(2)
	ok(not p.trilha, "volta no turno seguinte")
	c = cena_terreno(["..==...", "#######"], Vector2i(0, 0))
	p = c.personagens[0]
	igual([c.movimento(p), c.casas_movimento(p).keys().max()], [3, Vector2i(4, 0)], "passar por ela também dá +1")
	c.executar({"acao": "mover", "p": 0, "casa": Vector2i(4, 0)})
	igual([p.pos, c.movimento(p)], [Vector2i(4, 0), 0], "4 casas com 3 de movimento")
	p.novo_turno(1)
	p.pos = Vector2i(2, 0)
	p.condicoes["enraizado"] = 1
	igual([c.movimento(p), c.casas_movimento(p)], [0, {}], "não solta quem está preso")


func teste_terreno_pantano() -> void:
	var c := cena_terreno(["%%%...", "######"], Vector2i(0, 0))
	var p := c.personagens[0]
	igual([c.movimento(p), c.casas_movimento(p)], [2, {Vector2i(1, 0): 2, Vector2i(2, 0): 3}], "cobra 1 na saída, não em cada casa")
	c.executar({"acao": "mover", "p": 0, "casa": Vector2i(1, 0)})
	c.prioridade = 0
	igual([p.mov_gasto, c.motivo_mover(p)], [2, "Sem movimento disponível."], "recomeçar a andar cobra de novo")
	c = cena_terreno([".%..", "####"], Vector2i(0, 0))
	igual(c.casas_movimento(c.personagens[0]).size(), 3, "passar por ele não custa a mais")
	c = cena_terreno(["%...", "####"], Vector2i(0, 0))
	c.personagens[0].movimento_base = 1
	igual(c.casas_movimento(c.personagens[0]), {Vector2i(1, 0): 1}, "quem só tem 1 consegue sair")


func teste_campos_sorteados() -> void:
	for id: String in MapasDB.ESTILOS:
		var vistos := {}
		var tipos := {}
		for semente in 60:
			var m := Mapa.gerar(id, semente)
			vistos[str(m.obstaculos.keys()) + str(m.terrenos)] = true
			for casa: Vector2i in m.terrenos:
				tipos[m.terrenos[casa]] = true
				ok(m.livre(casa), id + ": nada cobre o terreno")
			ok(m._serve(), id + ": todos se alcançam a pé seco")
			ok(m.entradas[0].size() >= Balanceamento.TIME_MAXIMO and m.entradas[1].size() >= Balanceamento.MONSTROS_MAXIMO, id + ": entradas")
			if id == "rio":
				ok(not m.pontes.is_empty(), "rio: há uma ponte")
		ok(vistos.size() > 55 and tipos.size() == (2 if id == "rio" and not tipos.has("pantano") else 3), "%s: campos variados (%d, %s)" % [id, vistos.size(), tipos.keys()])
	igual(Mapa.gerar("rio", 7).terrenos, Mapa.gerar("rio", 7).terrenos, "a mesma semente repete o campo")
	for tipo: String in CampanhaDB.CALABOUCOS:
		ok(CampanhaDB.CALABOUCOS[tipo].campos.all(func(x: String) -> bool: return MapasDB.ESTILOS.has(x)), tipo + ": estilos existem")


func teste_terreno_caminhos() -> void:
	# A IA mede o caminho de verdade: contorna o muro em vez de contar a linha reta.
	var c := cena_terreno([".#.", ".#.", "..."], Vector2i(0, 0))
	igual([c.mapa.custos_ate(Vector2i(2, 0))[Vector2i(0, 0)], Mapa.distancia(Vector2i(0, 0), Vector2i(2, 0))], [6, 2], "contorno")
	c = cena_terreno([".~."], Vector2i(0, 0))
	igual(c.mapa.custos_ate(Vector2i(2, 0))[Vector2i(0, 0)], 3, "a água pesa na conta")
	# Interrompido no meio do caminho, continua pagando o terreno.
	c = cena_terreno(["..~......"], Vector2i(0, 0), Vector2i(0, 1))
	c.personagens[1].arma = "espada"
	c.personagens[0].movimento_base = 4
	dar(c, 1, ["golpe_oportuno"])
	c.executar({"acao": "mover", "p": 0, "casa": Vector2i(3, 0)})
	resolver(c)
	igual([c.personagens[0].pos, c.personagens[0].mov_gasto], [Vector2i(3, 0), 4], "1 + 2 + 1")
	# Empurrão e recuo não cobram terreno.
	c = cena_terreno(["...~~"], Vector2i(1, 0), Vector2i(2, 0))
	c._empurrar(Vector2i(1, 0), c.personagens[1], 2)
	igual([c.personagens[1].pos, c.personagens[1].mov_gasto], [Vector2i(4, 0), 0], "empurrado pela água")


func teste_golpe_oportuno_ao_atravessar() -> void:
	# De (1, 0) a (3, 0), B está em (2, 1): o caminho mais curto entra e sai do alcance dele.
	var c := cena({}, {}, 2)
	var a := c.personagens[0]
	c.personagens[1].pos = Vector2i(2, 1)
	a.reserva = {"F": 0, "D": 0, "I": 0}
	c.mapa = Mapa.new()
	c.mapa.tamanho = Vector2i(9, 9)
	dar(c, 1, ["golpe_oportuno"])
	a.pos = Vector2i(1, 0)
	ok(not a.pos in c.casas_arma(c.personagens[1]), "começa fora do alcance")
	var eventos: Array = []
	c.ocorreu.connect(func(e: Dictionary) -> void: eventos.append(e))
	igual(c.executar({"acao": "mover", "p": 0, "casa": Vector2i(3, 0)}), "", "atravessa")
	igual([c.topo().get("janela", ""), a.pos, a.mov_gasto], ["saiu_do_alcance", Vector2i(3, 0), 2], "atravessar abre a janela")
	carta(c, 1, "golpe_oportuno")
	igual([a.vida, c.prioridade, c.pilha.size()], [26, 1, 0], "o golpe acerta e a prioridade passa")
	# Com caminho pela frente: para ao sair, leva o golpe e segue até o destino.
	for enraizado in [false, true]:
		c = cena({}, {}, 2)
		a = c.personagens[0]
		c.mapa = Mapa.new()
		c.mapa.tamanho = Vector2i(9, 9)
		a.pos = Vector2i(1, 0)
		a.reserva = {"F": 0, "D": 0, "I": 0}
		c.personagens[1].pos = Vector2i(2, 1)
		dar(c, 1, ["golpe_oportuno"])
		c.executar({"acao": "mover", "p": 0, "casa": Vector2i(4, 0)})
		igual([a.pos, a.mov_gasto], [Vector2i(3, 0), 2], "para no momento em que sai")
		var copia := c.clonar(1, 1)
		copia.executar({"acao": "passar"})
		igual([copia.personagens[0].pos, a.pos], [Vector2i(4, 0), Vector2i(3, 0)], "a simulação da IA segue sem mexer no original")
		if enraizado:
			a.condicoes["enraizado"] = c.turno
		carta(c, 1, "golpe_oportuno")
		igual([a.pos, a.vida], [Vector2i(3, 0) if enraizado else Vector2i(4, 0), 26], "segue o caminho, a menos que fique preso")
	# Morto no caminho, não chega ao destino.
	c = cena({}, {}, 2)
	a = c.personagens[0]
	c.mapa = Mapa.new()
	c.mapa.tamanho = Vector2i(9, 9)
	a.pos = Vector2i(1, 0)
	a.vida = 1
	c.personagens[1].pos = Vector2i(2, 1)
	dar(c, 1, ["golpe_oportuno"])
	c.executar({"acao": "mover", "p": 0, "casa": Vector2i(4, 0)})
	carta(c, 1, "golpe_oportuno")
	igual([a.vivo(), a.pos, c.acabou], [false, Vector2i(3, 0), true], "cai onde levou o golpe")
	# Havendo caminho igualmente curto por fora do alcance, usa esse.
	c = cena({}, {}, 2)
	a = c.personagens[0]
	c.mapa = Mapa.new()
	c.mapa.tamanho = Vector2i(9, 9)
	a.pos = Vector2i(3, 3)
	c.personagens[1].pos = Vector2i(5, 3)
	dar(c, 1, ["golpe_oportuno"])
	c.executar({"acao": "mover", "p": 0, "casa": Vector2i(4, 5)})
	igual([a.pos, c.em_janela()], [Vector2i(4, 5), false], "desvia do alcance quando não custa mais")


func teste_engajar() -> void:
	var c := cena({}, {}, 3)
	c.executar({"acao": "mover", "p": 0, "casa": Vector2i(3, 0)})
	ok(c.em_engajar(), "engaja ao chegar no alcance")
	igual(c.quem_decide(), 0, "mantém a vez")
	dar(c, 0, ["vigor_forca", "posicao_ofensiva"])
	igual(carta(c, 0, "vigor_forca"), "", "pode gerar vigor")
	ok(carta(c, 0, "posicao_ofensiva") != "", "mas não jogar outras cartas")
	igual(atacar(c), "", "ataca em seguida")
	igual(c.topo().get("janela", ""), "ataque_escolhido", "pergunta pela reação de ataque")
	c.executar({"acao": "passar"})
	igual([c.personagens[1].vida, c.prioridade, c.pilha.size()], [26, 1, 0], "depois do ataque a prioridade passa")
	c = cena({}, {}, 3)
	c.executar({"acao": "mover", "p": 0, "casa": Vector2i(3, 0)})
	c.executar({"acao": "passar"})
	igual([c.prioridade, c.passes], [1, 0], "recusar não conta como passar o turno")
	c = cena({}, {}, 3)
	c.personagens[0].reserva = {"F": 0, "D": 0, "I": 0}
	c.executar({"acao": "mover", "p": 0, "casa": Vector2i(3, 0)})
	igual(c.prioridade, 1, "sem vigor para atacar, a prioridade passa")
	c = cena({}, {}, 5)
	c.executar({"acao": "mover", "p": 0, "casa": Vector2i(3, 0)})
	igual(c.prioridade, 1, "longe do inimigo não engaja")
	c = cena({"arma": "arco_curto"}, {}, 3)
	c.executar({"acao": "mover", "p": 0, "casa": Vector2i(2, 0)})
	igual(c.prioridade, 1, "arma de projétil não engaja")


func teste_engajar_com_carta_de_ataque() -> void:
	var c := cena({"escudo": "escudo_metal"}, {}, 3)
	dar(c, 0, ["golpear_escudo", "golpe_oportuno", "recuperar_folego"])
	c.personagens[0].reserva.F = 3
	c.personagens[0].reserva.D = 0
	c.executar({"acao": "mover", "p": 0, "casa": Vector2i(3, 0)})
	ok(c.em_engajar(), "engaja")
	ok(carta(c, 0, "recuperar_folego") != "", "carta que não é ataque fica de fora")
	ok(carta(c, 0, "golpe_oportuno") != "", "ataque de resposta também")
	ok(carta(c, 0, "golpear_escudo", {"casa": Vector2i(9, 9)}) != "" and c.em_engajar(), "alvo inválido não gasta o engajar")
	igual(carta(c, 0, "golpear_escudo", {"casa": Vector2i(4, 0)}), "", "golpeia com o escudo")
	igual([c.personagens[1].vida, c.personagens[1].com_condicao("atordoado", 1)], [27, true], "causa 3 e atordoa")
	igual([c.prioridade, c.pilha.size(), c.passes], [0, 0, 1], "o atordoado perde a vez e a prioridade volta")
	# Sem vigor para a arma, mas com vigor para a carta, ainda pode engajar.
	c = cena({"arma": "machado"}, {}, 3)
	c.personagens[0].arma = "adaga"
	c.personagens[0].escudo = "escudo_metal"
	c.personagens[0].reserva = {"F": 3, "D": 0, "I": 0}
	dar(c, 0, ["golpear_escudo"])
	c.executar({"acao": "mover", "p": 0, "casa": Vector2i(3, 0)})
	ok(c.em_engajar(), "engaja só com a carta de ataque")


func teste_reacoes_de_ataque() -> void:
	# Reforça também uma carta de ataque, e o defensor responde depois, já sabendo do reforço.
	var c := cena({"escudo": "escudo_madeira"}, {})
	dar(c, 0, ["golpear_escudo", "peso_do_corpo", "diminuir_espaco", "posicao_ofensiva", "sobrecarga", "vigor_forca"])
	dar(c, 1, ["evasao"])
	carta(c, 0, "golpear_escudo", {"casa": c.personagens[1].pos})
	igual(c.topo().get("janela", ""), "ataque_escolhido", "carta de ataque também aceita reação")
	ok(carta(c, 0, "posicao_ofensiva") != "", "Posição Ofensiva só com arma")
	ok(carta(c, 0, "sobrecarga") != "", "Sobrecarga só com magia")
	igual(carta(c, 0, "peso_do_corpo", {"x": 1}), "", "Peso do Corpo no golpe de escudo")
	igual(carta(c, 0, "diminuir_espaco", {"x": 3}), "", "mais de uma reação no mesmo ataque")
	igual([c.topo().get("janela", ""), c.quem_decide()], ["ataque_declarado", 1], "depois responde o defensor")
	igual(c.calcular_dano(c.topo().ref)[0].dano, 10, "2 + 2 + 6")
	c.executar({"acao": "passar"})
	igual([c.personagens[1].vida, c.personagens[0].movimento_disponivel(1)], [20, 0], "causa o dano e gasta o movimento")
	# O reforço vale só para aquele ataque; Posição Ofensiva dura o turno.
	c = cena()
	dar(c, 0, ["diminuir_espaco", "posicao_ofensiva", "posicao_ofensiva"])
	atacar(c, 0, 1)
	carta(c, 0, "diminuir_espaco", {"x": 1})
	carta(c, 0, "posicao_ofensiva")
	ok(not c.em_janela(), "o dobro não acumula")
	igual(c.personagens[1].vida, 22, "3 x 2 + 2")
	c.executar({"acao": "passar"})
	atacar(c, 0, 1)
	igual(c.personagens[1].vida, 16, "3 x 2 no segundo ataque")
	# Uma só reação vale para todos os alvos da magia.
	c = cena({}, {}, 2)
	c.personagens[1].pos = Vector2i(1, 2)
	dar(c, 0, ["explosao_arcana", "sobrecarga"])
	carta(c, 0, "explosao_arcana", {"casa": Vector2i(1, 1)})
	var copia := c.clonar(0, 1)
	carta(copia, 0, "sobrecarga")
	igual([copia.personagens[0].vida, copia.personagens[1].vida, c.personagens[1].vida], [19, 22, 30], "dobra nos dois alvos, também na cópia")
	# A IA usa a reação para derrubar o alvo.
	c = cena()
	c.personagens[1].vida = 10
	dar(c, 0, ["diminuir_espaco"])
	var ia := IA.criar(0, 1)
	c.personagens[0].reserva = {"F": 3, "D": 1, "I": 0}
	igual(ia.decidir(c).acao, "atacar", "IA ataca")
	c.executar(ia.decidir(c))
	igual(ia.decidir(c).get("x", 0), 3, "IA reforça ao máximo")
	c.executar(ia.decidir(c))
	ok(c.acabou, "e vence")


func teste_ia_nao_trava_a_mao() -> void:
	var c := cena({"arma": "besta_pesada"}, {"arma": "besta_pesada"})
	c.personagens[0].reserva.I = 0
	dar(c, 0, ["sobrecarga", "aumentar_eficiencia", "repulsao", "aumentar_eficiencia", "passos_pesados"])
	c.pilha.append({"t": "descarte", "p": c.personagens[0]})
	ok(IA.criar(0, 1).decidir(c).cartas.size() >= 3, "troca cartas paradas para buscar vigor")


func teste_ia_evita_engajamento() -> void:
	var mago := {"arma": "besta_pesada"}
	# Soldado encostou e gastou o movimento: a IA foge para fora do alcance.
	var c := cena(mago, {"arma": "martelo"})
	c.personagens[0].reserva = {"F": 0, "D": 0, "I": 0}
	c.personagens[0].pos = Vector2i(5, 1)
	c.personagens[1].pos = Vector2i(6, 1)
	c.personagens[1].mov_gasto = 3
	var k := IA.criar(0, 1).decidir(c)
	igual(k.acao, "mover", "foge quando encostam")
	c.executar(k)
	ok(Mapa.distancia(c.personagens[0].pos, c.personagens[1].pos) >= 4, "abre a maior distância possível")
	# Longe do perigo e com o inimigo ainda podendo avançar: guarda o movimento.
	c = cena(mago, {"arma": "martelo"}, 7)
	c.personagens[0].reserva = {"F": 0, "D": 0, "I": 0}
	igual(IA.criar(0, 1).decidir(c).acao, "passar", "guarda movimento para depois")
	# Ao alcance de um avanço: recua antes.
	c = cena(mago, {"arma": "martelo"})
	c.personagens[0].reserva = {"F": 0, "D": 0, "I": 0}
	c.personagens[0].pos = Vector2i(4, 1)
	c.personagens[1].pos = Vector2i(8, 1)
	c.executar(IA.criar(0, 1).decidir(c))
	var inimigo := c.personagens[1]
	ok(not c.casas_movimento(inimigo).keys().any(func(casa: Vector2i) -> bool: return c.engaja_de(inimigo, casa)), "recua para fora do avanço")
	ok(c.personagens[0].movimento_disponivel(1) > 0, "sem gastar mais movimento que o necessário")


func teste_movimento_parcial() -> void:
	var c := cena({}, {}, 5)
	c.executar({"acao": "mover", "p": 0, "casa": Vector2i(2, 0)})
	c.executar({"acao": "passar"})
	igual(c.personagens[0].movimento_disponivel(1), 2, "sobra movimento")
	ok(c.executar({"acao": "mover", "p": 0, "casa": Vector2i(2, 3)}) != "", "não passa do limite")
	igual(c.executar({"acao": "mover", "p": 0, "casa": Vector2i(2, 2)}), "", "usa o resto")


func teste_condicoes() -> void:
	var c := cena({"escudo": "escudo_metal"})
	dar(c, 0, ["golpear_escudo"])
	dar(c, 1, ["evasao"])
	carta(c, 0, "golpear_escudo", {"casa": Vector2i(2, 0)})
	c.executar({"acao": "passar"})
	igual(c.personagens[1].vida, 27, "dano do escudo")
	ok(c.personagens[1].com_condicao("atordoado", 1), "atordoado")
	igual(c.prioridade, 0, "a vez do atordoado é pulada")
	dar(c, 1, ["evasao", "vigor_forca"])
	atacar(c)
	ok(not c.em_janela(), "atordoado não responde")
	igual(c.prioridade, 0, "quem atordoou age de novo")
	c.prioridade = 1
	ok(c.motivo_mover(c.personagens[1]) != "", "atordoado não se move")
	ok(c.motivo_modo(c.personagens[1], 0) != "", "atordoado não ataca")
	ok(c.motivo_carta(c.personagens[1], 1) != "", "atordoado não joga vigor")
	c.prioridade = 0
	c.executar({"acao": "passar"})
	ok(c.em_escolha(), "passar encerra o turno")
	c.personagens[1].reserva.D = 30
	fim_de_turno(c)
	igual([c.turno, c.personagens[1].com_condicao("atordoado", 2)], [2, false], "atordoamento acaba com o turno")
	igual(c.prioridade, 1, "no turno seguinte volta a agir")
	c = cena()
	dar(c, 0, ["desequilibrar"])
	carta(c, 0, "desequilibrar", {"casa": Vector2i(2, 0)})
	ok(c.motivo_mover(c.personagens[1]) != "", "enraizado não se move")
	c = cena()
	dar(c, 0, ["desequilibrar"])
	dar(c, 1, ["forca_de_vontade"])
	carta(c, 0, "desequilibrar", {"casa": Vector2i(2, 0)})
	carta(c, 1, "forca_de_vontade")
	igual(c.motivo_mover(c.personagens[1]), "", "condição anulada")


func fim_de_turno(c: Combate) -> void:
	var antes := c.turno
	while c.turno == antes and not c.acabou:
		if c.em_descarte():
			c.executar({"acao": "descartar", "cartas": []})
		else:
			c.executar({"acao": "escolher", "i": 0} if c.em_escolha() else {"acao": "passar"})


func teste_fim_de_turno() -> void:
	var c := cena()
	c.executar({"acao": "passar"})
	c.executar({"acao": "passar"})
	ok(c.em_escolha(), "escolhe vigor passivo")
	igual(c.quem_decide(), 0, "quem começou escolhe primeiro")
	c.executar({"acao": "escolher", "i": 1})
	c.executar({"acao": "escolher", "i": 0})
	igual(c.personagens[0].reserva.D, 21, "vigor passivo e reserva acumulada")
	igual(c.turno, 2, "novo turno")
	igual(c.prioridade, 0, "quem tem mais Destreza começa")
	c.personagens[1].reserva.D = 30
	fim_de_turno(c)
	igual(c.prioridade, 1, "a prioridade segue a Destreza acumulada")
	var comecos := {}
	for semente in 20:
		c = Combate.new()
		c.iniciar([PersonagensDB.MODELOS.soldado_3.merged({"time": 0}), PersonagensDB.MODELOS.mago_3.merged({"time": 1})], "arena", semente)
		comecos[c.prioridade] = true
	igual(comecos.size(), 2, "empate vai para sorteio")


func teste_exposto() -> void:
	var c := cena()
	dar(c, 0, ["posicao_ofensiva"])
	atacar(c, 0, 1)
	carta(c, 0, "posicao_ofensiva")
	igual(c.personagens[1].vida, 24, "3 x 2")
	atacar(c, 1, 1)
	igual(c.personagens[0].vida, 25, "exposto: 3 + 2")
	fim_de_turno(c)
	igual([c.personagens[0].soma("exposto", 2), c.personagens[0].soma("dobro_arma", 2)], [2, 0], "exposto dura até o fim do próximo turno; o dobro não")
	c.prioridade = 0
	dar(c, 0, ["posicao_ofensiva"])
	atacar(c, 0, 1)
	carta(c, 0, "posicao_ofensiva")
	igual(c.personagens[0].soma("exposto", 2), 2, "usar de novo não soma")
	fim_de_turno(c)
	fim_de_turno(c)
	igual(c.personagens[0].soma("exposto", c.turno), 0, "depois acaba")
	c = cena()
	dar(c, 0, ["posicao_ofensiva"])
	dar(c, 1, ["contra_atacar"])
	atacar(c, 0, 1)
	carta(c, 0, "posicao_ofensiva")
	carta(c, 1, "contra_atacar")
	igual(c.personagens[0].vida, 26, "ataque de resposta não recebe o +2")


func teste_descarte_antes_da_compra() -> void:
	var c := cena()
	dar(c, 0, ["evasao", "vigor_forca", "correr"])
	c.personagens[0].baralho.assign(["aparar", "aparar", "aparar", "aparar", "aparar"])
	c.executar({"acao": "passar"})
	c.executar({"acao": "passar"})
	c.executar({"acao": "escolher", "i": 1})
	ok(c.em_descarte(), "pede o descarte após o vigor passivo")
	ok(c.executar({"acao": "passar"}) != "", "não aceita passar")
	ok(c.executar({"acao": "descartar", "cartas": [0, 0]}) != "", "recusa carta repetida")
	ok(c.executar({"acao": "descartar", "cartas": [3]}) != "", "recusa posição inválida")
	igual(c.executar({"acao": "descartar", "cartas": [0, 1]}), "", "descarta duas")
	igual(c.personagens[0].reserva.F, 20, "descartar vigor não gera vigor")
	c.executar({"acao": "escolher", "i": 0})
	igual(c.turno, 2, "mão vazia não pede descarte")
	igual(c.personagens[0].mao, ["correr", "aparar", "aparar", "aparar", "aparar"] as Array[String], "completa até 5")
	igual(c.personagens[0].descarte, ["vigor_forca", "evasao"] as Array[String], "vão para o descarte")


func teste_fadiga_sai_da_mao() -> void:
	var c := cena()
	dar(c, 0, ["fadiga"])
	c.personagens[0].baralho.assign(["aparar", "aparar", "aparar", "aparar", "aparar"])
	fim_de_turno(c)
	igual(c.personagens[0].vida, 25, "causa o dano")
	igual(c.personagens[0].mao.count("fadiga"), 0, "sai da mão")
	igual(c.personagens[0].descarte.count("fadiga"), 2, "ela e mais uma no descarte")


func teste_fadiga() -> void:
	var c := cena()
	dar(c, 0, ["fadiga"])
	fim_de_turno(c)
	igual(c.personagens[0].vida, 25, "fadiga tira 5")
	igual(c.personagens[0].mao.count("fadiga") + c.personagens[0].baralho.count("fadiga"), 3, "cria outra e o reembaralho soma mais uma")
	c = cena()
	c.personagens[0].vida = 3
	dar(c, 0, ["fadiga"])
	fim_de_turno(c)
	igual(c.personagens[0].vida, 1, "não mata")
	c = cena()
	dar(c, 0, ["fadiga"])
	carta(c, 0, "fadiga")
	ok(c.personagens[0].mao.is_empty() and c.personagens[0].descarte.is_empty(), "paga e remove do combate")


func teste_magias() -> void:
	var c := cena({}, {"armadura": "placas"}, 3)
	dar(c, 0, ["dardo_de_mana", "foco_arcano", "sobrecarga"])
	carta(c, 0, "foco_arcano")
	c.executar({"acao": "passar"})
	igual(carta(c, 0, "dardo_de_mana", {"casa": c.personagens[1].pos}), "", "dardo")
	carta(c, 0, "sobrecarga")
	igual(c.personagens[1].vida, 22, "3 x 2 + 2 e ignora armadura")
	igual(c.personagens[0].vida, 27, "sobrecarga custa vida")
	c = cena({}, {}, 3)
	dar(c, 0, ["dardo_de_mana"])
	dar(c, 1, ["contramagica"])
	carta(c, 0, "dardo_de_mana", {"casa": c.personagens[1].pos})
	igual(c.topo().get("janela", ""), "magia_declarada", "janela de magia")
	carta(c, 1, "contramagica")
	igual(c.personagens[1].vida, 30, "magia anulada")
	igual(c.personagens[0].reserva.I, 18, "custo continua pago")
	c = cena({}, {}, 2)
	dar(c, 0, ["explosao_arcana"])
	carta(c, 0, "explosao_arcana", {"casa": Vector2i(2, 0)})
	igual([c.personagens[0].vida, c.personagens[1].vida], [26, 26], "área atinge todos")
	c = cena({}, {}, 4)
	dar(c, 0, ["lanca_arcana"])
	carta(c, 0, "lanca_arcana", {"casa": Vector2i(2, 0), "x": 2})
	igual(c.personagens[1].vida, 23, "linha acerta além da casa clicada")


func teste_controle_do_mago() -> void:
	var c := cena({}, {}, 1)
	dar(c, 0, ["repulsao"])
	dar(c, 1, ["golpe_oportuno"])
	igual(carta(c, 0, "repulsao", {"casa": Vector2i(2, 0)}), "", "joga repulsão")
	igual(c.personagens[1].pos, Vector2i(3, 0), "empurra 1 casa")
	igual(c.prioridade, 1, "não abre Golpe Oportuno e passa a vez")
	c = cena()
	c.personagens[0].pos = Vector2i(1, 2)
	c.personagens[1].pos = Vector2i(2, 2)
	dar(c, 0, ["repulsao"])
	carta(c, 0, "repulsao", {"casa": Vector2i(2, 2)})
	igual(c.personagens[1].pos, Vector2i(2, 2), "obstáculo detém")
	c = cena()
	c.personagens[1].pos = Vector2i(2, 1)
	dar(c, 0, ["repulsao"])
	carta(c, 0, "repulsao", {"casa": Vector2i(2, 1)})
	igual(c.personagens[1].pos, Vector2i(2, 1), "diagonal também é detida por obstáculo")
	c = cena({}, {}, 4)
	dar(c, 0, ["passos_pesados"])
	carta(c, 0, "passos_pesados", {"casa": c.personagens[1].pos})
	igual(c.personagens[1].movimento_disponivel(1), 1, "lentidão tira 2 de movimento")
	igual(c.personagens[1].movimento_maximo(2), 1, "vale no próximo turno")
	igual(c.personagens[1].movimento_maximo(3), 3, "e depois acaba")


func teste_eventos_para_a_interface() -> void:
	var c := cena({}, {}, 4)
	var eventos: Array = []
	c.ocorreu.connect(func(e: Dictionary) -> void: eventos.append(e))
	var destino := Vector2i(3, 0)
	c.executar({"acao": "mover", "p": 0, "casa": destino})
	igual(eventos[0].t, "mover", "avisa o movimento")
	igual(eventos[0].caminho, [Vector2i(2, 0), destino] as Array[Vector2i], "com o caminho casa a casa")
	eventos.clear()
	c = cena()
	c.ocorreu.connect(func(e: Dictionary) -> void: eventos.append(e))
	c.personagens[0].reserva.F = 9
	c.executar({"acao": "atacar", "p": 0, "modo": 0, "x": 0, "casa": c.personagens[1].pos})
	while c.em_janela():
		c.executar({"acao": "passar"})
	igual(eventos.map(func(e: Dictionary) -> String: return e.t), ["mira", "golpe", "dano"], "ataque: mira, golpe e dano, nesta ordem")
	igual(eventos[2].vida, c.personagens[1].vida, "dano informa a vida que restou")


func teste_repulsao_em_resposta() -> void:
	var c := cena({}, {}, 3)
	dar(c, 1, ["repulsao"])
	c.executar({"acao": "mover", "p": 0, "casa": Vector2i(3, 0)})
	igual(c.topo().get("janela", ""), "engajado", "engajado pode responder antes do golpe")
	igual(c.quem_decide(), 1, "quem decide é o engajado")
	igual(carta(c, 1, "repulsao", {"casa": Vector2i(3, 0)}), "", "repele")
	igual(c.personagens[0].pos, Vector2i(2, 0), "atacante recua 1 casa")
	igual([c.em_engajar(), c.prioridade], [false, 1], "perde o ataque de engajar")
	c = cena({}, {}, 3)
	dar(c, 1, ["repulsao"])
	c.executar({"acao": "mover", "p": 0, "casa": Vector2i(3, 0)})
	c.executar({"acao": "passar"})
	ok(c.em_engajar(), "sem resposta, o ataque segue")


func teste_barreira() -> void:
	var c := cena({}, {}, 3)
	dar(c, 0, ["dardo_de_mana"])
	dar(c, 1, ["barreira_de_mana"])
	carta(c, 0, "dardo_de_mana", {"casa": c.personagens[1].pos})
	carta(c, 1, "barreira_de_mana")
	igual(c.personagens[1].vida, 29, "barreira reduz dano mágico")


func teste_truques_diversos() -> void:
	var c := cena()
	dar(c, 0, ["peso_do_corpo", "vigor_forca", "vigor_forca"])
	ok(carta(c, 0, "peso_do_corpo", {"x": 2}) != "", "reação não é jogada sem um ataque")
	atacar(c)
	igual([c.topo().get("janela", ""), c.quem_decide()], ["ataque_escolhido", 0], "depois do ataque, pergunta ao atacante")
	igual(carta(c, 0, "peso_do_corpo", {"x": 2}), "", "peso do corpo")
	igual(c.personagens[0].reserva.F, 16, "descarte não gera vigor")
	igual(c.personagens[1].vida, 22, "4 + 2X")
	c = cena()
	dar(c, 0, ["aumentar_eficiencia", "recuperar_folego"])
	carta(c, 0, "aumentar_eficiencia")
	igual(c.custo_carta(c.personagens[0], "recuperar_folego").F, 1, "desconto")
	igual(c.custo_carta(c.personagens[0], "peso_do_corpo").F, 1, "custo não zera")


func teste_explosao_de_vigor() -> void:
	var c := cena({"arma": "martelo"}, {"arma": "adaga"})
	c.personagens[0].reserva.F = 14
	dar(c, 0, ["posicao_ofensiva", "explosao_de_vigor", "posicao_ofensiva"])
	ok(carta(c, 0, "explosao_de_vigor") != "", "só depois de um ataque")
	c.personagens[1].vida_max = 60
	c.personagens[1].vida = 60
	atacar(c)
	carta(c, 0, "posicao_ofensiva")
	igual([c.topo().get("janela", ""), c.personagens[1].vida], ["ataque_resolvido", 40], "depois do dano, pergunta")
	igual(carta(c, 0, "explosao_de_vigor"), "", "joga a Explosão")
	ok(c.em_golpe_extra(c.personagens[0]), "escolhe o segundo golpe")
	igual(atacar(c), "", "ignora o limite por turno")
	ok(carta(c, 0, "posicao_ofensiva") != "", "não pode ser dobrado")
	while c.em_janela():
		c.executar({"acao": "passar"})
	igual([c.personagens[1].vida, c.personagens[0].reserva.F, c.prioridade, c.pilha.size()], [30, 0, 1, 0], "10 sem dobro, custo 6 + 2 + 2 + 4, e a vez passa")
	# Desconto com mínimo de 1 e X; vale também se o primeiro golpe for esquivado.
	c = cena()
	c.personagens[0].reserva = {"F": 9, "D": 0, "I": 0}
	dar(c, 0, ["explosao_de_vigor"])
	dar(c, 1, ["evasao", "evasao"])
	atacar(c)
	carta(c, 1, "evasao")
	igual([c.topo().get("janela", ""), c.personagens[1].vida], ["ataque_resolvido", 30], "vale após esquiva")
	carta(c, 0, "explosao_de_vigor")
	igual(c.custo_modo(c.personagens[0], 0).F, 1, "golpe de 3F sai por 1F")
	ok(atacar(c, 0, 0, 4) != "", "X acima do vigor é recusado")
	igual(atacar(c, 0, 0, 3), "", "o que sobra vai para X")
	igual(c.quem_decide(), 1, "o alvo pode se defender do segundo golpe")
	c.executar({"acao": "passar"})
	igual([c.personagens[1].vida, c.personagens[0].reserva.F], [23, 0], "4 + 3")
	# Sem vigor para o golpe, a carta nem é oferecida; desistir passa a vez.
	c = cena({"arma": "martelo"})
	c.personagens[0].reserva.F = 11
	dar(c, 0, ["explosao_de_vigor"])
	atacar(c)
	igual([c.pilha.size(), c.prioridade], [0, 1], "falta 1F para carta e golpe")
	c = cena({"arma": "martelo"})
	c.personagens[0].reserva.F = 10
	dar(c, 0, ["explosao_de_vigor", "vigor_forca"])
	atacar(c)
	ok(c.em_janela(), "conta o vigor da mão")
	c.executar({"acao": "passar"})
	igual([c.pilha.size(), c.prioridade], [0, 1], "recusar passa a vez")
	c = cena({"arma": "arco_curto"}, {}, 3)
	dar(c, 0, ["explosao_de_vigor"])
	atacar(c)
	ok(not c.em_janela(), "não vale para arco")
	# A IA emenda o segundo golpe para vencer.
	c = cena()
	c.personagens[1].vida = 8
	c.personagens[0].reserva = {"F": 6, "D": 0, "I": 0}
	dar(c, 0, ["explosao_de_vigor"])
	var ia := IA.criar(0, 1)
	atacar(c)
	while c.quem_decide() == 0 and not c.acabou and not c.pilha.is_empty():
		igual(c.executar(ia.decidir(c)), "", "jogada da IA")
	igual(c.personagens[1].vida, 0, "a IA usa a carta")


func teste_cajado_e_bestas() -> void:
	var c := cena({"arma": "cajado"}, {"armadura": "couro_reforcado"}, 3)
	atacar(c)
	igual([c.personagens[1].vida, c.personagens[0].reserva.I], [25, 16], "5 mágico ignora o couro e custa 4I")
	c = cena({"arma": "cajado"}, {"armadura": "manto_runico"}, 3)
	c.personagens[0].melhorias.append("foco_arcano")
	dar(c, 0, ["sobrecarga"])
	atacar(c)
	ok(not c.em_janela(), "Sobrecarga não vale para o Cajado")
	igual(c.personagens[1].vida, 27, "nem Foco Arcano; o manto reduz 2")
	c = cena({"arma": "besta_pesada"}, {}, 3)
	atacar(c)
	igual([c.personagens[1].vida, c.personagens[0].reserva.D], [24, 16], "besta usa Destreza")
	c = cena({"arma": "besta_leve"}, {}, 3)
	c.personagens[0].reserva = {"F": 0, "D": 0, "I": 20}
	ok(atacar(c) != "", "Inteligência não dispara a besta")


func teste_forca_interior() -> void:
	var c := cena()
	dar(c, 0, ["forca_interior"])
	igual(carta(c, 0, "forca_interior"), "", "concentra")
	c.prioridade = 0
	ok(atacar(c) != "", "não ataca neste turno")
	fim_de_turno(c)
	c.prioridade = 0
	atacar(c)
	igual(c.personagens[1].vida, 18, "4 + 8 no próximo turno")
	c.prioridade = 0
	atacar(c, 0, 1)
	igual(c.personagens[1].vida, 15, "só o primeiro ataque")
	c = cena()
	atacar(c)
	dar(c, 0, ["forca_interior"])
	c.prioridade = 0
	ok(carta(c, 0, "forca_interior") != "", "recusada depois de atacar")


func teste_golpe_no_joelho() -> void:
	var c := cena()
	dar(c, 0, ["golpe_no_joelho"])
	atacar(c)
	igual(carta(c, 0, "golpe_no_joelho"), "", "reage ao próprio ataque")
	igual([c.personagens[1].vida, c.personagens[1].com_condicao("enraizado", 2)], [24, true], "4 + 2 e enraíza")
	c = cena()
	dar(c, 0, ["golpe_no_joelho"])
	dar(c, 1, ["evasao"])
	atacar(c)
	carta(c, 0, "golpe_no_joelho")
	carta(c, 1, "evasao")
	igual([c.personagens[1].vida, c.personagens[1].com_condicao("enraizado", 1)], [30, false], "esquivado não enraíza")


func teste_investida() -> void:
	var c := cena({}, {}, 4)
	dar(c, 0, ["investida"])
	c.personagens[0].reserva = {"F": 20, "D": 2, "I": 0}
	ok(carta(c, 0, "investida", {"casa": Vector2i(4, 0), "x": 7}) != "", "no máximo 6F")
	ok(carta(c, 0, "investida", {"casa": Vector2i(5, 0), "x": 0}) != "", "não para em casa ocupada")
	igual(carta(c, 0, "investida", {"casa": Vector2i(4, 0), "x": 6}), "", "investe")
	ok(c.em_investida(c.personagens[0]), "escolhe o golpe ao chegar")
	ok(atacar(c, 0, 0, 1) != "", "o X da arma não vale")
	igual(atacar(c), "", "golpeia")
	igual([c.personagens[0].pos, c.personagens[1].vida, c.personagens[0].reserva.F, c.personagens[0].reserva.D, c.personagens[0].mov_gasto],
		[Vector2i(4, 0), 17, 11, 0, 0], "4 da espada + 3 casas + 6F, pagando 6F + 3F")
	c.prioridade = 0
	ok(atacar(c) != "", "conta para o limite por turno")
	# O X deixa reservado o custo do golpe.
	c = cena({"arma": "martelo"}, {}, 4)
	dar(c, 0, ["investida"])
	c.personagens[0].reserva = {"F": 8, "D": 2, "I": 0}
	ok(carta(c, 0, "investida", {"casa": Vector2i(4, 0), "x": 3}) != "", "8F: 6 do martelo e só 2 de X")
	carta(c, 0, "investida", {"casa": Vector2i(4, 0), "x": 2})
	atacar(c)
	igual([c.personagens[1].vida, c.personagens[0].reserva.F], [15, 0], "10 + 3 + 2")
	# Sem vigor para o golpe, só avança.
	c = cena({"arma": "martelo"}, {}, 4)
	dar(c, 0, ["investida"])
	c.personagens[0].reserva = {"F": 5, "D": 2, "I": 0}
	carta(c, 0, "investida", {"casa": Vector2i(4, 0), "x": 0})
	igual([c.personagens[0].pos, c.personagens[1].vida, c.pilha.size(), c.prioridade], [Vector2i(4, 0), 30, 0, 1], "sem 6F o ataque se perde")
	c = cena({}, {}, 4)
	dar(c, 0, ["investida"])
	carta(c, 0, "investida", {"casa": Vector2i(3, 0), "x": 2})
	igual([c.personagens[0].pos, c.personagens[1].vida, c.personagens[0].reserva.F, c.personagens[0].reserva.D, c.prioridade],
		[Vector2i(3, 0), 30, 18, 18, 1], "sem alcance: só avança e perde os custos")
	c = cena({}, {}, 4)
	c.personagens[0].condicoes.enraizado = 1
	dar(c, 0, ["investida"])
	ok(carta(c, 0, "investida", {"casa": Vector2i(4, 0), "x": 0}) != "", "enraizado não investe")


func teste_emboscada() -> void:
	# Entrar no alcance ativa; 8 ou mais atordoa e corta o movimento e o ataque.
	var c := cena({}, {"arma": "martelo"}, 4)
	dar(c, 0, ["evasao"])
	dar(c, 1, ["emboscada"])
	c.prioridade = 1
	igual(carta(c, 1, "emboscada"), "", "arma a emboscada")
	c.prioridade = 0
	igual(c.executar({"acao": "mover", "p": 0, "casa": Vector2i(4, 0)}), "", "entra")
	igual([c.personagens[0].vida, c.personagens[0].com_condicao("atordoado", 1), c.em_engajar()], [20, true, false], "10 sem resposta e atordoa")
	igual(c.personagens[1].soma("emboscada", 1), 0, "vale uma vez")
	# Menos de 8 não atordoa, e o inimigo ainda pode atacar.
	c = cena({}, {}, 3)
	dar(c, 1, ["emboscada"])
	c.prioridade = 1
	carta(c, 1, "emboscada")
	c.prioridade = 0
	c.executar({"acao": "mover", "p": 0, "casa": Vector2i(3, 0)})
	igual([c.personagens[0].vida, c.em_engajar()], [26, true], "4 de dano e o combate segue")
	# Quem já estava ao lado só sofre no começo do próximo turno, com a Força Interior somada.
	c = cena()
	dar(c, 0, ["forca_interior", "emboscada"])
	carta(c, 0, "forca_interior")
	c.prioridade = 0
	carta(c, 0, "emboscada")
	igual(c.personagens[1].vida, 30, "já estava ao lado: ainda não")
	fim_de_turno(c)
	igual([c.turno, c.personagens[1].vida, c.personagens[1].com_condicao("atordoado", 2)], [2, 18, true], "começa o turno engajado: 4 + 8 e atordoa")
	# Investida contra uma emboscada que atordoa perde o ataque.
	c = cena({}, {"arma": "martelo"}, 4)
	dar(c, 0, ["investida"])
	dar(c, 1, ["emboscada"])
	c.prioridade = 1
	carta(c, 1, "emboscada")
	c.prioridade = 0
	carta(c, 0, "investida", {"casa": Vector2i(4, 0), "x": 3})
	igual([c.personagens[0].vida, c.personagens[1].vida, c.personagens[0].pos], [20, 30, Vector2i(4, 0)], "Investida perdida")
	# Expira no fim do turno seguinte.
	c = cena({}, {}, 4)
	dar(c, 1, ["emboscada"])
	c.prioridade = 1
	carta(c, 1, "emboscada")
	fim_de_turno(c)
	fim_de_turno(c)
	igual(c.personagens[1].soma("emboscada", c.turno), 0, "expira")


func teste_ritmo_de_batalha() -> void:
	var c := cena()
	c.personagens[0].melhorias.append("ritmo_de_batalha")
	for n in 5:
		c.personagens[0].baralho.append("vigor_forca")
	atacar(c)
	ok(c.em_escolha(), "oferece a compra")
	igual(c.executar({"acao": "escolher", "i": 0}), "", "paga")
	igual([c.personagens[0].mao.size(), c.personagens[0].reserva.I, c.prioridade], [1, 18, 1], "compra 1 por 2I")
	c.prioridade = 0
	atacar(c, 0, 1)
	ok(not c.em_escolha(), "uma vez por turno")
	c = cena()
	c.personagens[0].melhorias.append("ritmo_de_batalha")
	c.personagens[0].baralho.append("vigor_forca")
	c.personagens[0].reserva.I = 1
	atacar(c)
	ok(not c.em_escolha(), "sem 2I não oferece")


func teste_patada_de_urso() -> void:
	var c := cena()
	c.personagens[0].reserva = {"F": 12, "D": 5, "I": 0}
	dar(c, 0, ["patada_de_urso"])
	atacar(c)
	igual(carta(c, 0, "patada_de_urso"), "", "reage ao próprio ataque")
	igual([c.personagens[1].vida, c.personagens[0].reserva.F], [19, 7], "4 + 7 que sobraram de 12 - 3 - 2, sem gastar")
	c.prioridade = 0
	ok(c.pode_pagar(c.personagens[0], {"F": 7}), "neste turno ainda paga Força")
	fim_de_turno(c)
	c.prioridade = 0
	ok(atacar(c).begins_with("Patada de Urso"), "no próximo turno não paga Força")
	igual(c.pode_pagar(c.personagens[0], {"F": 1}, true), false, "nem com a mão")
	igual(atacar(c, 0, 1), "", "mas o modo de Destreza funciona")
	fim_de_turno(c)
	c.prioridade = 0
	igual(atacar(c), "", "depois volta ao normal")


func teste_nocaute() -> void:
	var c := cena({"arma": "martelo"})
	dar(c, 0, ["nocaute"])
	atacar(c)
	igual(carta(c, 0, "nocaute"), "", "reage")
	igual([c.personagens[1].vida, c.personagens[1].com_condicao("atordoado", 1), c.personagens[1].com_condicao("enraizado", 2)], [20, true, true], "10 de dano: atordoa e depois enraíza")
	fim_de_turno(c)
	igual([c.personagens[1].com_condicao("atordoado", 2), c.personagens[1].movimento_disponivel(2)], [false, 0], "no turno seguinte age, mas não se move")
	fim_de_turno(c)
	ok(c.personagens[1].movimento_disponivel(3) > 0, "depois se move")
	c = cena({"arma": "martelo"}, {"armadura": "couro_reforcado"})
	dar(c, 0, ["nocaute"])
	atacar(c)
	carta(c, 0, "nocaute")
	igual(c.personagens[1].condicoes.size(), 0, "menos de 10 depois da armadura: nada")
	c = cena({"arma": "martelo"})
	dar(c, 0, ["nocaute"])
	dar(c, 1, ["forca_de_vontade"])
	atacar(c)
	carta(c, 0, "nocaute")
	carta(c, 1, "forca_de_vontade")
	igual(c.personagens[1].condicoes.size(), 0, "Força de Vontade evita os dois")


func teste_salto_do_tigre() -> void:
	var c := cena({}, {}, 5)
	dar(c, 0, ["salto_do_tigre"])
	igual(carta(c, 0, "salto_do_tigre", {"casa": Vector2i(5, 0)}), "", "avança")
	igual([c.personagens[0].pos, c.personagens[0].mov_gasto, c.personagens[1].com_condicao("enraizado", 2), c.em_engajar()], [Vector2i(5, 0), 0, true, true], "chega, enraíza e pode atacar")
	igual(atacar(c), "", "ataca pagando o custo normal")
	igual(c.personagens[1].vida, 26, "dano normal")
	c = cena({}, {}, 5)
	dar(c, 0, ["salto_do_tigre"])
	carta(c, 0, "salto_do_tigre", {"casa": Vector2i(3, 0)})
	igual([c.personagens[0].pos, c.personagens[1].condicoes.size(), c.pilha.size()], [Vector2i(3, 0), 0, 0], "longe do inimigo, só avança")
	c = cena({}, {"arma": "martelo"}, 5)
	dar(c, 0, ["salto_do_tigre"])
	dar(c, 1, ["emboscada"])
	c.prioridade = 1
	carta(c, 1, "emboscada")
	c.prioridade = 0
	carta(c, 0, "salto_do_tigre", {"casa": Vector2i(5, 0)})
	igual([c.personagens[0].vida, c.personagens[1].condicoes.size()], [20, 0], "atordoado na chegada não enraíza")


func teste_devolver_golpe() -> void:
	var c := cena({"arma": "martelo"}, {"armadura": "couro_reforcado"})
	dar(c, 1, ["devolver_golpe"])
	atacar(c)
	igual(carta(c, 1, "devolver_golpe"), "", "devolve")
	igual([c.personagens[0].vida, c.personagens[1].vida, c.personagens[1].reserva.F], [20, 30, 16], "10 de volta")
	c = cena({"arma": "martelo", "armadura": "couro_reforcado"}, {})
	dar(c, 1, ["devolver_golpe"])
	atacar(c)
	carta(c, 1, "devolver_golpe")
	igual(c.personagens[0].vida, 22, "a armadura do atacante reduz")
	c = cena({"arma": "arco_curto"}, {}, 3)
	dar(c, 1, ["devolver_golpe"])
	atacar(c)
	ok(carta(c, 1, "devolver_golpe") != "", "não serve contra projétil")


func teste_mestre_de_armas() -> void:
	var c := cena({"arma": "martelo"})
	var p := c.personagens[0]
	igual(c.custo_modo(p, 0), {"F": 6}, "sem a melhoria")
	p.melhorias.append("mestre_de_armas")
	igual(c.custo_modo(p, 0), {"F": 3}, "martelo: 6 - 3")
	for vez in 2:
		c.prioridade = 0
		igual(atacar(c), "", "golpe %d" % (vez + 1))
	c.prioridade = 0
	ok(atacar(c) != "", "o terceiro não")
	igual([c.personagens[1].vida, p.reserva.F], [10, 14], "dois golpes por 6F")
	c = cena()
	c.personagens[0].melhorias.append("mestre_de_armas")
	igual([c.custo_modo(c.personagens[0], 0, 2), c.custo_modo(c.personagens[0], 1)], [{"F": 3}, {"D": 3}], "espada: mínimo 1F + X, e a Destreza não muda")


func teste_mago_nivel_4_e_5() -> void:
	var c := cena({}, {}, 3)
	dar(c, 0, ["tempestade_arcana"])
	carta(c, 0, "tempestade_arcana", {"casa": c.personagens[1].pos + Vector2i(-1, 1)})
	igual(c.personagens[1].vida, 23, "a área 3 x 3 alcança o canto")
	c = cena({}, {}, 3)
	c.personagens[1].reserva = {"F": 1, "D": 2, "I": 0}
	dar(c, 0, ["drenar_vigor"])
	carta(c, 0, "drenar_vigor", {"casa": c.personagens[1].pos})
	igual([c.personagens[1].reserva, c.personagens[0].reserva.I], [{"F": 1, "D": 0, "I": 0}, 19], "drena só o que existe")
	c = cena()
	dar(c, 1, ["reflexo_arcano"])
	atacar(c, 0, 0, 3)
	igual(carta(c, 1, "reflexo_arcano"), "", "reflexo")
	igual([c.personagens[1].vida, c.personagens[0].vida], [27, 27], "7 - 4, e devolve 3")
	c = cena()
	c.personagens[0].melhorias.append("mente_expandida")
	for n in 20:
		c.personagens[0].baralho.append("vigor_forca")
	fim_de_turno(c)
	igual(c.personagens[0].mao.size(), 6, "compra até 6")
	for caso: Array in [["couro_reforcado", 21], ["placas_runicas", 26], ["", 21]]:
		c = cena({}, {"armadura": caso[0]}, 3)
		dar(c, 0, ["desintegrar"])
		carta(c, 0, "desintegrar", {"casa": c.personagens[1].pos})
		igual([c.personagens[1].vida, c.personagens[1].armadura], [caso[1], ""], "Desintegrar contra " + caso[0])
	c = cena()
	dar(c, 1, ["passo_etereo"])
	atacar(c)
	var destino := c.personagens[1].pos + Vector2i(2, 0)
	igual(carta(c, 1, "passo_etereo", {"casa": destino}), "", "passo etéreo")
	igual([c.personagens[1].vida, c.personagens[1].pos], [30, destino], "sem dano e em outra casa")
	c = cena({"arma": "cajado"}, {}, 3)
	c.personagens[0].melhorias.append("ascensao_arcana")
	atacar(c)
	igual(c.personagens[1].vida, 23, "Ascensão vale para o Cajado: 5 + 2")


## Personagem 0 contra monstros lado a lado, sem cartas e com 20 de cada vigor.
func cena_monstros(ids: Array, casas: Array) -> Combate:
	var c := Combate.new()
	var configs := [{"nome": "A", "time": 0, "arma": "espada", "baralho": []}]
	for id: String in ids:
		configs.append(MonstrosDB.config(id).merged({"baralho": []}, true))
	c.iniciar(configs, "clareira", 1)
	c.mapa = Mapa.carregar("arena")
	c.mapa.obstaculos.clear()
	c.prioridade = 1
	c.personagens[0].reserva = {"F": 20, "D": 20, "I": 20}
	c.personagens[0].pos = Vector2i(4, 5)
	for i in ids.size():
		c.personagens[i + 1].pos = casas[i]
		c.personagens[i + 1].reserva.M = 20
	return c


## Passa todas as respostas até alguém ter a prioridade.
func resolver(c: Combate) -> void:
	while not c.pilha.is_empty() and not c.acabou:
		if c.em_escolha():
			c.executar({"acao": "escolher", "i": 0})
		elif c.em_descarte():
			c.executar({"acao": "descartar", "cartas": []})
		else:
			c.executar({"acao": "passar"})


func teste_monstros_dados() -> void:
	for id: String in MonstrosDB.FICHAS:
		var ficha: Dictionary = MonstrosDB.FICHAS[id]
		var baralho := MonstrosDB.baralho(id)
		var vigor := baralho.filter(func(c: String) -> bool: return Cartas.obter(c).tipo == "vigor").size()
		ok(vigor >= baralho.size() * Balanceamento.VIGOR_MINIMO, id + ": energia suficiente")
		for carta: String in baralho:
			ok(Cartas.obter(carta).custo.keys().all(func(t: String) -> bool: return t == "M"), carta + " só usa a energia dos monstros")
			ok(not Cartas.existe(carta), carta + " não entra em baralho de jogador")
			ok(ResourceLoader.exists("res://arte/cartas/%s.svg" % carta), "arte de " + carta)
		ok(ResourceLoader.exists("res://arte/cartas/%s.svg" % ficha.arma), "arte de " + ficha.arma)
		ok(MonstrosDB.ARMAS[ficha.arma].modos.all(func(m: Dictionary) -> bool: return m.custo.keys() == ["M"]), id + ": arma usa a energia")
		ok(ficha.tracos.all(func(t: String) -> bool: return MonstrosDB.TRACOS.has(t)), id + ": traços existem")
	for id: String in MonstrosDB.ENCONTROS:
		var grupo: Dictionary = MonstrosDB.ENCONTROS[id]
		var c := Combate.new()
		c.iniciar([PersonagensDB.MODELOS.soldado_1.merged({"time": 0})] + MonstrosDB.configs(id), "clareira", 3)
		igual(c.personagens.size(), grupo.monstros.size() + 1, id + ": todos em campo")
		igual(c.personagens[1].mao.size(), c.personagens[1].tamanho_mao, id + ": mão própria")


func teste_monstros_grupo_livre() -> void:
	var ids := ["lobo", "lobo", "ogro", "dragao"]
	var c := Combate.new()
	c.iniciar([PersonagensDB.MODELOS.soldado_5.merged({"time": 0})] + MonstrosDB.configs_de(ids), "covil", 3)
	igual(c.personagens.slice(1).map(func(p: Personagem) -> String: return p.nome), ["Lobo 1", "Lobo 2", "Ogro", "Dragão Jovem"], "grupo misto numerado")
	var casas := {}
	for p in c.personagens:
		casas[p.pos] = true
	igual(casas.size(), 5, "cada um em sua casa")


func teste_time_de_personagens() -> void:
	for id: String in MapasDB.MAPAS.keys() + MapasDB.ESTILOS.keys():
		var configs: Array = []
		for time in 2:
			for i in Balanceamento.TIME_MAXIMO:
				configs.append(PersonagensDB.MODELOS.mago_3.merged({"time": time}))
		var cheio := Combate.new()
		cheio.iniciar(configs, id, 1)
		var casas := {}
		for p in cheio.personagens:
			ok(cheio.mapa.livre(p.pos), id + ": entrada livre")
			casas[p.pos] = true
		igual(casas.size(), 2 * Balanceamento.TIME_MAXIMO, id + ": cabem dois times completos")
	# Quem não é o alvo só pode responder protegendo o aliado.
	var c := Combate.new()
	var base := {"arma": "espada", "armadura": "", "escudo": "", "baralho": []}
	c.iniciar([base.merged({"nome": "A", "time": 0}), base.merged({"nome": "B", "time": 0}), base.merged({"nome": "C", "time": 1})], "arena", 1)
	for i in 3:
		c.personagens[i].pos = [Vector2i(1, 0), Vector2i(0, 0), Vector2i(2, 0)][i]
		c.personagens[i].reserva = {"F": 20, "D": 20, "I": 20}
	c.prioridade = 1
	dar(c, 1, ["reflexo_arcano", "evasao"])
	dar(c, 0, ["evasao"])
	igual(c.executar({"acao": "atacar", "p": 2, "modo": 0, "x": 0, "casa": Vector2i(1, 0)}), "", "ataca um do time")
	ok(c.em_janela() and c.quem_decide() == 0, "time atacado responde")
	ok(c.pode_responder(c.personagens[0]), "o alvo pode responder")
	var protege: String = HabilidadesDB.CARTAS.keys().filter(func(id: String) -> bool: return Cartas.obter(id).has("protege_aliado"))[0]
	c.personagens[1].mao.assign(["evasao"])
	ok(not c.pode_responder(c.personagens[1]), "o aliado não esquiva pelo alvo")
	c.personagens[1].mao.assign([protege])
	ok(c.pode_responder(c.personagens[1]), "o aliado pode proteger")
	igual(carta(c, 1, protege), "", "aliado protege o alvo")
	resolver(c)
	igual(c.personagens[0].vida, c.personagens[0].vida_max, "alvo protegido não perde vida")
	var ia := IA.criar(0, 1)
	ok(ia._utilidade(c, c.personagens[1], protege) > 0, "IA guarda a proteção quando tem aliado")
	c.personagens[0].vida = 0
	ok(ia._utilidade(c, c.personagens[1], protege) < 0, "IA descarta a proteção quando está só")


func teste_nomes_repetidos_no_time() -> void:
	var configs := [{"nome": "Mago", "time": 0}, {"nome": "Mago", "time": 0}, {"nome": "Soldado", "time": 0}, {"nome": "Mago", "time": 1}]
	Preparacao._diferenciar(configs)
	igual(configs.map(func(x: Dictionary) -> String: return x.nome), ["Mago 1 Azul", "Mago 2 Azul", "Soldado", "Mago Vermelho"], "nomes diferentes em campo")


func teste_monstros_tracos() -> void:
	var c := cena_monstros(["lobo", "lobo"], [Vector2i(5, 5), Vector2i(9, 9)])
	c.executar({"acao": "atacar", "p": 1, "modo": 0, "x": 0, "casa": Vector2i(4, 5)})
	resolver(c)
	igual([c.personagens[0].vida, c.personagens[1].reserva.M], [27, 18], "lobo sozinho: 3 de dano por 2 de Miasma")
	c = cena_monstros(["lobo", "lobo"], [Vector2i(5, 5), Vector2i(3, 6)])
	c.executar({"acao": "atacar", "p": 1, "modo": 0, "x": 0, "casa": Vector2i(4, 5)})
	resolver(c)
	igual(c.personagens[0].vida, 25, "matilha: +2")
	c = cena_monstros(["goblin_lanceiro"], [Vector2i(5, 5)])
	c.executar({"acao": "atacar", "p": 1, "modo": 0, "x": 0, "casa": Vector2i(4, 5)})
	resolver(c)
	igual([c.personagens[1].pos, c.personagens[1].movimento_disponivel(c.turno), c.prioridade], [Vector2i(6, 5), 3, 0], "covarde: recua de graça e passa a vez")
	c = cena_monstros(["ogro"], [Vector2i(5, 5)])
	c.executar({"acao": "atacar", "p": 1, "modo": 0, "x": 0, "casa": Vector2i(4, 5)})
	resolver(c)
	igual([c.personagens[0].vida, c.personagens[0].pos], [22, Vector2i(3, 5)], "brutamontes: empurra 1")
	c = cena_monstros(["esqueleto"], [Vector2i(5, 5)])
	c.prioridade = 0
	c.personagens[1].vida = 3
	c.executar({"acao": "atacar", "p": 0, "modo": 0, "x": 1, "casa": Vector2i(5, 5)})
	resolver(c)
	igual([c.personagens[1].vida, c.personagens[1].remontou, c.acabou], [5, true, false], "ossos (5 - 2 = 3) e remontar")
	c.prioridade = 0
	c._ferir(c.personagens[1], 9)
	ok(c.acabou, "só remonta uma vez")
	c = cena_monstros(["dragao"], [Vector2i(5, 5)])
	c._ferir(c.personagens[1], 25)
	for i in 2:
		c.prioridade = 1
		igual(c.executar({"acao": "atacar", "p": 1, "modo": 0, "x": 0, "casa": Vector2i(4, 5)}), "", "fúria: ataque %d" % (i + 1))
		resolver(c)
	igual(c.personagens[0].vida, 30 - 14, "fúria: 5 + 2, duas vezes")


func teste_monstros_variantes() -> void:
	igual([MonstrosDB.nome("lobo"), MonstrosDB.nome("lobo:elite"), MonstrosDB.nome("ogro:corrompido")], ["Lobo", "Lobo de Elite", "Ogro Corrompido"], "nome da versão")
	for id: String in MonstrosDB.FICHAS:
		for versao: String in MonstrosDB.VARIANTES:
			var p := Personagem.criar(MonstrosDB.config(id + ":" + versao))
			ok(p.traco(versao) and p.vida == p.vida_max and p.vida == MonstrosDB.vida(id + ":" + versao), "%s %s" % [id, versao])
		ok(MonstrosDB.vida(id + ":elite") > MonstrosDB.vida(id), id + ": o elite tem mais vida")
	var morder := {"acao": "atacar", "p": 1, "modo": 0, "x": 0, "casa": Vector2i(4, 5)}
	var c := cena_monstros(["lobo:elite"], [Vector2i(5, 5)])
	c.executar(morder)
	resolver(c)
	igual(c.personagens[0].vida, 26, "elite: 3 + 1")
	c = cena_monstros(["lobo", "lobo_alfa"], [Vector2i(5, 5), Vector2i(9, 9)])
	c.executar(morder)
	resolver(c)
	igual(c.personagens[0].vida, 26, "o líder fortalece os outros mesmo de longe")
	c = cena_monstros(["lobo", "lobo_alfa"], [Vector2i(5, 5), Vector2i(9, 9)])
	c._ferir(c.personagens[2], 99)
	c.executar(morder)
	resolver(c)
	igual(c.personagens[0].vida, 27, "sem o líder, o bônus acaba")
	c = cena_monstros(["goblin_campeao", "lobo"], [Vector2i(5, 5), Vector2i(9, 9)])
	c._ferir(c.personagens[2], 99)
	igual(c.clonar(1, 1).personagens[1].vinganca, 1, "a cópia da IA conhece a vingança")
	c.executar(morder)
	resolver(c)
	igual(c.personagens[0].vida, 25, "vingança: 4 + 1")
	# A explosão pega todos os vizinhos e pode acender outra.
	c = cena_monstros(["lobo:corrompido", "lobo:corrompido", "ogro"], [Vector2i(5, 5), Vector2i(6, 6), Vector2i(7, 7)])
	c.personagens[2].vida = 3
	c._ferir(c.personagens[1], 99)
	igual(c.personagens.map(func(p: Personagem) -> int: return p.vida), [27, 0, 0, 34], "explosões em cadeia")
	ok(not c.acabou, "ainda resta o ogro")
	c = cena_monstros(["lobo:corrompido"], [Vector2i(5, 5)])
	c.personagens[0].vida = 2
	c._ferir(c.personagens[1], 99)
	igual([c.acabou, c.vencedor], [true, Combate.EMPATE], "se a explosão leva o último herói, é empate")


## A prévia usa uma cópia: acerta o dano e não mexe no combate.
func teste_previa() -> void:
	var c := cena_monstros(["lobo", "lobo"], [Vector2i(5, 5), Vector2i(9, 9)])
	c.prioridade = 1
	var morder := {"acao": "atacar", "p": 1, "modo": 0, "x": 0, "casa": Vector2i(4, 5)}
	c._temp(c.personagens[1], "rosnado", 2)
	var antes := [c.personagens[0].vida, c.personagens[1].reserva.duplicate(), c.pilha.size()]
	igual(c.prever(morder), {0: 5}, "3 + 2")
	igual([c.personagens[0].vida, c.personagens[1].reserva, c.pilha.size()], antes, "a prévia não muda nada")
	c.executar(morder)
	resolver(c)
	igual(antes[0] - c.personagens[0].vida, 5, "e o golpe de verdade causa o mesmo")
	igual(c.prever({"acao": "atacar", "p": 0, "modo": 0, "x": 0, "casa": Vector2i(9, 9)}), {}, "sem alvo, sem prévia")


func teste_alfa_anciao() -> void:
	var c := cena_monstros(["alfa_anciao", "lobo", "ogro"], [Vector2i(8, 5), Vector2i(5, 5), Vector2i(9, 9)])
	var alfa := c.personagens[1]
	igual([alfa.vida, alfa.mao_ocupada(), "uivo_ancestral" in alfa.mao], [30, 0, true], "30 de vida, e o uivo já na mão")
	# Rosnar: só os outros lobos, a até 5 casas em círculo, e sem acumular.
	var morder := {"acao": "atacar", "p": 2, "modo": 0, "x": 0, "casa": Vector2i(4, 5)}
	dar(c, 1, ["rosnar", "rosnar"])
	for i in 2:
		c.prioridade = 1
		igual(carta(c, 1, "rosnar"), "", "rosna")
		resolver(c)
	igual(c.personagens.map(func(p: Personagem) -> int: return p.soma("rosnado", 1)), [0, 0, 2, 0], "não acumula nem vale para ele ou para o ogro")
	igual([c.personagens[2].soma("rosnado", 2), c.personagens[2].soma("rosnado", 3)], [2, 0], "dura até o final do próximo turno")
	c.prioridade = 1
	c.executar(morder)
	resolver(c)
	igual(c.personagens[0].vida, 25, "3 + 2")
	for caso: Array in [[Vector2i(4, 2), 2], [Vector2i(3, 5), 2], [Vector2i(4, 1), 0], [Vector2i(2, 5), 0]]:
		c = cena_monstros(["alfa_anciao", "lobo"], [Vector2i(8, 5), caso[0]])
		dar(c, 1, ["rosnar"])
		carta(c, 1, "rosnar")
		resolver(c)
		igual(c.personagens[2].soma("rosnado", 1), caso[1], "círculo de 5: %s" % caso[0])
	# Uivo: três lobos, uma vez só.
	c = cena_monstros(["alfa_anciao", "lobo"], [Vector2i(0, 0), Vector2i(1, 0)])
	c.personagens[1].mao = ["uivo_ancestral"] as Array[String]
	var eventos: Array = []
	c.ocorreu.connect(func(e: Dictionary) -> void: eventos.append(e.t))
	igual(carta(c, 1, "uivo_ancestral"), "", "uiva")
	resolver(c)
	igual([c.personagens.size(), eventos.count("invocar")], [6, 3], "três lobos novos")
	igual(c.personagens.slice(3).map(func(p: Personagem) -> Array: return [p.nome, p.indice, p.time, p.mao.size(), p.vida]),
		[["Lobo 2", 3, 1, 0, 7], ["Lobo 3", 4, 1, 0, 7], ["Lobo 4", 5, 1, 0, 7]], "chegam sem cartas")
	var casas := {}
	for p in c.personagens:
		casas[p.pos] = true
		ok(c.mapa.livre(p.pos), "em casa livre")
	igual(casas.size(), 6, "cada um na sua casa")
	alfa = c.personagens[1]
	igual([alfa.gastas, "uivo_ancestral" in alfa.descarte + alfa.baralho + alfa.mao], [["uivo_ancestral"], false], "não volta para o baralho")
	igual(c.clonar(1, 1).personagens.size(), 6, "a cópia da IA conhece os novos")
	c.executar({"acao": "passar"})
	c.executar({"acao": "passar"})
	resolver(c)
	igual([c.turno, c.personagens[3].mao.size()], [2, 3], "compram no turno seguinte")
	# A IA usa os dois poderes por conta própria e não descarta o uivo.
	c = cena_monstros(["alfa_anciao", "lobo"], [Vector2i(9, 5), Vector2i(8, 5)])
	c.personagens[1].mao = ["uivo_ancestral"] as Array[String]
	var ia := IA.criar(1, 1)
	for i in 12:
		if c.turno > 1 or c.personagens.size() > 3:
			break
		c.executar(ia.decidir(c) if c.quem_decide() == 1 else {"acao": "passar"})
	igual([c.turno, c.personagens.size()], [1, 6], "a IA uiva assim que pode")
	c.personagens[1].mao = ["uivo_ancestral"] as Array[String]
	c.personagens[1].reserva.M = 0
	c.pilha.append({"t": "descarte", "p": c.personagens[1]})
	igual(ia.decidir(c), {"acao": "descartar", "cartas": []}, "guarda o uivo")


func teste_monstros_apoio() -> void:
	var c := cena_monstros(["goblin_xama", "lobo"], [Vector2i(7, 5), Vector2i(7, 7)])
	c.personagens[2].vida = 1
	dar(c, 1, ["remendo_tribal"])
	ok(carta(c, 1, "remendo_tribal", {"casa": Vector2i(4, 5)}) != "", "não cura o inimigo")
	igual(carta(c, 1, "remendo_tribal", {"casa": Vector2i(7, 7)}), "", "cura o aliado")
	resolver(c)
	igual([c.personagens[2].vida, c.personagens[1].vida], [6, 10], "só o aliado recebe")
	c = cena_monstros(["lobo_alfa"], [Vector2i(5, 5)])
	dar(c, 1, ["marcar_presa"])
	carta(c, 1, "marcar_presa", {"casa": Vector2i(4, 5)})
	resolver(c)
	c.prioridade = 1
	c.executar({"acao": "atacar", "p": 1, "modo": 0, "x": 0, "casa": Vector2i(4, 5)})
	resolver(c)
	igual(c.personagens[0].vida, 24, "a presa marcada sofre +2")
	c = cena_monstros(["necromante", "esqueleto"], [Vector2i(7, 5), Vector2i(7, 7)])
	c._ferir(c.personagens[2], 99)
	dar(c, 1, ["reerguer_ossos"])
	carta(c, 1, "reerguer_ossos", {"casa": Vector2i(7, 7)})
	resolver(c)
	igual([c.personagens[2].vida, c.personagens[2].remontou], [9, false], "5 da remontagem + 4")
	c._ferir(c.personagens[2], 99)
	igual(c.personagens[2].vida, 5, "e se remonta outra vez")


func teste_campanha_andares_e_variantes() -> void:
	for tipo: String in CampanhaDB.CALABOUCOS:
		var ficha: Dictionary = CampanhaDB.CALABOUCOS[tipo]
		igual(ficha.grupos.size(), ficha.andares - 1, tipo + ": encontros para cada andar")
		for andar: Array in ficha.grupos:
			ok(andar.size() >= 2, tipo + ": há o que variar em cada andar")
			for grupo: Array in andar:
				ok(grupo.size() <= Balanceamento.MONSTROS_MAXIMO and grupo.all(func(id: String) -> bool: return MonstrosDB.FICHAS.has(id)), "%s: grupo válido %s" % [tipo, grupo])
	var c := _expedicao(5)
	var ficha: Dictionary = CampanhaDB.CALABOUCOS.toca
	var versoes := [0, 0]
	for andar in 2:
		c.expedicao.andar = andar * 2
		var antes: Array = []
		for i in 200:
			var grupo := c._sortear_grupo(ficha)
			var ids := grupo.map(func(m: Dictionary) -> String: return m.id)
			if ids == antes:
				ok(false, "o mesmo grupo duas vezes seguidas")
			antes = ids
			versoes[andar] += grupo.filter(func(m: Dictionary) -> bool: return m.has("variante")).size()
	ok(versoes[0] > 10 and versoes[1] > versoes[0] * 2, "mais versões no fundo: %s" % [versoes])
	c.expedicao.mochila = {}
	c.expedicao.combate = {"tipo": "encontro", "inimigos": [{"id": "lobo", "variante": "elite"}], "mapa": "clareira"}
	igual([c.configs_combate()[3].nome, c.configs_combate()[3].vida], ["Lobo de Elite", 11], "o elite entra no combate")
	igual(c.resolver_combate(true, [30, 30, 30], [0, 0, 0]).itens, {"pele_lobo": 2, "presa_corrompida": 1}, "elite: comum em dobro e o raro com certeza")
	c.expedicao.combate = {"tipo": "encontro", "inimigos": [{"id": "lobo", "variante": "corrompido"}], "mapa": "clareira"}
	ok(c.resolver_combate(true, [30, 30, 30], [0, 0, 0]).itens.has("essencia_miasma"), "corrompido: deixa a essência")
	for id: String in CampanhaDB.ITENS:
		ok(ResourceLoader.exists("res://arte/campanha/%s.svg" % id), "arte do item " + id)


func teste_monstros_cartas() -> void:
	var c := cena_monstros(["goblin_arqueiro"], [Vector2i(7, 5)])
	c.personagens[1].mao = ["ponta_envenenada"] as Array[String]
	c.executar({"acao": "atacar", "p": 1, "modo": 0, "x": 0, "casa": Vector2i(4, 5)})
	igual(c.executar({"acao": "carta", "p": 1, "i": 0}), "", "veneno na flecha")
	resolver(c)
	ok(c.personagens[0].com_condicao("envenenado", c.turno), "envenenado")
	for esperado: int in [25, 23, 23]:
		for i in 2:
			c.executar({"acao": "passar"})
		resolver(c)
		igual(c.personagens[0].vida, esperado, "veneno por dois finais de turno")
	c = cena_monstros(["lobo", "lobo"], [Vector2i(7, 5), Vector2i(9, 9)])
	c.personagens[1].mao = ["uivo", "bote"] as Array[String]
	c.executar({"acao": "carta", "p": 1, "i": 0})
	resolver(c)
	igual(c.personagens[2].soma("dano_causado", c.turno), 1, "o uivo vale para o outro lobo")
	c.prioridade = 1
	igual(c.executar({"acao": "carta", "p": 1, "i": 0, "casa": Vector2i(5, 5)}), "", "bote")
	igual(c.executar({"acao": "atacar", "p": 1, "modo": 0, "x": 0, "casa": Vector2i(4, 5)}), "", "morde ao chegar")
	resolver(c)
	igual(c.personagens[0].vida, 30 - 6, "3 + 2 casas + uivo")
	c = cena_monstros(["esqueleto"], [Vector2i(5, 5)])
	c.personagens[1].vida = 6
	c.personagens[1].mao = ["toque_sepulcral"] as Array[String]
	c.executar({"acao": "carta", "p": 1, "i": 0, "casa": Vector2i(4, 5)})
	resolver(c)
	igual([c.personagens[0].vida, c.personagens[1].vida], [27, 9], "toque sepulcral cura")
	c = cena_monstros(["dragao"], [Vector2i(8, 5)])
	c.personagens[0].mao = ["contramagica"] as Array[String]
	c.personagens[1].mao = ["sopro_de_fogo"] as Array[String]
	c.executar({"acao": "carta", "p": 1, "i": 0, "casa": Vector2i(7, 5)})
	resolver(c)
	igual(c.personagens[0].vida, 22, "sopro: 8, e não é magia humana para ser anulada")
	c.prioridade = 0
	c.personagens[0].mao = ["drenar_vigor"] as Array[String]
	c.executar({"acao": "carta", "p": 0, "i": 0, "casa": Vector2i(8, 5)})
	resolver(c)
	igual([c.personagens[1].reserva.M, c.personagens[0].reserva.I], [11, 20], "drenar vigor tira Miasma e vira Inteligência")


func teste_versoes_por_nivel() -> void:
	igual(PersonagensDB.MODELOS.size(), PersonagensDB.ARQUETIPOS.size() * PersonagensDB.NIVEL_CRIACAO, "cada pronto tem uma versão por nível")
	for id: String in PersonagensDB.ARQUETIPOS:
		for nivel in range(1, PersonagensDB.NIVEL_CRIACAO + 1):
			var config: Dictionary = PersonagensDB.MODELOS[PersonagensDB.id_modelo(id, nivel)]
			igual(config.nivel, nivel, "nível de " + id)
			ok(config.baralho.any(func(c: String) -> bool: return Cartas.obter(c).get("nivel", 0) == nivel), "%s %d usa habilidade do nível" % [id, nivel])


func teste_personagem_novo() -> void:
	for classe in PersonagensDB.CLASSES:
		for nivel in range(1, PersonagensDB.NIVEL_CRIACAO + 1):
			var config := PersonagensDB.inicial(classe, nivel)
			var nome := "%s nível %d" % [classe, nivel]
			igual(Personagem.avisos(config).size() + Personagem.validar(config).size(), 0, nome + " dentro das regras")
			igual(config.baralho.size(), [10, 12, 15, 18, 20][nivel - 1], nome + ": tamanho")
			igual(config.baralho.filter(func(id: String) -> bool: return Cartas.obter(id).has("grau")).size(), nivel, nome + ": melhorias")
	BaralhosSalvos.caminho = "user://teste_baralhos.json"
	var novo := PersonagensDB.inicial("mago", 2)
	novo.nome = "Prova"
	BaralhosSalvos.salvar(novo)
	igual([BaralhosSalvos.todos().Prova.classe, BaralhosSalvos.todos().Prova.nivel], ["mago", 2], "guarda classe e nível")
	ok(BaralhosSalvos.motivo_nome("Prova") != "", "nome repetido")
	igual(BaralhosSalvos.motivo_nome("Prova", "Prova"), "", "mas pode manter o próprio")
	ok(BaralhosSalvos.motivo_nome("Soldado Veterano") != "", "nome de personagem pronto")
	ok(BaralhosSalvos.motivo_nome("") != "", "nome vazio")
	igual(BaralhosSalvos.nome_livre("Prova"), "Prova 2", "sugere outro nome")
	DirAccess.remove_absolute(BaralhosSalvos.caminho)


func teste_aviso_de_nivel() -> void:
	var cartas: Array = ["vigor_forca", "vigor_forca", "nocaute"]
	igual(Personagem.avisos({"nivel": 3, "baralho": cartas}).size(), 1, "habilidade acima do nível gera aviso")
	igual(Personagem.avisos({"nivel": 5, "baralho": cartas}).size(), 0, "no nível certo, não")
	for id: String in PersonagensDB.MODELOS:
		igual(Personagem.avisos(PersonagensDB.MODELOS[id]).size(), 0, "baralho pronto dentro das regras: " + id)


func teste_alcance() -> void:
	var c := cena({}, {"arma": "arco_curto"}, 4)
	igual(c.inimigos_em(c.personagens[1], c.casas_arma(c.personagens[1])).size(), 1, "arco alcança 4")
	c.personagens[0].pos = Vector2i(2, 2)
	c.personagens[1].pos = Vector2i(4, 2)
	ok(c.inimigos_em(c.personagens[1], c.casas_arma(c.personagens[1])).is_empty(), "obstáculo bloqueia o tiro")
	c = cena()
	c.personagens[1].pos = Vector2i(2, 1)
	ok(atacar(c) != "", "espada não ataca na diagonal")


func teste_limite_de_copias() -> void:
	var base := ["vigor_forca", "vigor_forca", "vigor_forca", "vigor_forca", "vigor_forca", "vigor_forca"]
	igual(Personagem.excessos(base + ["combo", "correr", "correr", "correr"]).size(), 0, "1 habilidade e 3 truques iguais")
	igual(Personagem.excessos(base + ["combo", "combo"]).size(), 1, "habilidade repetida")
	igual(Personagem.excessos(base + ["correr", "correr", "correr", "correr"]).size(), 1, "4 truques iguais")
	ok(not Personagem.validar({"baralho": base + ["combo", "combo"]}).is_empty(), "excesso impede a partida")


func teste_mover_apos_carta() -> void:
	var c := cena({}, {}, 7)
	dar(c, 0, ["correr", "correr", "vigor_forca"])
	igual(carta(c, 0, "correr"), "", "joga Correr")
	igual([c.em_deslocar(), c.quem_decide()], [true, 0], "pode se mover em seguida")
	ok(carta(c, 0, "correr") != "", "antes de outra carta, decide o movimento")
	ok(atacar(c) != "", "não ataca no lugar do movimento")
	igual(c.executar({"acao": "mover", "p": 0, "casa": Vector2i(5, 0)}), "", "move 5 na mesma jogada")
	igual([c.personagens[0].pos, c.pilha.size(), c.prioridade], [Vector2i(5, 0), 0, 1], "depois a prioridade passa")
	c = cena({}, {}, 7)
	dar(c, 0, ["correr"])
	carta(c, 0, "correr")
	c.executar({"acao": "passar"})
	igual([c.prioridade, c.passes, c.personagens[0].movimento_disponivel(1)], [1, 0, 5], "desistir guarda o movimento")
	c = cena({}, {}, 5)
	dar(c, 0, ["correr"])
	carta(c, 0, "correr")
	c.executar({"acao": "mover", "p": 0, "casa": Vector2i(5, 0)})
	ok(c.em_engajar(), "o movimento da carta também engaja")
	c = cena({}, {}, 7)
	dar(c, 0, ["correr"])
	c.personagens[0].condicoes.enraizado = 1
	carta(c, 0, "correr")
	igual([c.pilha.size(), c.prioridade], [0, 1], "enraizado não ganha o movimento")


func teste_vigor_melhorado() -> void:
	var c := cena()
	c.personagens[0].reserva = {"F": 0, "D": 0, "I": 0}
	dar(c, 0, ["vigor_soldado_3_misto", "vigor_soldado_2_destreza"])
	ok(c.pode_pagar(c.personagens[0], {"F": 5, "D": 2, "I": 2}, true), "a mão conta os dois tipos")
	igual(carta(c, 0, "vigor_soldado_3_misto"), "", "joga a melhorada")
	igual(c.personagens[0].reserva, {"F": 3, "D": 0, "I": 2}, "gera dois tipos")
	igual(c.prioridade, 0, "não passa a prioridade")
	var totais := {1: 3, 2: 4, 3: 5}
	for id: String in VigorDB.CARTAS:
		var dados: Dictionary = VigorDB.CARTAS[id]
		if dados.has("grau"):
			igual(dados.gera.values().reduce(func(a: int, b: int) -> int: return a + b), totais[dados.grau], id)
	igual([VigorDB.espacos(1, 1), VigorDB.espacos(1, 5), VigorDB.espacos(2, 3), VigorDB.espacos(3, 4), VigorDB.espacos(3, 9)], [1, 2, 1, 0, 1], "espaços por nível")
	var cartas := ["vigor_soldado_1_puro", "vigor_soldado_1_puro", "vigor_forca", "vigor_forca"]
	igual(Personagem.avisos({"nivel": 2, "baralho": cartas}).size(), 0, "nível 2 leva duas")
	igual(Personagem.avisos({"nivel": 1, "baralho": cartas}).size(), 1, "nível 1 leva uma")
	igual(Estatisticas.calcular(cartas).pontos_por_mao, 10.0, "vigor gerado por mão")


func teste_minimo_de_vigor() -> void:
	var baralho := ["vigor_forca", "vigor_forca", "combo", "combo", "combo"]
	igual(Personagem.avisos({"nivel": 3, "baralho": baralho}).size(), 0, "2 de 5 cumpre os 40%")
	igual(Personagem.avisos({"nivel": 3, "baralho": baralho + ["combo"]}).size(), 1, "2 de 6 não cumpre")


func teste_clone() -> void:
	var c := cena({}, {"escudo": "escudo_metal"})
	dar(c, 0, ["transpassar", "evasao"])
	dar(c, 1, ["evasao"])
	atacar(c)
	var copia := c.clonar(1, 7)
	ok(copia.personagens[0].mao.is_empty(), "não revela a mão do adversário")
	igual(copia.personagens[1].mao.size(), 1, "mantém a própria mão")
	igual(carta(copia, 1, "evasao"), "", "responde na cópia")
	igual([copia.pilha.size(), copia.prioridade, copia.personagens[1].vida], [0, 1, 30], "ataque anulado na cópia")
	ok(c.em_janela() and c.personagens[1].mao.size() == 1, "original intacto")


func teste_ia_decisoes() -> void:
	var c := cena({"nome": "A"}, {})
	c.personagens[1].vida = 4
	igual(IA.criar(0, 1).decidir(c).acao, "atacar", "finaliza o inimigo")
	c = cena({}, {}, 5)
	var movimento := IA.criar(0, 1).decidir(c)
	igual(movimento.acao, "mover", "corpo a corpo se aproxima")
	c = cena({"arma": "martelo"}, {})
	dar(c, 1, ["evasao"])
	atacar(c)
	igual(IA.criar(1, 1).decidir(c).acao, "carta", "esquiva de golpe pesado")
	c = cena()
	dar(c, 0, ["fadiga"])
	c.personagens[1].pos = Vector2i(9, 9)
	c.personagens[0].mov_gasto = 3
	igual(IA.criar(0, 1).decidir(c).acao, "carta", "paga a Fadiga")


## Primeiro 8 partidas fixas contra jogadas aleatórias; depois, baralhos-base entre si
## até completar 12 segundos.
func partidas_ia(parte: int) -> void:
	var modelos := PersonagensDB.ARQUETIPOS.keys()
	var inicio := Time.get_ticks_msec()
	var contra_acaso := [0, 0]
	var placar := {}
	var turnos := 0
	var jogos := 0
	var pior := 0
	var decisoes := 0
	var tempo_ia := 0
	var n := parte
	while jogos < 8 or Time.get_ticks_msec() - inicio < 12000:
		var acaso := jogos < 8
		var a: Dictionary = PersonagensDB.MODELOS[PersonagensDB.id_modelo(modelos[n % modelos.size()], 1 + n % 5)].duplicate(true)
		var b: Dictionary = PersonagensDB.MODELOS[PersonagensDB.id_modelo(modelos[(n / modelos.size() + n) % modelos.size()], 1 + n % 5)].duplicate(true)
		a.time = 0
		b.time = 1
		var c := Combate.new()
		c.iniciar([a, b], "arena", n)
		var jogadores := [IA.criar(0, n), IA.criar(1, n + 1000)]
		var sorteio := RandomNumberGenerator.new()
		sorteio.seed = n
		for passo in 3000:
			if c.acabou or c.turno > 80:
				break
			var comando := {}
			if acaso and c.quem_decide() == 1:
				var lista := c.comandos_possiveis()
				comando = lista[sorteio.randi_range(0, lista.size() - 1)]
			else:
				var t0 := Time.get_ticks_msec()
				comando = jogadores[c.quem_decide()].decidir(c)
				var gasto := Time.get_ticks_msec() - t0
				pior = maxi(pior, gasto)
				tempo_ia += gasto
				decisoes += 1
			var erro := c.executar(comando)
			if erro != "":
				ok(false, "IA escolheu jogada inválida: %s %s" % [comando, erro])
				return
		if acaso:
			contra_acaso[0] += int(c.vencedor == 0)
			contra_acaso[1] += 1
			if c.vencedor != 0:
				print("Não venceu o acaso: %s x %s, semente %d, turno %d, vencedor %d, vida %d x %d" % [a.nome, b.nome, n, c.turno, c.vencedor, c.personagens[0].vida, c.personagens[1].vida])
		else:
			turnos += c.turno
			if a.classe != b.classe:
				var confronto: Array = placar.get_or_add("~ Mago contra Soldado", [0, 0])
				confronto[0] += int(c.vencedor >= 0 and c.vencedor < 2 and [a, b][c.vencedor].classe == "mago")
				confronto[1] += 1
			for lado: Array in [[a, 0], [b, 1]]:
				if a.nome != b.nome:
					var linha: Array = placar.get_or_add(lado[0].nome, [0, 0])
					linha[0] += int(c.vencedor == lado[1])
					linha[1] += 1
		jogos += 1
		n += 6
	print("IA contra acaso: %d de %d. Entre baralhos: %d partidas, %.1f turnos em média" % [contra_acaso[0], contra_acaso[1], jogos - contra_acaso[1], float(turnos) / maxi(1, jogos - contra_acaso[1])])
	print("Decisão da IA: média %d ms, pior %d ms" % [tempo_ia / maxi(1, decisoes), pior])
	print("PLACAR ", JSON.stringify(placar))
	ok(contra_acaso[0] >= 6, "IA vence o acaso")


## Partidas inteiras com jogadas aleatórias válidas, em todos os confrontos.
func partidas_aleatorias(lote: int) -> void:
	var terminadas := 0
	var turnos := 0
	var modelos := PersonagensDB.ARQUETIPOS.keys()
	var encontros := MonstrosDB.ENCONTROS.keys()
	for n in range(lote * 40, lote * 40 + 40):
		var a: Dictionary = PersonagensDB.MODELOS[PersonagensDB.id_modelo(modelos[n % modelos.size()], 1 + n % 5)].duplicate(true)
		var b: Dictionary = PersonagensDB.MODELOS[PersonagensDB.id_modelo(modelos[(n * 5 + 3) % modelos.size()], 1 + n % 5)].duplicate(true)
		a.time = 0
		b.time = 1
		# Metade das partidas usa todas as cartas, para exercitar cada efeito.
		if n >= 80:
			a.baralho = TruquesDB.CARTAS.keys() + HabilidadesDB.CARTAS.keys() + a.baralho
			b.baralho = TruquesDB.CARTAS.keys() + HabilidadesDB.CARTAS.keys() + b.baralho
		var configs: Array = [a, b]
		var mapa := "arena"
		# O lote 4 enfrenta os monstros. Metade deles leva todas as cartas de monstro.
		if lote == 4:
			var encontro: String = encontros[n % encontros.size()]
			configs = [a] + MonstrosDB.configs_de(MonstrosDB.ENCONTROS[encontro].monstros.map(func(m: String) -> String: return m + ["", ":elite", ":corrompido"][n % 3]))
			if n % 4 == 1:
				configs = [a] + MonstrosDB.configs_de([["alfa_anciao", "lobo:corrompido"], ["goblin_campeao", "goblin_xama:corrompido"], ["necromante", "esqueleto:corrompido"]][n % 3])
			mapa = MapasDB.ESTILOS.keys()[n % MapasDB.ESTILOS.size()]
			if n % 2 == 0:
				for i in range(1, configs.size()):
					configs[i].baralho += MonstrosDB.CARTAS.keys()
		# O lote 5 põe times de 2 ou 3 personagens contra monstros ou contra outro time.
		if lote == 5:
			var azuis := range(2 + n / 2 % 2).map(func(i: int) -> Dictionary: return PersonagensDB.MODELOS[PersonagensDB.id_modelo(modelos[(n + i * 4) % modelos.size()], 1 + n % 5)].duplicate(true).merged({"time": 0}))
			configs = azuis + (azuis.map(func(x: Dictionary) -> Dictionary: return x.merged({"time": 1}, true)) if n % 2 == 0 else MonstrosDB.configs(encontros[n % encontros.size()]))
			mapa = MapasDB.ESTILOS.keys()[n % MapasDB.ESTILOS.size()]
		var c := Combate.new()
		c.iniciar(configs, mapa, n)
		var sorteio := RandomNumberGenerator.new()
		sorteio.seed = n
		var tamanhos := configs.map(func(x: Dictionary) -> int: return x.baralho.size() + (MonstrosDB.FICHAS[x.monstro].get("inatas", []).size() if x.get("monstro", "") != "" else 0))
		for passo in 4000:
			if c.acabou:
				break
			var comandos := c.comandos_possiveis()
			var outros := comandos.filter(func(x: Dictionary) -> bool: return not x.acao in ["mover", "passar"])
			if not outros.is_empty() and sorteio.randf() < 0.7:
				comandos.assign(outros)
			var comando: Dictionary = comandos[sorteio.randi_range(0, comandos.size() - 1)]
			var erro := c.executar(comando)
			if erro != "":
				ok(false, "comando listado foi recusado: %s %s" % [comando, erro])
				return
			for p in c.personagens:
				if p.indice >= tamanhos.size():
					tamanhos.append(MonstrosDB.baralho(p.monstro).size())
				var cartas := p.mao + p.baralho + p.descarte + p.melhorias + p.gastas
				for t in c.pilha:
					if t.t == "carta" and t.p == p and Cartas.obter(t.id).subtipo == "melhoria":
						cartas.append(t.id)
				if cartas.size() - cartas.count("fadiga") != tamanhos[p.indice]:
					ok(false, "carta perdida ou duplicada após %s" % comando)
					return
				if p.reserva.values().min() < 0 or p.vida > p.vida_max or not c.mapa.livre(p.pos):
					ok(false, "estado inválido após %s" % comando)
					return
		terminadas += int(c.acabou)
		turnos += c.turno
	print("Partidas aleatórias: %d de 40 terminaram, média de %.1f turnos" % [terminadas, turnos / 40.0])
	ok(terminadas > 34, "partidas aleatórias terminam")
