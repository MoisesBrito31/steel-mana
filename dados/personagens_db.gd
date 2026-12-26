class_name PersonagensDB
## Personagens prontos e baralhos iniciais. Todos têm pelo menos 40% de cartas de vigor.

const CLASSES: Array[String] = ["soldado", "mago"]
const NOMES_CLASSE := {"soldado": "Soldado", "mago": "Mago"}

## Maior nível oferecido ao criar um personagem: ainda não há cartas acima dele.
const NIVEL_CRIACAO := 5

## Cartas de vigor e habilidades do baralho inicial, por nível.
const TAMANHO_INICIAL := [[5, 4], [6, 4], [7, 5], [9, 6], [10, 7]]

## De onde sai o baralho inicial. As habilidades entram do maior nível permitido para o menor.
const INICIAIS := {
	"soldado": {"arma": "espada", "armadura": "couro_reforcado", "escudo": "escudo_madeira",
		"melhorias": ["1_puro", "1_destreza", "2_puro", "2_destreza", "3_misto"],
		"principal": "vigor_forca", "secundario": "vigor_destreza",
		"truques": ["recuperar_folego", "posicao_ofensiva", "correr"],
		"habilidades": ["golpear_escudo", "golpe_oportuno", "dominio_ofensivo", "dominio_defensivo",
			"combate_proximo", "contra_atacar", "forca_de_vontade", "desequilibrar",
			"explosao_de_vigor", "combo",
			"investida", "emboscada", "forca_interior", "golpe_no_joelho",
			"patada_de_urso", "nocaute", "mestre_de_armas", "devolver_golpe", "salto_do_tigre"]},
	"mago": {"arma": "cajado", "armadura": "", "escudo": "",
		"melhorias": ["1_puro", "1_puro", "2_puro", "2_puro", "3_puro"],
		"principal": "vigor_inteligencia", "secundario": "",
		"truques": ["limpar_mente", "aumentar_eficiencia", "aumentar_eficiencia"],
		"habilidades": ["dardo_de_mana", "repulsao", "foco_arcano", "barreira_de_mana",
			"explosao_arcana", "raizes_de_mana", "fluxo_de_mana", "contramagica",
			"lanca_arcana", "choque_mental", "sobrecarga",
			"reflexo_arcano", "drenar_vigor", "mente_expandida",
			"desintegrar", "passo_etereo", "ascensao_arcana"]},
}

## Personagens prontos. Cada um tem cinco versões, uma por nível, com o mesmo equipamento.
## melhorias: vigor melhorado do espaço de cada nível ("" deixa o espaço vazio).
## niveis: em cada um, as cartas comuns de vigor [F, D, I], os truques e as habilidades.
const ARQUETIPOS := {
	"soldado": {"nome": "Soldado Equilibrado", "classe": "soldado", "arma": "espada", "armadura": "couro_reforcado", "escudo": "escudo_madeira",
		"melhorias": ["1_puro", "1_destreza", "2_puro", "2_destreza", "3_misto"],
		"niveis": [
			{"vigor": [3, 1, 0], "truques": ["recuperar_folego"],
				"habilidades": ["golpear_escudo", "golpe_oportuno", "dominio_ofensivo", "dominio_defensivo"]},
			{"vigor": [3, 1, 0], "truques": ["recuperar_folego", "posicao_ofensiva"],
				"habilidades": ["golpear_escudo", "golpe_oportuno", "contra_atacar", "combate_proximo"]},
			{"vigor": [2, 2, 0], "truques": ["recuperar_folego", "recuperar_folego", "posicao_ofensiva"],
				"habilidades": ["golpear_escudo", "golpe_oportuno", "contra_atacar", "combate_proximo", "explosao_de_vigor"]},
			{"vigor": [2, 2, 0], "truques": ["recuperar_folego", "posicao_ofensiva"],
				"habilidades": ["explosao_de_vigor", "contra_atacar", "combate_proximo", "investida", "emboscada", "golpe_oportuno"]},
			{"vigor": [2, 2, 0], "truques": ["recuperar_folego", "posicao_ofensiva"],
				"habilidades": ["explosao_de_vigor", "contra_atacar", "combate_proximo", "investida", "emboscada", "nocaute", "mestre_de_armas"]},
		]},
	"soldado_dano": {"nome": "Soldado Dano Total", "classe": "soldado", "arma": "martelo", "armadura": "couro_reforcado", "escudo": "",
		"melhorias": ["1_puro", "1_puro", "2_puro", "2_destreza", "3_misto"],
		"niveis": [
			{"vigor": [4, 0, 0], "truques": ["recuperar_folego"],
				"habilidades": ["dominio_ofensivo", "golpe_oportuno", "dominio_defensivo"]},
			{"vigor": [3, 1, 0], "truques": ["posicao_ofensiva", "recuperar_folego"],
				"habilidades": ["dominio_ofensivo", "golpe_oportuno", "combate_proximo"]},
			{"vigor": [4, 0, 0], "truques": ["posicao_ofensiva", "peso_do_corpo", "recuperar_folego"],
				"habilidades": ["dominio_ofensivo", "explosao_de_vigor", "combate_proximo", "combo"]},
			{"vigor": [5, 0, 0], "truques": ["posicao_ofensiva", "peso_do_corpo", "recuperar_folego"],
				"habilidades": ["dominio_ofensivo", "explosao_de_vigor", "combate_proximo", "forca_interior", "investida", "emboscada"]},
			{"vigor": [4, 0, 0], "truques": ["posicao_ofensiva", "recuperar_folego"],
				"habilidades": ["dominio_ofensivo", "golpe_oportuno", "combate_proximo", "explosao_de_vigor", "mestre_de_armas"]},
		]},
	"soldado_destreza": {"nome": "Soldado Destreza", "classe": "soldado", "arma": "lanca", "armadura": "couro_reforcado", "escudo": "",
		"melhorias": ["1_destreza", "1_destreza", "2_destreza", "2_destreza", "3_destreza"],
		"niveis": [
			{"vigor": [0, 4, 0], "truques": ["correr"],
				"habilidades": ["golpe_oportuno", "dominio_ofensivo"]},
			{"vigor": [0, 4, 0], "truques": ["recuperar_folego", "correr"],
				"habilidades": ["golpe_oportuno", "contra_atacar", "desequilibrar"]},
			{"vigor": [0, 4, 0], "truques": ["recuperar_folego", "recuperar_folego", "correr"],
				"habilidades": ["diminuir_espaco", "transpassar", "contra_atacar", "desequilibrar", "golpe_oportuno"]},
			{"vigor": [0, 4, 0], "truques": ["recuperar_folego", "correr"],
				"habilidades": ["diminuir_espaco", "transpassar", "contra_atacar", "desequilibrar", "golpe_oportuno", "investida"]},
			{"vigor": [0, 4, 0], "truques": ["recuperar_folego", "correr"],
				"habilidades": ["diminuir_espaco", "transpassar", "contra_atacar", "desequilibrar", "golpe_oportuno", "investida", "salto_do_tigre"]},
		]},
	"soldado_muralha": {"nome": "Soldado Muralha", "classe": "soldado", "arma": "espada", "armadura": "cota_de_malha", "escudo": "escudo_madeira",
		"melhorias": ["1_puro", "1_puro", "2_puro", "2_puro", "3_misto"],
		"niveis": [
			{"vigor": [4, 0, 0], "truques": ["recuperar_folego"],
				"habilidades": ["dominio_defensivo", "golpear_escudo", "golpe_oportuno", "dominio_ofensivo"]},
			{"vigor": [3, 0, 0], "truques": ["recuperar_folego", "posicao_ofensiva"],
				"habilidades": ["golpear_escudo", "golpe_oportuno", "combate_proximo", "dominio_defensivo"]},
			{"vigor": [4, 0, 0], "truques": ["posicao_ofensiva", "recuperar_folego", "recuperar_folego"],
				"habilidades": ["dominio_defensivo", "golpear_escudo", "golpe_oportuno", "combate_proximo", "explosao_de_vigor"]},
			{"vigor": [4, 0, 0], "truques": ["posicao_ofensiva", "recuperar_folego", "recuperar_folego"],
				"habilidades": ["golpear_escudo", "explosao_de_vigor", "combate_proximo", "emboscada", "golpe_no_joelho", "golpe_oportuno"]},
			{"vigor": [3, 1, 0], "truques": ["posicao_ofensiva", "recuperar_folego"],
				"habilidades": ["golpe_oportuno", "combate_proximo", "investida", "salto_do_tigre", "explosao_de_vigor", "patada_de_urso"]},
		]},
	"soldado_arqueiro": {"nome": "Soldado Arqueiro", "classe": "soldado", "arma": "arco_curto", "armadura": "", "escudo": "",
		"melhorias": ["1_destreza", "", "2_destreza", "2_destreza", "3_destreza"],
		"niveis": [
			{"vigor": [0, 4, 0], "truques": ["evasao"],
				"habilidades": ["golpe_oportuno"]},
			{"vigor": [0, 5, 0], "truques": ["evasao", "balancar_corpo"],
				"habilidades": ["contra_atacar", "desequilibrar", "golpe_oportuno"]},
			{"vigor": [0, 5, 0], "truques": ["evasao", "balancar_corpo", "acrobacia"],
				"habilidades": ["diminuir_espaco", "transpassar", "contra_atacar", "desequilibrar"]},
			{"vigor": [0, 6, 0], "truques": ["evasao", "balancar_corpo", "acrobacia"],
				"habilidades": ["diminuir_espaco", "transpassar", "contra_atacar", "desequilibrar", "forca_interior"]},
			{"vigor": [0, 5, 0], "truques": ["evasao", "balancar_corpo"],
				"habilidades": ["diminuir_espaco", "transpassar", "contra_atacar", "desequilibrar", "forca_interior", "nocaute", "patada_de_urso"]},
		]},
	"soldado_veterano": {"nome": "Soldado Veterano", "classe": "soldado", "arma": "machado", "armadura": "couro_reforcado", "escudo": "",
		"melhorias": ["1_puro", "1_puro", "2_puro", "2_puro", "3_puro"],
		"niveis": [
			{"vigor": [3, 1, 0], "truques": ["posicao_ofensiva"],
				"habilidades": ["golpe_oportuno", "dominio_ofensivo"]},
			{"vigor": [3, 1, 0], "truques": ["posicao_ofensiva", "recuperar_folego"],
				"habilidades": ["golpe_oportuno", "dominio_ofensivo", "combate_proximo", "contra_atacar"]},
			{"vigor": [3, 1, 0], "truques": ["posicao_ofensiva", "recuperar_folego", "recuperar_folego"],
				"habilidades": ["golpe_oportuno", "combate_proximo", "contra_atacar", "explosao_de_vigor", "combo"]},
			{"vigor": [3, 1, 0], "truques": ["posicao_ofensiva", "recuperar_folego"],
				"habilidades": ["explosao_de_vigor", "combate_proximo", "contra_atacar", "forca_interior", "investida", "emboscada"]},
			{"vigor": [3, 1, 0], "truques": ["posicao_ofensiva", "recuperar_folego"],
				"habilidades": ["explosao_de_vigor", "combate_proximo", "contra_atacar", "investida", "golpe_oportuno", "mestre_de_armas"]},
		]},
	"mago": {"nome": "Mago Equilibrado", "classe": "mago", "arma": "cajado", "armadura": "", "escudo": "",
		"melhorias": ["1_puro", "1_puro", "2_puro", "2_puro", "3_puro"],
		"niveis": [
			{"vigor": [0, 0, 4], "truques": ["limpar_mente"],
				"habilidades": ["dardo_de_mana", "barreira_de_mana", "foco_arcano", "repulsao"]},
			{"vigor": [0, 0, 3], "truques": ["aumentar_eficiencia"],
				"habilidades": ["foco_arcano", "dardo_de_mana", "explosao_arcana", "barreira_de_mana", "raizes_de_mana"]},
			{"vigor": [0, 0, 4], "truques": ["limpar_mente", "aumentar_eficiencia"],
				"habilidades": ["foco_arcano", "dardo_de_mana", "explosao_arcana", "barreira_de_mana", "raizes_de_mana", "lanca_arcana"]},
			{"vigor": [0, 0, 5], "truques": ["limpar_mente", "aumentar_eficiencia"],
				"habilidades": ["foco_arcano", "explosao_arcana", "barreira_de_mana", "raizes_de_mana", "lanca_arcana", "repulsao", "reflexo_arcano", "mente_expandida"]},
			{"vigor": [0, 0, 4], "truques": ["limpar_mente", "aumentar_eficiencia"],
				"habilidades": ["foco_arcano", "dardo_de_mana", "raizes_de_mana", "lanca_arcana", "reflexo_arcano", "mente_expandida", "desintegrar", "passo_etereo", "ascensao_arcana"]},
		]},
	"mago_dano": {"nome": "Mago Dano Total", "classe": "mago", "arma": "cajado", "armadura": "", "escudo": "",
		"melhorias": ["1_puro", "1_puro", "2_puro", "2_puro", "3_puro"],
		"niveis": [
			{"vigor": [0, 0, 4], "truques": ["aumentar_eficiencia"],
				"habilidades": ["foco_arcano", "dardo_de_mana", "repulsao", "passos_pesados"]},
			{"vigor": [0, 0, 3], "truques": ["aumentar_eficiencia"],
				"habilidades": ["foco_arcano", "dardo_de_mana", "explosao_arcana", "barreira_de_mana", "repulsao"]},
			{"vigor": [0, 0, 4], "truques": ["aumentar_eficiencia", "limpar_mente"],
				"habilidades": ["foco_arcano", "dardo_de_mana", "explosao_arcana", "lanca_arcana", "sobrecarga", "repulsao"]},
			{"vigor": [0, 0, 4], "truques": ["aumentar_eficiencia", "limpar_mente"],
				"habilidades": ["foco_arcano", "dardo_de_mana", "explosao_arcana", "lanca_arcana", "sobrecarga", "mente_expandida", "tempestade_arcana"]},
			{"vigor": [0, 0, 4], "truques": ["aumentar_eficiencia", "limpar_mente"],
				"habilidades": ["foco_arcano", "dardo_de_mana", "lanca_arcana", "sobrecarga", "tempestade_arcana", "mente_expandida", "desintegrar", "ascensao_arcana"]},
		]},
	"mago_controle": {"nome": "Mago Controle", "classe": "mago", "arma": "cajado", "armadura": "", "escudo": "",
		"melhorias": ["1_puro", "1_puro", "2_puro", "2_puro", "3_puro"],
		"niveis": [
			{"vigor": [0, 0, 4], "truques": ["limpar_mente"],
				"habilidades": ["dardo_de_mana", "passos_pesados", "repulsao", "barreira_de_mana"]},
			{"vigor": [0, 0, 4], "truques": ["limpar_mente"],
				"habilidades": ["raizes_de_mana", "contramagica", "fluxo_de_mana", "dardo_de_mana", "repulsao"]},
			{"vigor": [0, 0, 4], "truques": ["limpar_mente"],
				"habilidades": ["raizes_de_mana", "choque_mental", "contramagica", "dardo_de_mana", "lanca_arcana", "barreira_de_mana", "fluxo_de_mana"]},
			{"vigor": [0, 0, 4], "truques": ["limpar_mente"],
				"habilidades": ["raizes_de_mana", "choque_mental", "dardo_de_mana", "lanca_arcana", "reflexo_arcano", "fluxo_de_mana", "repulsao", "drenar_vigor"]},
			{"vigor": [0, 0, 4], "truques": ["limpar_mente"],
				"habilidades": ["raizes_de_mana", "choque_mental", "dardo_de_mana", "lanca_arcana", "reflexo_arcano", "fluxo_de_mana", "drenar_vigor", "desintegrar", "passo_etereo"]},
		]},
	"mago_destreza": {"nome": "Mago Esquivo", "classe": "mago", "arma": "besta_leve", "armadura": "", "escudo": "",
		"melhorias": ["1_destreza", "1_destreza", "2_destreza", "2_destreza", "3_destreza"],
		"niveis": [
			{"vigor": [0, 2, 2], "truques": ["evasao"],
				"habilidades": ["dardo_de_mana", "passo_arcano", "foco_arcano"]},
			{"vigor": [0, 2, 2], "truques": ["evasao"],
				"habilidades": ["dardo_de_mana", "foco_arcano", "raizes_de_mana", "fluxo_de_mana"]},
			{"vigor": [0, 4, 1], "truques": ["evasao", "evasao", "balancar_corpo"],
				"habilidades": ["dardo_de_mana", "lanca_arcana", "passo_arcano", "raizes_de_mana", "fluxo_de_mana"]},
			{"vigor": [0, 4, 1], "truques": ["evasao", "evasao", "balancar_corpo"],
				"habilidades": ["dardo_de_mana", "lanca_arcana", "passo_arcano", "raizes_de_mana", "fluxo_de_mana", "reflexo_arcano", "mente_expandida"]},
			{"vigor": [0, 4, 1], "truques": ["evasao", "evasao", "balancar_corpo"],
				"habilidades": ["lanca_arcana", "passo_arcano", "raizes_de_mana", "fluxo_de_mana", "reflexo_arcano", "mente_expandida", "desintegrar", "passo_etereo"]},
		]},
	"mago_arquimago": {"nome": "Mago Arquimago", "classe": "mago", "arma": "cajado", "armadura": "", "escudo": "orbe_protetor",
		"melhorias": ["1_puro", "1_puro", "2_puro", "2_puro", "3_puro"],
		"niveis": [
			{"vigor": [0, 0, 4], "truques": ["limpar_mente"],
				"habilidades": ["dardo_de_mana", "barreira_de_mana", "foco_arcano", "passo_arcano"]},
			{"vigor": [0, 0, 3], "truques": ["limpar_mente"],
				"habilidades": ["dardo_de_mana", "fluxo_de_mana", "explosao_arcana", "foco_arcano", "barreira_de_mana"]},
			{"vigor": [0, 0, 4], "truques": ["limpar_mente", "aumentar_eficiencia"],
				"habilidades": ["dardo_de_mana", "fluxo_de_mana", "lanca_arcana", "explosao_arcana", "foco_arcano", "barreira_de_mana", "passo_arcano"]},
			{"vigor": [0, 0, 4], "truques": ["limpar_mente", "aumentar_eficiencia"],
				"habilidades": ["dardo_de_mana", "fluxo_de_mana", "lanca_arcana", "drenar_vigor", "reflexo_arcano", "mente_expandida", "foco_arcano", "passo_arcano"]},
			{"vigor": [0, 0, 4], "truques": ["limpar_mente", "aumentar_eficiencia"],
				"habilidades": ["dardo_de_mana", "fluxo_de_mana", "lanca_arcana", "drenar_vigor", "reflexo_arcano", "mente_expandida", "desintegrar", "passo_etereo", "ascensao_arcana"]},
		]},
}

## Id "arquétipo_nível" -> configuração pronta para a partida.
static var MODELOS := _montar_modelos()


## Personagem novo, com um baralho simples e dentro das regras do nível.
static func inicial(classe: String, nivel: int) -> Dictionary:
	var base: Dictionary = INICIAIS[classe]
	var tamanho: Array = TAMANHO_INICIAL[nivel - 1]
	var cartas: Array = []
	for melhoria: String in base.melhorias.slice(0, nivel):
		cartas.append("vigor_%s_%s" % [classe, melhoria])
	var secundarias := 0 if base.secundario == "" else mini(nivel, 2)
	for i in tamanho[0] - nivel:
		cartas.append(base.secundario if i < secundarias else base.principal)
	cartas.append_array(base.truques.slice(0, nivel))
	var habilidades := 0
	for n in range(nivel, 0, -1):
		for id: String in base.habilidades:
			if Cartas.obter(id).nivel == n and habilidades < tamanho[1]:
				cartas.append(id)
				habilidades += 1
	return {"nome": "", "classe": classe, "nivel": nivel, "arma": base.arma, "armadura": base.armadura,
		"escudo": base.escudo, "baralho": cartas}


static func id_modelo(arquetipo: String, nivel: int) -> String:
	return "%s_%d" % [arquetipo, nivel]


static func _montar_modelos() -> Dictionary:
	var modelos := {}
	for id: String in ARQUETIPOS:
		var base: Dictionary = ARQUETIPOS[id]
		for nivel in range(1, base.niveis.size() + 1):
			var versao: Dictionary = base.niveis[nivel - 1]
			var cartas: Array = []
			for melhoria: String in base.melhorias.slice(0, nivel):
				if melhoria != "":
					cartas.append("vigor_%s_%s" % [base.classe, melhoria])
			for i in 3:
				for n in versao.vigor[i]:
					cartas.append(["vigor_forca", "vigor_destreza", "vigor_inteligencia"][i])
			modelos[id_modelo(id, nivel)] = {"nome": base.nome, "classe": base.classe, "nivel": nivel,
				"arma": base.arma, "armadura": base.armadura, "escudo": base.escudo,
				"baralho": cartas + versao.truques + versao.habilidades}
	return modelos
