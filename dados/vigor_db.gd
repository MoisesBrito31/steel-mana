class_name VigorDB
## Cartas comuns, iguais para todos, e melhoradas, por classe. O personagem tem um espaço de melhoria por nível.

## Grau da melhoria que cabe no espaço de cada nível.
const GRAUS: Array[int] = [1, 1, 2, 2, 3]

const CARTAS := {
	"vigor_forca": {"nome": "Força", "tipo": "vigor", "subtipo": "vigor", "gera": {"F": Balanceamento.VIGOR_POR_CARTA},
		"custo": {}, "texto": "Descarte para somar este vigor à reserva."},
	"vigor_destreza": {"nome": "Destreza", "tipo": "vigor", "subtipo": "vigor", "gera": {"D": Balanceamento.VIGOR_POR_CARTA},
		"custo": {}, "texto": "Descarte para somar este vigor à reserva."},
	"vigor_inteligencia": {"nome": "Inteligência", "tipo": "vigor", "subtipo": "vigor", "gera": {"I": Balanceamento.VIGOR_POR_CARTA},
		"custo": {}, "texto": "Descarte para somar este vigor à reserva."},
	"vigor_soldado_1_puro": {"nome": "Força Bruta I", "tipo": "vigor", "subtipo": "vigor", "classe": "soldado", "grau": 1, "gera": {"F": 3},
		"custo": {}, "texto": "Descarte para somar este vigor à reserva. Ocupa um espaço de melhoria de nível 1 ou 2."},
	"vigor_soldado_1_destreza": {"nome": "Arrancada I", "tipo": "vigor", "subtipo": "vigor", "classe": "soldado", "grau": 1, "gera": {"F": 2, "D": 1},
		"custo": {}, "texto": "Descarte para somar este vigor à reserva. Ocupa um espaço de melhoria de nível 1 ou 2."},
	"vigor_soldado_1_misto": {"nome": "Disciplina I", "tipo": "vigor", "subtipo": "vigor", "classe": "soldado", "grau": 1, "gera": {"F": 2, "I": 1},
		"custo": {}, "texto": "Descarte para somar este vigor à reserva. Ocupa um espaço de melhoria de nível 1 ou 2."},
	"vigor_soldado_2_puro": {"nome": "Força Bruta II", "tipo": "vigor", "subtipo": "vigor", "classe": "soldado", "grau": 2, "gera": {"F": 4},
		"custo": {}, "texto": "Descarte para somar este vigor à reserva. Ocupa um espaço de melhoria de nível 3 ou 4."},
	"vigor_soldado_2_destreza": {"nome": "Arrancada II", "tipo": "vigor", "subtipo": "vigor", "classe": "soldado", "grau": 2, "gera": {"F": 2, "D": 2},
		"custo": {}, "texto": "Descarte para somar este vigor à reserva. Ocupa um espaço de melhoria de nível 3 ou 4."},
	"vigor_soldado_2_misto": {"nome": "Disciplina II", "tipo": "vigor", "subtipo": "vigor", "classe": "soldado", "grau": 2, "gera": {"F": 2, "I": 2},
		"custo": {}, "texto": "Descarte para somar este vigor à reserva. Ocupa um espaço de melhoria de nível 3 ou 4."},
	"vigor_soldado_3_puro": {"nome": "Força Bruta III", "tipo": "vigor", "subtipo": "vigor", "classe": "soldado", "grau": 3, "gera": {"F": 5},
		"custo": {}, "texto": "Descarte para somar este vigor à reserva. Ocupa um espaço de melhoria de nível 5."},
	"vigor_soldado_3_destreza": {"nome": "Arrancada III", "tipo": "vigor", "subtipo": "vigor", "classe": "soldado", "grau": 3, "gera": {"F": 3, "D": 2},
		"custo": {}, "texto": "Descarte para somar este vigor à reserva. Ocupa um espaço de melhoria de nível 5."},
	"vigor_soldado_3_misto": {"nome": "Disciplina III", "tipo": "vigor", "subtipo": "vigor", "classe": "soldado", "grau": 3, "gera": {"F": 3, "I": 2},
		"custo": {}, "texto": "Descarte para somar este vigor à reserva. Ocupa um espaço de melhoria de nível 5."},
	"vigor_mago_1_puro": {"nome": "Mente Arcana I", "tipo": "vigor", "subtipo": "vigor", "classe": "mago", "grau": 1, "gera": {"I": 3},
		"custo": {}, "texto": "Descarte para somar este vigor à reserva. Ocupa um espaço de melhoria de nível 1 ou 2."},
	"vigor_mago_1_destreza": {"nome": "Mente Veloz I", "tipo": "vigor", "subtipo": "vigor", "classe": "mago", "grau": 1, "gera": {"I": 2, "D": 1},
		"custo": {}, "texto": "Descarte para somar este vigor à reserva. Ocupa um espaço de melhoria de nível 1 ou 2."},
	"vigor_mago_1_misto": {"nome": "Mana de Combate I", "tipo": "vigor", "subtipo": "vigor", "classe": "mago", "grau": 1, "gera": {"I": 2, "F": 1},
		"custo": {}, "texto": "Descarte para somar este vigor à reserva. Ocupa um espaço de melhoria de nível 1 ou 2."},
	"vigor_mago_2_puro": {"nome": "Mente Arcana II", "tipo": "vigor", "subtipo": "vigor", "classe": "mago", "grau": 2, "gera": {"I": 4},
		"custo": {}, "texto": "Descarte para somar este vigor à reserva. Ocupa um espaço de melhoria de nível 3 ou 4."},
	"vigor_mago_2_destreza": {"nome": "Mente Veloz II", "tipo": "vigor", "subtipo": "vigor", "classe": "mago", "grau": 2, "gera": {"I": 2, "D": 2},
		"custo": {}, "texto": "Descarte para somar este vigor à reserva. Ocupa um espaço de melhoria de nível 3 ou 4."},
	"vigor_mago_2_misto": {"nome": "Mana de Combate II", "tipo": "vigor", "subtipo": "vigor", "classe": "mago", "grau": 2, "gera": {"I": 2, "F": 2},
		"custo": {}, "texto": "Descarte para somar este vigor à reserva. Ocupa um espaço de melhoria de nível 3 ou 4."},
	"vigor_mago_3_puro": {"nome": "Mente Arcana III", "tipo": "vigor", "subtipo": "vigor", "classe": "mago", "grau": 3, "gera": {"I": 5},
		"custo": {}, "texto": "Descarte para somar este vigor à reserva. Ocupa um espaço de melhoria de nível 5."},
	"vigor_mago_3_destreza": {"nome": "Mente Veloz III", "tipo": "vigor", "subtipo": "vigor", "classe": "mago", "grau": 3, "gera": {"I": 3, "D": 2},
		"custo": {}, "texto": "Descarte para somar este vigor à reserva. Ocupa um espaço de melhoria de nível 5."},
	"vigor_mago_3_misto": {"nome": "Mana de Combate III", "tipo": "vigor", "subtipo": "vigor", "classe": "mago", "grau": 3, "gera": {"I": 3, "F": 2},
		"custo": {}, "texto": "Descarte para somar este vigor à reserva. Ocupa um espaço de melhoria de nível 5."},
}


## Quantas melhorias de um grau o nível permite.
static func espacos(grau: int, nivel: int) -> int:
	return GRAUS.slice(0, nivel).count(grau)
