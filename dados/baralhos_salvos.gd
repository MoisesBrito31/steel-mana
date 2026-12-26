class_name BaralhosSalvos
## Baralhos montados pelo jogador, guardados fora do projeto (user://).

static var caminho := "user://baralhos.json"


## Nome -> configuração, no mesmo formato de PersonagensDB.MODELOS.
static func todos() -> Dictionary:
	if not FileAccess.file_exists(caminho):
		return {}
	var lidos: Variant = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	if not lidos is Dictionary:
		push_warning("Arquivo de baralhos ilegível; guardado como cópia.")
		DirAccess.rename_absolute(caminho, caminho + ".ilegivel")
		return {}
	var resultado := {}
	for nome: String in lidos:
		var c: Dictionary = lidos[nome]
		var cartas: Array = c.get("baralho", []).filter(func(id: String) -> bool: return Cartas.existe(id))
		resultado[nome] = {"nome": nome, "classe": _classe(c, cartas), "nivel": int(c.get("nivel", Balanceamento.NIVEL)), "baralho": cartas,
			"arma": _valido(c, "arma", CorposDB.ARMAS, "espada"),
			"armadura": _valido(c, "armadura", CorposDB.ARMADURAS, ""),
			"escudo": _valido(c, "escudo", CorposDB.ESCUDOS, "")}
	return resultado


## Baralhos antigos foram gravados sem a classe: vale a da maioria das habilidades.
static func _classe(c: Dictionary, cartas: Array) -> String:
	if c.get("classe", "") in PersonagensDB.CLASSES:
		return c.classe
	var de := func(classe: String) -> int:
		return cartas.filter(func(id: String) -> bool: return Cartas.obter(id).get("classe", "") == classe).size()
	return "mago" if de.call("mago") > de.call("soldado") else "soldado"


static func _valido(c: Dictionary, chave: String, banco: Dictionary, padrao: String) -> String:
	var id: String = c.get(chave, padrao)
	return id if banco.has(id) else padrao


## Motivo que impede usar este nome, ou "". "original" é o nome atual de quem está sendo editado.
static func motivo_nome(nome: String, original := "") -> String:
	if nome == "":
		return "Dê um nome ao personagem."
	if PersonagensDB.MODELOS.values().any(func(m: Dictionary) -> bool: return m.nome == nome):
		return "Este nome é de um personagem pronto."
	if nome != original and todos().has(nome):
		return "Já existe um personagem com este nome."
	return ""


## O nome dado ou, se já estiver em uso, com um número depois.
static func nome_livre(base: String) -> String:
	var nome := base
	var n := 2
	while motivo_nome(nome) != "":
		nome = "%s %d" % [base, n]
		n += 1
	return nome


static func salvar(config: Dictionary) -> bool:
	var dados := todos()
	dados[config.nome] = config
	return _gravar(dados)


static func apagar(nome: String) -> bool:
	var dados := todos()
	dados.erase(nome)
	return _gravar(dados)


static func _gravar(dados: Dictionary) -> bool:
	var arquivo := FileAccess.open(caminho, FileAccess.WRITE)
	if arquivo == null:
		return false
	arquivo.store_string(JSON.stringify(dados, "\t"))
	return true
