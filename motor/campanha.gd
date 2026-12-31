class_name Campanha
extends RefCounted
## Estado e regras da campanha: guilda, dinheiro, dias, calabouços e a expedição em curso.
## As ações devolvem o motivo da recusa, ou "" quando dão certo.

static var pasta := "user://campanhas"
static var antiga := "user://campanha.json"
const VERSAO := 1
const CAMPOS: Array[String] = ["nome", "dia", "ouro", "herois", "candidatos", "deposito", "calaboucos", "expedicao", "proximo_id", "selados", "maior_selado", "folha"]
## Campos que as primeiras campanhas guardadas não tinham.
const OPCIONAIS: Array[String] = ["nome", "folha"]

var rng := RandomNumberGenerator.new()
## Onde esta campanha é guardada, dentro da pasta. Escolhido na primeira vez.
var arquivo := ""
var nome := "Campanha"
var dia := 1
var ouro := CampanhaDB.OURO_INICIAL
## {id, nome, estilo, classe, nivel, baralho, habilidades, arma, armadura, escudo, vida, fadigas, caido, ocupado, preco, salario, atraso}
## habilidades: o arsenal, com habilidades e truques aprendidos.
## salario: valor já combinado para o próximo pagamento. atraso: o que ficou sem pagar.
## fadigas: cartas de Fadiga no baralho, só durante a expedição.
## ocupado: {} ou {tipo: "cura" | "nivel" | "carta" | "vigor", dias, carta}
var herois: Array = []
var candidatos: Array = []
## Itens e equipamentos guardados na cidade: id -> quantidade.
var deposito := {}
## {id, tipo, nome, lugar}
var calaboucos: Array = []
## {} na cidade. Senão {calabouco, tipo, nome, lugar, grupo, mochila, fase, passou, andar, andares, combate, ultimo}
## fase: "ida", "dentro" ou "volta". combate: {} ou {tipo, inimigos, mapa, sala}.
## passou: os ladrões desta viagem já foram vencidos.
var expedicao := {}
var proximo_id := 1
var selados := 0
var maior_selado := 0
## Último pagamento, até o jogador ler: {} ou {dia, pagos, devem, sairam}. pagos e devem: [[nome, valor], ...].
var folha := {}


static func nova(semente := -1) -> Campanha:
	var c := Campanha.new()
	if semente >= 0:
		c.rng.seed = semente
	else:
		c.rng.randomize()
	c._renovar_candidatos()
	for i in CampanhaDB.ABERTOS_INICIAIS:
		c._abrir_calabouco(1 if i < 2 else 2)
	return c


# --- Arquivos ---

## Todas as campanhas guardadas, da mais recente para a mais antiga:
## {arquivo, nome, dia, ouro, herois, selados, viajando, falida, quando} ou {arquivo, ilegivel, quando}.
static func guardadas() -> Array:
	_trazer_antiga()
	var lista: Array = []
	for nome_arquivo in DirAccess.get_files_at(pasta):
		if nome_arquivo.get_extension() != "json":
			continue
		var d := _ler(nome_arquivo)
		var quando := FileAccess.get_modified_time(pasta.path_join(nome_arquivo))
		if d.is_empty():
			lista.append({"arquivo": nome_arquivo, "ilegivel": true, "quando": quando})
		else:
			lista.append({"arquivo": nome_arquivo, "nome": d.get("nome", "Campanha"), "dia": d.dia, "ouro": d.ouro, "herois": d.herois.size(),
				"selados": d.selados, "viajando": not d.expedicao.is_empty(), "falida": _de(d).faliu(), "quando": quando})
	lista.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.quando > y.quando if x.quando != y.quando else x.arquivo > y.arquivo)
	return lista


## Antes havia uma campanha só, fora da pasta. Ela vira a primeira da lista.
static func _trazer_antiga() -> void:
	DirAccess.make_dir_recursive_absolute(pasta)
	if FileAccess.file_exists(antiga):
		DirAccess.rename_absolute(antiga, pasta.path_join(_arquivo_livre()))


static func _arquivo_livre() -> String:
	var n := 1
	while FileAccess.file_exists(pasta.path_join("campanha_%d.json" % n)):
		n += 1
	return "campanha_%d.json" % n


## Conteúdo do arquivo, ou vazio se não puder ser lido.
static func _ler(nome_arquivo: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(pasta.path_join(nome_arquivo))) != OK or not json.data is Dictionary:
		return {}
	var d: Dictionary = _inteiros(json.data)
	if d.get("versao", 0) != VERSAO or CAMPOS.any(func(campo: String) -> bool: return not campo in OPCIONAIS and not d.has(campo)):
		return {}
	return d


static func carregar(nome_arquivo: String) -> Campanha:
	var d := _ler(nome_arquivo)
	if d.is_empty():
		return null
	var c := _de(d)
	c.arquivo = nome_arquivo
	return c


static func _de(d: Dictionary) -> Campanha:
	var c := Campanha.new()
	c.rng.randomize()
	for campo in CAMPOS:
		c.set(campo, d.get(campo, c.get(campo)))
	# Campanhas guardadas antes de a Fadiga durar a expedição.
	for h: Dictionary in c.herois + c.candidatos:
		h.get_or_add("fadigas", 0)
		# E antes dos salários, quando todo truque era livre: ficam os que estão no baralho.
		if not h.has("salario"):
			for id: String in h.baralho:
				if Cartas.obter(id).tipo == "truque" and not id in h.habilidades:
					h.habilidades.append(id)
			h.atraso = 0
			h.salario = c.salario_proporcional(h)
	return c


static func apagar(nome_arquivo: String) -> bool:
	return DirAccess.remove_absolute(pasta.path_join(nome_arquivo)) == OK


## O JSON devolve todo número como decimal; aqui só há inteiros.
static func _inteiros(v: Variant) -> Variant:
	if v is float:
		return int(v)
	if v is Array:
		return v.map(_inteiros)
	if v is Dictionary:
		var d := {}
		for chave: String in v:
			d[chave] = _inteiros(v[chave])
		return d
	return v


func salvar() -> bool:
	DirAccess.make_dir_recursive_absolute(pasta)
	if arquivo == "":
		arquivo = _arquivo_livre()
	var saida := FileAccess.open(pasta.path_join(arquivo), FileAccess.WRITE)
	if saida == null:
		return false
	var d := {"versao": VERSAO}
	for campo in CAMPOS:
		d[campo] = get(campo)
	saida.store_string(JSON.stringify(d, "\t"))
	return true


# --- Consultas ---

func heroi(id: int) -> Dictionary:
	for h: Dictionary in herois:
		if h.id == id:
			return h
	return {}


func calabouco(id: int) -> Dictionary:
	for c: Dictionary in calaboucos:
		if c.id == id:
			return c
	return {}


func pronto(h: Dictionary) -> bool:
	return not h.caido and h.ocupado.is_empty() and h.atraso == 0 and not em_expedicao(h)


func em_expedicao(h: Dictionary) -> bool:
	return not expedicao.is_empty() and h.id in expedicao.grupo


func situacao(h: Dictionary) -> String:
	if em_expedicao(h):
		return "Caiu na expedição" if h.caido else "Em expedição"
	if not h.ocupado.is_empty():
		var quanto := "1 dia" if h.ocupado.dias == 1 else "%d dias" % h.ocupado.dias
		match h.ocupado.tipo:
			"cura": return "Na enfermaria (%s)" % quanto
			"nivel": return "Treinando (%s)" % quanto
			"vigor": return "Treinando vigor (%s)" % quanto
			"carta": return "Aprendendo %s (%s)" % [Cartas.nome(h.ocupado.carta), quanto]
	return "Fora de combate" if h.caido else "Parado: espera o salário" if h.atraso > 0 else "À disposição"


func custo_cura(h: Dictionary) -> int:
	return CampanhaDB.CURA * h.nivel


func multa(h: Dictionary) -> int:
	return ceili(h.preco * CampanhaDB.MULTA)


## A multa e o que se deve ao aventureiro.
func custo_dispensa(h: Dictionary) -> int:
	return multa(h) + h.atraso


## Quanto vale uma semana do aventureiro hoje, pelo nível e pelo arsenal.
static func salario_de(h: Dictionary) -> int:
	var total: int = CampanhaDB.SALARIO[h.nivel - 1]
	for id: String in h.habilidades:
		var carta := Cartas.obter(id)
		total += CampanhaDB.SALARIO_TRUQUE if carta.tipo == "truque" else CampanhaDB.SALARIO_HABILIDADE * carta.nivel
	return total


func dias_ate_pagamento() -> int:
	return CampanhaDB.DIAS_SALARIO - (dia - 1) % CampanhaDB.DIAS_SALARIO


## Quem chega no meio da semana recebe só pelos dias que faltam.
func salario_proporcional(h: Dictionary) -> int:
	return ceili(salario_de(h) * float(dias_ate_pagamento()) / CampanhaDB.DIAS_SALARIO)


## Tudo o que será cobrado no próximo pagamento.
func total_salarios() -> int:
	var total := 0
	for h: Dictionary in herois:
		total += h.salario + h.atraso
	return total


func custo_treino(h: Dictionary) -> int:
	return CampanhaDB.TREINO * h.nivel


static func custo_licao(carta: String) -> int:
	var ficha := Cartas.obter(carta)
	return CampanhaDB.LICAO_TRUQUE if ficha.tipo == "truque" else CampanhaDB.LICAO_BASE + CampanhaDB.LICAO * ficha.nivel


## O que o aventureiro ainda pode aprender: habilidades da classe, até o nível dele, e truques.
func licoes(h: Dictionary) -> Array:
	return HabilidadesDB.CARTAS.keys().filter(func(id: String) -> bool:
		var carta: Dictionary = HabilidadesDB.CARTAS[id]
		return carta.classe == h.classe and carta.nivel <= h.nivel and not id in h.habilidades) + TruquesDB.CARTAS.keys().filter(func(id: String) -> bool: return not id in h.habilidades)


static func vigores_de(baralho: Array) -> Array:
	return baralho.filter(func(id: String) -> bool: return Cartas.obter(id).tipo == "vigor")


## Preço de trocar as cartas de vigor do baralho por estas.
static func custo_vigor(h: Dictionary, novas: Array) -> int:
	var atuais := vigores_de(h.baralho)
	var postas := 0
	var tiradas := 0
	var melhorias := 0
	var total := 0
	for id: String in VigorDB.CARTAS:
		var grau: int = VigorDB.CARTAS[id].get("grau", 0)
		var mudou := novas.count(id) - atuais.count(id)
		if grau == 0:
			postas += maxi(0, mudou)
			tiradas += maxi(0, -mudou)
		else:
			melhorias += maxi(0, mudou)
			total += maxi(0, mudou) * grau * CampanhaDB.VIGOR_MELHORIA
	return total + CampanhaDB.VIGOR_COMUM * (postas + maxi(0, tiradas - melhorias))


static func valor_de(itens: Dictionary) -> int:
	var total := 0
	for id: String in itens:
		total += CampanhaDB.valor(id) * itens[id]
	return total


## Todo o ouro que dá para juntar na cidade: vende o depósito, as armaduras, os escudos e as armas que têm troca mais barata.
func fundos() -> int:
	var total := ouro + valor_de(deposito)
	var armas: Array = []
	for h: Dictionary in herois:
		if em_expedicao(h):
			continue
		for espaco: String in ["armadura", "escudo"]:
			if h[espaco] != "":
				total += CampanhaDB.valor(h[espaco])
		armas.append(CampanhaDB.valor(h.arma))
	# Trocar de arma custa deixar de vender uma do depósito, ou comprar a mais barata.
	var trocas: Array = []
	for id: String in deposito:
		if CampanhaDB.espaco(id) == "arma":
			for i in deposito[id]:
				trocas.append(CampanhaDB.valor(id))
	var nova_arma: int = CampanhaDB.PRECOS.keys().filter(func(id: String) -> bool: return CampanhaDB.espaco(id) == "arma").map(func(id: String) -> int: return CampanhaDB.PRECOS[id]).min()
	trocas.sort()
	armas.sort()
	armas.reverse()
	for valor: int in armas:
		var custo: int = nova_arma
		if not trocas.is_empty() and trocas[0] < nova_arma:
			custo = trocas.pop_front()
		elif total < nova_arma:
			break
		total += maxi(0, valor - custo)
	return total


## O jeito mais barato de ter alguém pronto para partir: {custo, tipo, nome}.
## tipo: "" se já há quem possa, "heroi" para curar ou pagar o atraso, "contrato" para contratar.
func saida_mais_barata() -> Dictionary:
	if not expedicao.is_empty():
		return {"custo": 0, "tipo": "", "nome": ""}
	var melhor := {"custo": _contrato_minimo(), "tipo": "contrato", "nome": ""}
	for c: Dictionary in candidatos:
		if c.preco < melhor.custo:
			melhor = {"custo": c.preco, "tipo": "contrato", "nome": c.nome}
	if herois.size() >= CampanhaDB.HEROIS_MAXIMO:
		# Quem tem salário atrasado acaba saindo sozinho.
		melhor.custo += herois.map(func(h: Dictionary) -> int: return 0 if h.atraso > 0 else custo_dispensa(h)).min()
	for h: Dictionary in herois:
		var custo: int = h.atraso + (custo_cura(h) if h.caido and h.ocupado.is_empty() else 0)
		if custo == 0:
			return {"custo": 0, "tipo": "", "nome": h.nome}
		if custo < melhor.custo:
			melhor = {"custo": custo, "tipo": "heroi", "nome": h.nome}
	return melhor


## Preço do aventureiro mais barato que ainda pode aparecer na guilda.
static func _contrato_minimo() -> int:
	var menor := 0
	for estilo: String in PersonagensDB.ARQUETIPOS:
		var preco := _preco_contrato(PersonagensDB.MODELOS[PersonagensDB.id_modelo(estilo, 1)])
		menor = preco if menor == 0 else mini(menor, preco)
	return menor


static func _preco_contrato(modelo: Dictionary) -> int:
	var equipamento := 0
	for espaco: String in CorposDB.ESPACOS:
		if modelo[espaco] != "":
			equipamento += CampanhaDB.PRECOS[modelo[espaco]]
	return CampanhaDB.CONTRATO[modelo.nivel - 1] + ceili(equipamento * CampanhaDB.PARTE_EQUIPAMENTO)


## Fim de jogo: ninguém pode partir, e nem vendendo tudo dá para curar, pagar o atraso ou contratar alguém.
func faliu() -> bool:
	var saida := saida_mais_barata()
	return saida.custo > 0 and fundos() < saida.custo


# --- Tempo ---

func passar_dia() -> void:
	dia += 1
	for h: Dictionary in herois:
		if h.ocupado.is_empty():
			continue
		h.ocupado.dias -= 1
		if h.ocupado.dias > 0:
			continue
		match h.ocupado.tipo:
			"cura":
				h.caido = false
				h.vida = Balanceamento.VIDA
			"nivel":
				h.nivel += 1
			"carta":
				h.habilidades.append(h.ocupado.carta)
		h.ocupado = {}
	if (dia - 1) % CampanhaDB.DIAS_GUILDA == 0:
		_renovar_candidatos()
	if calaboucos.is_empty() or calaboucos.size() < CampanhaDB.ABERTOS_MAXIMO and rng.randf() < CampanhaDB.CHANCE_NOVO:
		_abrir_calabouco()
	if (dia - 1) % CampanhaDB.DIAS_SALARIO == 0:
		_pagar_salarios()


## Paga o valor combinado e só depois combina o próximo, pelo nível e arsenal de hoje.
## Quem não recebe fica parado; quem não recebe de novo vai embora, com o que está usando.
func _pagar_salarios() -> void:
	if herois.is_empty():
		return
	folha = {"dia": dia, "pagos": [], "devem": [], "sairam": []}
	for h: Dictionary in herois.duplicate():
		var devido: int = h.salario + h.atraso
		if _pagar(devido):
			h.atraso = 0
			folha.pagos.append([h.nome, devido])
		elif h.atraso > 0 and not em_expedicao(h):
			herois.erase(h)
			folha.sairam.append(h.nome)
		else:
			h.atraso = devido
			folha.devem.append([h.nome, devido])
		h.salario = salario_de(h)


func pagar_atraso(id: int) -> String:
	var h := heroi(id)
	if h.is_empty() or h.atraso == 0:
		return "Este aventureiro está em dia."
	if not _pagar(h.atraso):
		return "Falta ouro."
	h.atraso = 0
	return ""


# --- Guilda ---

func _renovar_candidatos() -> void:
	candidatos.clear()
	for i in CampanhaDB.CANDIDATOS:
		# Sempre há alguém barato: sem isso, uma derrota poderia acabar com a campanha.
		var teto := clampi(maior_selado + 1, 1, CampanhaDB.NIVEL_MAXIMO)
		candidatos.append(_criar_candidato(1 if i < 2 else rng.randi_range(1, teto), ["soldado", "mago"][i] if i < 2 else ""))


func _criar_candidato(nivel: int, classe := "") -> Dictionary:
	var estilos := PersonagensDB.ARQUETIPOS.keys().filter(func(id: String) -> bool: return classe == "" or PersonagensDB.ARQUETIPOS[id].classe == classe)
	var modelo: Dictionary = PersonagensDB.MODELOS[PersonagensDB.id_modelo(estilos[rng.randi_range(0, estilos.size() - 1)], nivel)]
	var usados := (herois + candidatos).map(func(h: Dictionary) -> String: return h.nome)
	var livres := CampanhaDB.NOMES.filter(func(n: String) -> bool: return not n in usados)
	var h := {"id": proximo_id, "nome": livres[rng.randi_range(0, livres.size() - 1)], "estilo": modelo.nome, "classe": modelo.classe, "nivel": nivel,
		"baralho": modelo.baralho.duplicate(), "arma": modelo.arma, "armadura": modelo.armadura, "escudo": modelo.escudo,
		"habilidades": modelo.baralho.filter(func(id: String) -> bool: return Cartas.obter(id).tipo != "vigor"),
		"salario": 0, "atraso": 0,
		"vida": Balanceamento.VIDA, "fadigas": 0, "caido": false, "ocupado": {}, "preco": _preco_contrato(modelo)}
	proximo_id += 1
	return h


func contratar(id: int) -> String:
	for c: Dictionary in candidatos:
		if c.id == id:
			if herois.size() >= CampanhaDB.HEROIS_MAXIMO:
				return "Sua equipe já tem %d aventureiros." % CampanhaDB.HEROIS_MAXIMO
			if not _pagar(c.preco):
				return "Falta ouro."
			candidatos.erase(c)
			c.salario = salario_proporcional(c)
			herois.append(c)
			return ""
	return "Este aventureiro não está mais disponível."


func dispensar(id: int) -> String:
	var h := heroi(id)
	if h.is_empty() or em_expedicao(h):
		return "Este aventureiro não pode ser dispensado agora."
	if not _pagar(custo_dispensa(h)):
		return "Falta ouro para a dispensa."
	herois.erase(h)
	return ""


func _pagar(valor: int) -> bool:
	if ouro < valor:
		return false
	ouro -= valor
	return true


# --- Enfermaria e treino ---

func _ocupar(h: Dictionary, tipo: String, dias: int, custo: int, carta := "") -> String:
	if not _pagar(custo):
		return "Falta ouro."
	h.ocupado = {"tipo": tipo, "dias": dias, "carta": carta}
	return ""


func curar(id: int) -> String:
	var h := heroi(id)
	if h.is_empty() or not h.caido or not h.ocupado.is_empty() or em_expedicao(h):
		return "Este aventureiro não precisa de cuidados."
	return _ocupar(h, "cura", CampanhaDB.DIAS_CURA, custo_cura(h))


func treinar(id: int) -> String:
	var h := heroi(id)
	if h.is_empty() or not pronto(h):
		return "Este aventureiro não está à disposição."
	if h.nivel >= CampanhaDB.NIVEL_MAXIMO:
		return "Já está no nível máximo."
	return _ocupar(h, "nivel", CampanhaDB.DIAS_TREINO, custo_treino(h))


func aprender(id: int, carta: String) -> String:
	var h := heroi(id)
	if h.is_empty() or not pronto(h):
		return "Este aventureiro não está à disposição."
	if not carta in licoes(h):
		return "Esta carta não pode ser aprendida agora."
	return _ocupar(h, "carta", CampanhaDB.DIAS_LICAO, custo_licao(carta), carta)


## Troca as cartas de vigor do baralho. O treino toma o dia, mas o baralho já fica pronto.
func treinar_vigor(id: int, novas: Array) -> String:
	var h := heroi(id)
	if h.is_empty() or not pronto(h):
		return "Este aventureiro não está à disposição."
	if novas.any(func(carta: String) -> bool: return not VigorDB.CARTAS.has(carta)):
		return "Aqui só se treina vigor."
	if _mesmas(novas, vigores_de(h.baralho)):
		return "Nada mudou."
	var baralho: Array = novas + h.baralho.filter(func(carta: String) -> bool: return Cartas.obter(carta).tipo != "vigor")
	var recusas := recusas_baralho(h, baralho)
	if not recusas.is_empty():
		return recusas[0]
	var erro := _ocupar(h, "vigor", CampanhaDB.DIAS_VIGOR, custo_vigor(h, novas))
	if erro == "":
		h.baralho = baralho
	return erro


static func _mesmas(a: Array, b: Array) -> bool:
	var x := a.duplicate()
	var y := b.duplicate()
	x.sort()
	y.sort()
	return x == y


# --- Mercado e equipamento ---

static func somar(itens: Dictionary, id: String, quanto: int) -> void:
	itens[id] = itens.get(id, 0) + quanto
	if itens[id] <= 0:
		itens.erase(id)


func comprar(id: String) -> String:
	if not CampanhaDB.PRECOS.has(id):
		return "O mercado não vende isto."
	if not _pagar(CampanhaDB.PRECOS[id]):
		return "Falta ouro."
	somar(deposito, id, 1)
	return ""


func vender(id: String, quantos := 1) -> String:
	if quantos < 1 or deposito.get(id, 0) < quantos:
		return "Você não tem isto para vender."
	somar(deposito, id, -quantos)
	ouro += CampanhaDB.valor(id) * quantos
	return ""


## Põe no aventureiro um item do depósito, e guarda o que ele usava. "" só retira.
func equipar(id: int, espaco: String, item: String) -> String:
	var h := heroi(id)
	if h.is_empty() or em_expedicao(h):
		return "Este aventureiro está fora da cidade."
	if h[espaco] == item:
		return ""
	if item == "":
		if espaco == "arma":
			return "Ninguém fica desarmado: escolha outra arma."
	elif deposito.get(item, 0) < 1 or CampanhaDB.espaco(item) != espaco:
		return "Este item não está no depósito."
	if espaco == "escudo" and item != "" and CorposDB.ARMAS[h.arma].maos == 2:
		return "%s usa as duas mãos: não cabe um escudo." % CorposDB.ARMAS[h.arma].nome
	if h[espaco] != "":
		somar(deposito, h[espaco], 1)
	if item != "":
		somar(deposito, item, -1)
	h[espaco] = item
	if espaco == "arma" and CorposDB.ARMAS[item].maos == 2 and h.escudo != "":
		somar(deposito, h.escudo, 1)
		h.escudo = ""
	return ""


## Problemas de um baralho para este aventureiro. Na campanha, todos os limites são obrigatórios.
static func recusas_baralho(h: Dictionary, baralho: Array) -> PackedStringArray:
	var lista := Personagem.validar({"baralho": baralho, "arma": h.arma, "escudo": h.escudo})
	lista.append_array(Personagem.avisos({"nivel": h.nivel, "baralho": baralho}))
	for id: String in baralho:
		var carta := Cartas.obter(id)
		if carta.get("tipo", "") in ["habilidade", "truque"] and not id in h.habilidades:
			lista.append("%s: ainda não aprendeu esta carta." % carta.nome)
		elif carta.get("classe", h.classe) != h.classe:
			lista.append("%s é de outra classe." % carta.nome)
	return lista


func montar(id: int, baralho: Array) -> String:
	var h := heroi(id)
	if h.is_empty() or em_expedicao(h):
		return "Este aventureiro está fora da cidade."
	var recusas := recusas_baralho(h, baralho)
	if not recusas.is_empty():
		return recusas[0]
	if not _mesmas(vigores_de(baralho), vigores_de(h.baralho)):
		return "O vigor só muda no Centro de Treinamento."
	h.baralho = baralho.duplicate()
	return ""


# --- Calabouços ---

## nivel 0: sorteia, até um acima do maior já selado. Sempre deixa um de nível 1 aberto.
func _abrir_calabouco(nivel := 0) -> void:
	var usados := calaboucos.map(func(c: Dictionary) -> int: return c.lugar)
	var livres := range(CampanhaDB.LUGARES.size()).filter(func(i: int) -> bool: return not i in usados)
	if livres.is_empty():
		return
	if nivel == 0:
		var tem_facil := calaboucos.any(func(c: Dictionary) -> bool: return CampanhaDB.CALABOUCOS[c.tipo].nivel == 1)
		nivel = rng.randi_range(1, clampi(maior_selado + 1, 2, CampanhaDB.CALABOUCOS.size())) if tem_facil else 1
	var tipo := CampanhaDB.de_nivel(nivel)
	var nomes: Array = CampanhaDB.CALABOUCOS[tipo].nomes
	var em_uso := calaboucos.map(func(c: Dictionary) -> String: return c.nome)
	# Nem o nome do que acabou de ser selado, para não parecer que ele reabriu.
	em_uso.append(expedicao.get("nome", ""))
	var restam := nomes.filter(func(n: String) -> bool: return not n in em_uso)
	var escolhido: String = nomes[0] if restam.is_empty() else restam[rng.randi_range(0, restam.size() - 1)]
	calaboucos.append({"id": proximo_id, "tipo": tipo, "nome": escolhido, "lugar": livres[rng.randi_range(0, livres.size() - 1)]})
	proximo_id += 1


func _criar_andares(tipo: String) -> Array:
	var ficha: Dictionary = CampanhaDB.CALABOUCOS[tipo]
	var andares: Array = []
	for a in ficha.andares - 1:
		var tipos: Array = ["escada"]
		for i in CampanhaDB.ENCONTROS_MINIMO:
			tipos.append("encontro")
		while tipos.size() < CampanhaDB.SALAS_POR_ANDAR:
			tipos.append(_sortear_sala())
		# Embaralha com o sorteio da campanha, para a semente valer.
		for i in range(tipos.size() - 1, 0, -1):
			var k := rng.randi_range(0, i)
			var troca: String = tipos[i]
			tipos[i] = tipos[k]
			tipos[k] = troca
		andares.append(tipos.map(func(t: String) -> Dictionary: return {"tipo": t, "aberta": false}))
	andares.append([{"tipo": "chefe", "aberta": false}])
	return andares


func _sortear_sala() -> String:
	var n := rng.randi_range(1, CampanhaDB.SALAS.values().reduce(func(a: int, b: int) -> int: return a + b))
	for tipo: String in CampanhaDB.SALAS:
		n -= CampanhaDB.SALAS[tipo]
		if n <= 0:
			return tipo
	return "encontro"


# --- Expedição ---

func partir(id_calabouco: int, grupo: Array) -> String:
	if not expedicao.is_empty():
		return "Já há uma expedição em curso."
	var c := calabouco(id_calabouco)
	if c.is_empty():
		return "Este calabouço não está mais aberto."
	if grupo.is_empty() or grupo.size() > Balanceamento.TIME_MAXIMO:
		return "Leve de 1 a %d aventureiros." % Balanceamento.TIME_MAXIMO
	for id: int in grupo:
		var h := heroi(id)
		if h.is_empty() or not pronto(h):
			return "%s não está à disposição." % h.get("nome", "O aventureiro")
		var recusas := recusas_baralho(h, h.baralho)
		if not recusas.is_empty():
			return "%s: %s" % [h.nome, recusas[0]]
	for id: int in grupo:
		heroi(id).vida = Balanceamento.VIDA
	expedicao = {"calabouco": id_calabouco, "tipo": c.tipo, "nome": c.nome, "lugar": c.lugar, "passou": false, "grupo": grupo.duplicate(), "mochila": {}, "fase": "ida", "andar": 0,
		"andares": _criar_andares(c.tipo), "combate": {}}
	passar_dia()
	_sortear_ladroes(CampanhaDB.CHANCE_LADROES_IDA)
	return ""


func de_pe() -> Array:
	return expedicao.grupo.map(heroi).filter(func(h: Dictionary) -> bool: return not h.caido)


func _sortear_ladroes(chance: float) -> void:
	if rng.randf() >= chance:
		return
	var bando := bando_de_ladroes()
	var inimigos: Array = []
	for i in bando.quantos:
		inimigos.append(CampanhaDB.LADROES[(i + rng.randi_range(0, 2)) % CampanhaDB.LADROES.size()])
	expedicao.combate = {"tipo": "ladroes", "inimigos": inimigos, "nivel": bando.nivel, "mapa": _sortear_campo(CampanhaDB.CAMPOS_ESTRADA)}


## Nível médio de quem está de pé, arredondado para baixo.
func nivel_do_grupo() -> int:
	var niveis := de_pe().map(func(h: Dictionary) -> int: return h.nivel)
	return 1 if niveis.is_empty() else floori(float(niveis.reduce(func(a: int, b: int) -> int: return a + b)) / niveis.size())


## Quanto a mochila chama atenção: 0 leve, 1 boa, 2 rica.
func cobica() -> int:
	var valor := valor_de(expedicao.mochila)
	var nivel := nivel_do_grupo()
	return 2 if valor >= CampanhaDB.CARGA_RICA * nivel else 1 if valor >= CampanhaDB.CARGA_BOA * nivel else 0


## Os ladrões que este grupo atrai, pelo nível, pelo tamanho e pela mochila: {quantos, nivel}.
func bando_de_ladroes() -> Dictionary:
	var grupo := maxi(1, de_pe().size())
	var cobicado := cobica()
	return {"quantos": grupo if cobicado > 0 else maxi(1, grupo - 1), "nivel": nivel_do_grupo() - (0 if cobicado == 2 else 1)}


## Termina a viagem quando não há ladrões no caminho: entra no calabouço ou chega à cidade.
func chegar() -> String:
	if expedicao.is_empty() or not expedicao.combate.is_empty() or expedicao.fase == "dentro":
		return "Não dá para seguir agora."
	if expedicao.fase == "ida":
		expedicao.fase = "dentro"
	else:
		_encerrar()
	return ""


## Evita a luta contra os ladrões: na ida, volta para a cidade; na volta, entrega a mochila.
func ceder() -> String:
	if expedicao.is_empty() or expedicao.combate.get("tipo", "") != "ladroes":
		return "Não há ladrões aqui."
	expedicao.mochila = {}
	_encerrar()
	return ""


func salas() -> Array:
	return expedicao.andares[expedicao.andar]


func pode_agir_no_andar() -> bool:
	return not expedicao.is_empty() and expedicao.fase == "dentro" and expedicao.combate.is_empty()


func pode_descer() -> bool:
	return pode_agir_no_andar() and expedicao.andar < expedicao.andares.size() - 1 and _escada_achada()


## Andares de campanhas antigas não têm escada: neles, basta uma sala explorada.
func _escada_achada() -> bool:
	var tem := salas().any(func(s: Dictionary) -> bool: return s.tipo == "escada")
	return salas().any(func(s: Dictionary) -> bool: return s.aberta and (not tem or s.tipo == "escada"))


func descer() -> String:
	if not pode_descer():
		return "Encontre a escada antes de descer."
	expedicao.andar += 1
	return ""


## Entra em uma sala fechada. Devolve o que aconteceu: {erro} ou {tipo, itens, curas}.
## curas: nome -> [vida recuperada, Fadigas removidas].
func revelar(i: int) -> Dictionary:
	if not pode_agir_no_andar() or i < 0 or i >= salas().size() or salas()[i].aberta:
		return {"erro": "Esta sala já foi explorada."}
	var sala: Dictionary = salas()[i]
	var ficha: Dictionary = CampanhaDB.CALABOUCOS[expedicao.tipo]
	sala.aberta = true
	var r := {"erro": "", "tipo": sala.tipo, "itens": {}, "curas": {}}
	match sala.tipo:
		"tesouro":
			for n in rng.randi_range(CampanhaDB.TESOUROS[0], CampanhaDB.TESOUROS[1]):
				somar(r.itens, ficha.tesouros[rng.randi_range(0, ficha.tesouros.size() - 1)], 1)
			_guardar(r.itens)
			sala.itens = r.itens
		"descanso":
			for h: Dictionary in de_pe():
				var antes: int = h.vida
				h.vida = mini(Balanceamento.VIDA, h.vida + CampanhaDB.DESCANSO)
				var tiradas := mini(h.fadigas, CampanhaDB.DESCANSO_FADIGA)
				h.fadigas -= tiradas
				r.curas[h.nome] = [h.vida - antes, tiradas]
		"encontro":
			expedicao.combate = {"tipo": "encontro", "inimigos": _sortear_grupo(ficha), "mapa": _sortear_campo(ficha.campos), "sala": i}
		"chefe":
			expedicao.combate = {"tipo": "chefe", "inimigos": ficha.chefe.duplicate(true), "mapa": ficha.campos[0], "sala": i}
	return r


func _sortear_campo(campos: Array) -> String:
	return campos[rng.randi_range(0, campos.size() - 1)]


## Os monstros de um encontro, pelo andar. Nunca o mesmo grupo duas vezes seguidas.
func _sortear_grupo(ficha: Dictionary) -> Array:
	var opcoes: Array = ficha.grupos[mini(expedicao.andar, ficha.grupos.size() - 1)]
	var novas := opcoes.filter(func(g: Array) -> bool: return g != expedicao.get("ultimo", []))
	if not novas.is_empty():
		opcoes = novas
	var grupo: Array = opcoes[rng.randi_range(0, opcoes.size() - 1)]
	expedicao.ultimo = grupo.duplicate()
	var inimigos := grupo.map(func(id: String) -> Dictionary: return {"id": id})
	var fundo := float(expedicao.andar) / maxi(1, ficha.grupos.size() - 1)
	if rng.randf() < lerpf(CampanhaDB.CHANCE_VARIANTE[0], CampanhaDB.CHANCE_VARIANTE[1], minf(1.0, fundo)):
		var versoes := MonstrosDB.VARIANTES.keys()
		inimigos[rng.randi_range(0, inimigos.size() - 1)].variante = versoes[rng.randi_range(0, versoes.size() - 1)]
	return inimigos


## Monstro do encontro no formato de MonstrosDB: "lobo" ou "lobo:elite".
static func referencia(m: Dictionary) -> String:
	return m.id + (":" + m.variante if m.get("variante", "") != "" else "")


func _guardar(itens: Dictionary) -> void:
	for id: String in itens:
		somar(expedicao.mochila, id, itens[id])


## Configurações para o combate pendente, com os heróis de pé primeiro, na ordem do grupo.
func configs_combate() -> Array:
	var configs: Array = de_pe().map(func(h: Dictionary) -> Dictionary:
		var cartas: Array = h.baralho.duplicate()
		for i in h.fadigas:
			cartas.append("fadiga")
		return {"nome": h.nome, "classe": h.classe, "nivel": h.nivel, "baralho": cartas, "arma": h.arma,
			"armadura": h.armadura, "escudo": h.escudo, "vida": h.vida, "time": 0, "ia": false})
	var combate: Dictionary = expedicao.combate
	if combate.tipo == "ladroes":
		for i in combate.inimigos.size():
			var c: Dictionary = CampanhaDB.LADRAO_FRACO if combate.nivel == 0 else PersonagensDB.MODELOS[PersonagensDB.id_modelo(combate.inimigos[i], combate.nivel)]
			c = c.duplicate(true)
			var vida: int = CampanhaDB.VIDA_LADRAO[combate.nivel]
			c.merge({"nome": "Ladrão %d" % (i + 1) if combate.inimigos.size() > 1 else "Ladrão", "vida": vida,
				"vida_max": vida, "time": 1, "ia": true}, true)
			configs.append(c)
		return configs
	var monstros := MonstrosDB.configs_de(combate.inimigos.map(referencia))
	for i in monstros.size():
		var extra: Dictionary = combate.inimigos[i]
		if extra.has("nome"):
			monstros[i].nome = extra.nome
		if extra.has("vida"):
			monstros[i].merge({"vida": extra.vida, "vida_max": extra.vida}, true)
	return configs + monstros


## Aplica o fim do combate. vidas e fadigas: as de cada herói enviado por configs_combate, na mesma ordem.
## Devolve {tipo, venceu, itens, caidos, perdidos, recompensa}.
func resolver_combate(venceu: bool, vidas: Array, fadigas: Array) -> Dictionary:
	var combate: Dictionary = expedicao.combate
	var enviados := de_pe()
	var r := {"tipo": combate.tipo, "venceu": venceu, "itens": {}, "caidos": [], "perdidos": {}, "recompensa": 0}
	for i in enviados.size():
		var h: Dictionary = enviados[i]
		h.vida = vidas[i] if venceu else 0
		h.fadigas = fadigas[i]
		if h.vida <= 0:
			h.vida = 0
			h.caido = true
			r.caidos.append(h.nome)
	expedicao.combate = {}
	if not venceu:
		r.perdidos = expedicao.mochila
		expedicao.mochila = {}
		passar_dia()
		_encerrar()
		return r
	if combate.tipo == "ladroes":
		expedicao.passou = true
		somar(r.itens, CampanhaDB.ESPOLIO_LADRAO, combate.inimigos.size())
	else:
		for m: Dictionary in combate.inimigos:
			var espolio: Array = CampanhaDB.ESPOLIOS[m.id]
			var variante: String = m.get("variante", "")
			somar(r.itens, espolio[0], 2 if variante == "elite" else 1)
			if variante == "corrompido":
				somar(r.itens, CampanhaDB.ESPOLIO_CORROMPIDO, 1)
			if m.has("nome") or variante == "elite" or rng.randf() < CampanhaDB.CHANCE_RARO:
				somar(r.itens, espolio[1], 1)
	if combate.tipo == "chefe":
		var c := calabouco(expedicao.calabouco)
		var ficha: Dictionary = CampanhaDB.CALABOUCOS[c.tipo]
		somar(r.itens, ficha.premio, 1)
		r.recompensa = ficha.recompensa
		ouro += ficha.recompensa
		selados += 1
		maior_selado = maxi(maior_selado, ficha.nivel)
		calaboucos.erase(c)
		_guardar(r.itens)
		_sair()
		return r
	_guardar(r.itens)
	return r


## Deixa o calabouço com o que há na mochila.
func voltar() -> String:
	if not pode_agir_no_andar():
		return "Não dá para sair agora."
	_sair()
	return ""


func _sair() -> void:
	expedicao.fase = "volta"
	expedicao.passou = false
	passar_dia()
	_sortear_ladroes(CampanhaDB.CHANCE_LADROES_VOLTA)


## Chegada à cidade: a mochila vai para o depósito, a Fadiga passa e quem está de pé se recupera.
func _encerrar() -> void:
	for id: String in expedicao.mochila:
		somar(deposito, id, expedicao.mochila[id])
	for h: Dictionary in expedicao.grupo.map(heroi):
		h.fadigas = 0
		if not h.caido:
			h.vida = Balanceamento.VIDA
	expedicao = {}
