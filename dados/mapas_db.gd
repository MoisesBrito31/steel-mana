class_name MapasDB
## Tipos de terreno, mapas fixos e estilos de campo sorteado.

## "custo": movimento gasto para entrar na casa.
const TERRENOS := {
	"agua": {"nome": "Água", "custo": 2, "texto": "Entrar em cada casa gasta 2 de movimento."},
	"trilha": {"nome": "Trilha", "custo": 1, "texto": "A primeira vez que alguém anda por ela no turno, ganha +1 de movimento."},
	"pantano": {"nome": "Pântano", "custo": 1, "texto": "Quem começa a se mover aqui gasta 1 de movimento a mais."},
}

## "#" = obstáculo, "1" e "2" = entrada de cada time, "." = livre, "~" = água, "=" = trilha, "%" = pântano.
## "a" = entrada do time 1 e "b" do time 2 para quem vem depois do primeiro personagem.
const LETRAS := {"~": "agua", "=": "trilha", "%": "pantano"}
const MAPAS := {
	"arena": {"nome": "Arena de Treino", "linhas": [
		"..........",
		"..........",
		"...#..#...",
		".a......b.",
		"....#.....",
		".1......2.",
		".....#....",
		".a.#..#.b.",
		"..........",
		".........."]},
}

const TAMANHO := Vector2i(10, 10)

## Campos sorteados a cada combate. "rio" e "trilha" são chances. Os pares são o mínimo e o máximo:
## "lagos" e "brejos" em manchas, "obstaculos" em casas.
const ESTILOS := {
	"clareira": {"nome": "Clareira", "rio": 0.0, "trilha": 1.0, "lagos": [0, 2], "brejos": [0, 1], "obstaculos": [5, 8]},
	"rio": {"nome": "Margem do Rio", "rio": 1.0, "trilha": 1.0, "lagos": [0, 0], "brejos": [0, 1], "obstaculos": [4, 7]},
	"pantano": {"nome": "Pântano", "rio": 0.0, "trilha": 1.0, "lagos": [1, 2], "brejos": [2, 4], "obstaculos": [4, 7]},
	"ruinas": {"nome": "Ruínas", "rio": 0.0, "trilha": 1.0, "lagos": [0, 1], "brejos": [0, 1], "obstaculos": [8, 12]},
	"caverna": {"nome": "Caverna", "rio": 0.35, "trilha": 1.0, "lagos": [1, 2], "brejos": [0, 1], "obstaculos": [5, 9]},
	"covil": {"nome": "Covil", "rio": 0.0, "trilha": 1.0, "lagos": [0, 1], "brejos": [1, 2], "obstaculos": [5, 9]},
}


static func nome(id: String) -> String:
	return ESTILOS[id].nome if ESTILOS.has(id) else MAPAS[id].nome
