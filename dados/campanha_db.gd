class_name CampanhaDB
## Economia, itens e calabouços da campanha. Todos os preços ficam aqui.

const OURO_INICIAL := 260
## Quantos aventureiros cabem na guilda do jogador.
const HEROIS_MAXIMO := 8
const CANDIDATOS := 4
## De quantos em quantos dias a guilda recebe outros candidatos.
const DIAS_GUILDA := 3

## Preço de contratação por nível. O equipamento que o aventureiro traz é somado em parte.
const CONTRATO: Array[int] = [60, 140, 250, 390, 560]
const PARTE_EQUIPAMENTO := 0.4
## Multa por dispensar, em parte do preço de contratação.
const MULTA := 0.25
## Por nível do aventureiro.
const CURA := 30
const DIAS_CURA := 2
## Por nível atual.
const TREINO := 90
const DIAS_TREINO := 2
const NIVEL_MAXIMO := 5
## Aprender uma habilidade: base mais um valor por nível da carta.
const LICAO_BASE := 30
const LICAO := 25
const LICAO_TRUQUE := 40
const DIAS_LICAO := 1
## Treino de vigor: por carta comum posta ou tirada, e por melhoria, vezes o grau dela.
## A melhoria já inclui a retirada de uma carta comum.
const VIGOR_COMUM := 20
const VIGOR_MELHORIA := 40
const DIAS_VIGOR := 1

## Salário por nível, mais um tanto por nível de cada habilidade aprendida e por truque.
const DIAS_SALARIO := 7
const SALARIO: Array[int] = [25, 45, 70, 100, 140]
const SALARIO_HABILIDADE := 4
const SALARIO_TRUQUE := 3
## O mercado paga esta parte do preço por equipamento usado.
const REVENDA := 0.4

const PRECOS := {
	"adaga": 30, "espada": 50, "lanca": 60, "arco_curto": 70, "besta_leve": 70, "cajado": 80, "machado": 90, "martelo": 120, "arco_longo": 150, "besta_pesada": 150,
	"couro_reforcado": 40, "manto_runico": 60, "cota_de_malha": 110, "cota_de_prata": 140, "placas": 220, "placas_runicas": 260,
	"escudo_madeira": 30, "broquel_runico": 50, "escudo_metal": 80, "orbe_protetor": 100, "escudo_espelhado": 130, "escudo_torre": 150,
}

## Só servem para vender, por enquanto. Os de monstro serão ingredientes de forja.
const ITENS := {
	"pele_lobo": {"nome": "Pele de Lobo", "valor": 7, "origem": "monstro"},
	"presa_corrompida": {"nome": "Presa Afiada", "valor": 20, "origem": "monstro"},
	"presa_alfa": {"nome": "Presa do Alfa", "valor": 45, "origem": "monstro"},
	"essencia_miasma": {"nome": "Essência de Miasma", "valor": 25, "origem": "monstro"},
	"tendao_goblin": {"nome": "Tendão de Goblin", "valor": 11, "origem": "monstro"},
	"frasco_veneno": {"nome": "Frasco de Veneno", "valor": 30, "origem": "monstro"},
	"totem_goblin": {"nome": "Totem Goblin", "valor": 45, "origem": "monstro"},
	"insignia_campeao": {"nome": "Insígnia do Campeão", "valor": 60, "origem": "monstro"},
	"osso_runico": {"nome": "Osso Rúnico", "valor": 20, "origem": "monstro"},
	"po_de_cripta": {"nome": "Pó de Cripta", "valor": 50, "origem": "monstro"},
	"cranio_entalhado": {"nome": "Crânio Entalhado", "valor": 100, "origem": "monstro"},
	"ferro_bruto": {"nome": "Ferro Bruto", "valor": 55, "origem": "monstro"},
	"dente_ogro": {"nome": "Dente de Ogro", "valor": 120, "origem": "monstro"},
	"escama_dragao": {"nome": "Escama de Dragão", "valor": 180, "origem": "monstro"},
	"coracao_dragao": {"nome": "Coração de Dragão", "valor": 450, "origem": "monstro"},
	"moedas_antigas": {"nome": "Moedas Antigas", "valor": 25, "origem": "tesouro"},
	"calice_prata": {"nome": "Cálice de Prata", "valor": 50, "origem": "tesouro"},
	"joia_lapidada": {"nome": "Joia Lapidada", "valor": 100, "origem": "tesouro"},
	"coroa_perdida": {"nome": "Coroa Perdida", "valor": 220, "origem": "tesouro"},
}

## O que cada monstro deixa: o comum sempre, o raro às vezes.
const ESPOLIOS := {
	"lobo": ["pele_lobo", "presa_corrompida"],
	"lobo_alfa": ["presa_corrompida", "presa_alfa"],
	"alfa_anciao": ["presa_corrompida", "presa_alfa"],
	"goblin_lanceiro": ["tendao_goblin", "frasco_veneno"],
	"goblin_arqueiro": ["tendao_goblin", "frasco_veneno"],
	"goblin_xama": ["tendao_goblin", "totem_goblin"],
	"goblin_campeao": ["tendao_goblin", "insignia_campeao"],
	"esqueleto": ["osso_runico", "po_de_cripta"],
	"necromante": ["osso_runico", "cranio_entalhado"],
	"ogro": ["ferro_bruto", "dente_ogro"],
	"dragao": ["escama_dragao", "coracao_dragao"],
}
const CHANCE_RARO := 0.3
## Todo corrompido deixa também uma destas. O elite deixa o comum em dobro e o raro com certeza.
const ESPOLIO_CORROMPIDO := "essencia_miasma"

## Chance de um dos monstros do encontro ser elite ou corrompido: no primeiro andar e no último antes do chefe.
const CHANCE_VARIANTE := [0.15, 0.4]

## Tipos de sala e o peso de cada um no sorteio.
const SALAS := {"encontro": 5, "tesouro": 3, "descanso": 2}
## Uma delas é sempre a escada escondida, e o último andar só tem o chefe.
const SALAS_POR_ANDAR := 5
const ENCONTROS_MINIMO := 2
## Vida recuperada por quem está de pé em uma área de descanso.
const DESCANSO := 5
## Quantas Fadigas cada um tira do baralho ao descansar.
const DESCANSO_FADIGA := 1
## Quantos tesouros há na sala, no mínimo e no máximo.
const TESOUROS := [1, 2]

## Um por nível. "campos" são os estilos sorteados nos encontros, e o chefe luta no primeiro. "grupos" traz os encontros de cada andar, de cima para baixo; "chefe" guarda o último.
## No chefe, "vida" substitui a da ficha do monstro.
const CALABOUCOS := {
	"toca": {"nomes": ["Toca dos Uivos", "Gruta das Presas", "Furna da Lua", "Vale dos Ossos Roídos"], "nivel": 1, "andares": 4, "campos": ["clareira", "clareira", "rio", "pantano"],
		"grupos": [
			[["lobo", "lobo"], ["lobo", "lobo", "lobo"]],
			[["lobo", "lobo", "lobo"], ["lobo_alfa", "lobo"]],
			[["lobo_alfa", "lobo"], ["lobo_alfa", "lobo", "lobo"], ["lobo", "lobo", "lobo"]]],
		"chefe": [{"id": "alfa_anciao"}, {"id": "lobo"}],
		"tesouros": ["moedas_antigas", "moedas_antigas", "calice_prata"], "premio": "calice_prata", "recompensa": 80},
	"mina": {"nomes": ["Mina Tomada", "Túneis Tortos", "Poço dos Ladinos", "Galeria do Veneno"], "nivel": 2, "andares": 4, "campos": ["caverna", "caverna", "rio", "clareira"],
		"grupos": [
			[["goblin_lanceiro", "goblin_arqueiro"], ["lobo", "lobo", "goblin_arqueiro"]],
			[["goblin_lanceiro", "goblin_lanceiro", "goblin_arqueiro"], ["goblin_lanceiro", "goblin_xama"], ["lobo_alfa", "lobo", "goblin_arqueiro"]],
			[["goblin_campeao", "goblin_arqueiro"], ["goblin_lanceiro", "goblin_arqueiro", "goblin_xama"], ["goblin_campeao", "goblin_xama"]]],
		"chefe": [{"id": "goblin_campeao", "nome": "Rei Goblin", "vida": 22}, {"id": "goblin_lanceiro"}, {"id": "goblin_xama"}],
		"tesouros": ["moedas_antigas", "calice_prata"], "premio": "joia_lapidada", "recompensa": 150},
	"cripta": {"nomes": ["Cripta Esquecida", "Catacumba Rachada", "Mausoléu Partido", "Ossário Antigo"], "nivel": 3, "andares": 5, "campos": ["ruinas", "ruinas", "caverna", "pantano"],
		"grupos": [
			[["esqueleto", "esqueleto"], ["esqueleto", "goblin_arqueiro"]],
			[["esqueleto", "esqueleto"], ["esqueleto", "goblin_lanceiro"], ["goblin_campeao", "goblin_arqueiro"]],
			[["necromante", "esqueleto"], ["esqueleto", "goblin_arqueiro", "goblin_lanceiro"], ["esqueleto", "goblin_xama"]],
			[["necromante", "esqueleto"], ["esqueleto", "esqueleto", "esqueleto"], ["necromante", "goblin_campeao"]]],
		"chefe": [{"id": "necromante", "nome": "Senhor da Cripta", "vida": 18}, {"id": "esqueleto"}, {"id": "esqueleto"}],
		"tesouros": ["calice_prata", "calice_prata", "joia_lapidada"], "premio": "joia_lapidada", "recompensa": 250},
	"forte": {"nomes": ["Forte do Ogro", "Ponte Quebrada", "Paliçada Rubra", "Arena do Bruto"], "nivel": 4, "andares": 5, "campos": ["ruinas", "clareira", "rio", "ruinas"],
		"grupos": [
			[["ogro"], ["goblin_campeao", "goblin_lanceiro", "goblin_arqueiro"]],
			[["ogro"], ["ogro", "goblin_arqueiro"], ["goblin_campeao", "goblin_campeao"]],
			[["ogro", "lobo"], ["ogro", "goblin_xama"], ["ogro", "goblin_lanceiro"]],
			[["ogro", "goblin_campeao"], ["ogro", "lobo", "lobo"], ["ogro", "lobo_alfa"]]],
		"chefe": [{"id": "ogro", "variante": "elite", "nome": "Quebra-Muralhas", "vida": 42}, {"id": "ogro"}],
		"tesouros": ["calice_prata", "joia_lapidada"], "premio": "coroa_perdida", "recompensa": 400},
	"covil": {"nomes": ["Covil das Cinzas", "Garganta em Brasa", "Ninho de Fogo", "Cratera Viva"], "nivel": 5, "andares": 6, "campos": ["covil", "covil", "caverna", "ruinas"],
		"grupos": [
			[["ogro", "esqueleto"], ["esqueleto", "esqueleto", "goblin_arqueiro"]],
			[["ogro", "esqueleto"], ["necromante", "esqueleto"], ["ogro", "goblin_xama"]],
			[["ogro", "goblin_campeao"], ["ogro", "lobo_alfa"], ["ogro", "goblin_xama"]],
			[["ogro", "lobo_alfa"], ["ogro", "necromante"], ["ogro", "goblin_campeao", "goblin_xama"]],
			[["ogro", "ogro"], ["ogro", "necromante", "esqueleto"]]],
		"chefe": [{"id": "dragao", "nome": "Dragão das Cinzas", "vida": 70}, {"id": "lobo"}, {"id": "lobo"}],
		"tesouros": ["joia_lapidada", "joia_lapidada", "coroa_perdida"], "premio": "coroa_perdida", "recompensa": 700},
}

## Estilos de campo das emboscadas na estrada.
const CAMPOS_ESTRADA := ["clareira", "rio", "pantano"]

## Lugares do mapa da região, em pixels de uma tela de 1280 x 720. A cidade fica no centro.
const CIDADE := Vector2(640, 372)
const LUGARES: Array[Vector2] = [Vector2(330, 210), Vector2(935, 205), Vector2(280, 480), Vector2(1010, 500), Vector2(610, 168), Vector2(690, 590), Vector2(135, 340), Vector2(1140, 345)]
const ABERTOS_INICIAIS := 3
const ABERTOS_MAXIMO := 5
## Chance, por dia, de surgir um calabouço novo.
const CHANCE_NOVO := 0.35

## Chance de assalto em cada viagem.
const CHANCE_LADROES_IDA := 0.12
const CHANCE_LADROES_VOLTA := 0.3
const LADROES := ["soldado_destreza", "soldado_arqueiro", "soldado"]
## Por nível do bando, de 0 a 5.
const VIDA_LADRAO: Array[int] = [8, 8, 10, 11, 12, 12]
## Ladrão de nível 0: mal armado e sem habilidades. Do 1 em diante, usa os baralhos prontos do nível.
const LADRAO_FRACO := {"nome": "Ladrão", "classe": "soldado", "nivel": 1, "arma": "adaga", "armadura": "", "escudo": "",
	"baralho": ["vigor_destreza", "vigor_destreza", "vigor_destreza", "recuperar_folego", "correr"]}
## Valor da mochila, por nível médio do grupo, que atrai mais um ladrão e depois um bando mais forte.
const CARGA_BOA := 50
const CARGA_RICA := 150
## O que os ladrões deixam se perderem.
const ESPOLIO_LADRAO := "moedas_antigas"

const NOMES: Array[String] = ["Brann", "Isolda", "Cedric", "Maeve", "Torvald", "Liora", "Garrick", "Ysra", "Oswin", "Neria", "Dunstan", "Sabine", "Alaric", "Freya", "Corvin",
	"Elspeth", "Hagen", "Mirela", "Roderic", "Tamsin", "Ulric", "Vesna", "Wulfric", "Anwen", "Baldric", "Celene", "Edric", "Gwen", "Joran", "Katla"]


static func valor(id: String) -> int:
	return ITENS[id].valor if ITENS.has(id) else floori(PRECOS[id] * REVENDA)


static func nome(id: String) -> String:
	return ITENS[id].nome if ITENS.has(id) else CorposDB.ESPACOS[espaco(id)][id].nome


## Espaço do equipamento, ou "" se não for um.
static func espaco(id: String) -> String:
	for e: String in CorposDB.ESPACOS:
		if CorposDB.ESPACOS[e].has(id):
			return e
	return ""


static func de_nivel(nivel: int) -> String:
	for id: String in CALABOUCOS:
		if CALABOUCOS[id].nivel == nivel:
			return id
	return ""
