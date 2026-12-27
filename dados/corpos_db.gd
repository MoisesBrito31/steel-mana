class_name CorposDB
## Equipamentos. Nos modos de ataque: "x" é o vigor extra pago (+1 de dano cada),
## "magico": a arma causa dano mágico, mas o ataque dela não é uma magia.
## "dano" substitui o dano base e "por_turno" limita o modo a um uso por turno.

const RETO_1 := {"tipo": "linha", "direcoes": ["reto"], "alcance_min": 1, "alcance_max": 1}
const RETO_2 := {"tipo": "linha", "direcoes": ["reto"], "alcance_min": 1, "alcance_max": 2}
const VIZINHAS := {"tipo": "linha", "direcoes": ["reto", "diagonal"], "alcance_min": 1, "alcance_max": 1}
const DIST_4 := {"tipo": "distancia", "alcance_min": 1, "alcance_max": 4}
const DIST_5 := {"tipo": "distancia", "alcance_min": 1, "alcance_max": 5}
const DIST_6 := {"tipo": "distancia", "alcance_min": 1, "alcance_max": 6}

const ARMAS := {
	"espada": {"nome": "Espada", "tipo": "corpo", "maos": 1, "dano": 4, "alcance": RETO_1, "modos": [
		{"nome": "Golpe forte", "custo": {"F": 3}, "x": "F", "por_turno": true},
		{"nome": "Golpe ágil", "custo": {"D": 3}, "dano": 3}]},
	"adaga": {"nome": "Adaga", "tipo": "corpo", "maos": 1, "dano": 2, "alcance": RETO_1, "modos": [
		{"nome": "Estocada", "custo": {"D": 2}},
		{"nome": "Estocada precisa", "custo": {"D": 2}, "x": "D", "por_turno": true}]},
	"machado": {"nome": "Machado", "tipo": "corpo", "maos": 2, "dano": 6, "alcance": VIZINHAS, "modos": [
		{"nome": "Machadada", "custo": {"F": 3}, "x": "F", "por_turno": true}]},
	"martelo": {"nome": "Martelo", "tipo": "corpo", "maos": 2, "dano": 10, "alcance": VIZINHAS, "modos": [
		{"nome": "Martelada", "custo": {"F": 6}, "por_turno": true}]},
	"lanca": {"nome": "Lança", "tipo": "corpo", "maos": 2, "dano": 3, "alcance": RETO_2, "modos": [
		{"nome": "Investida", "custo": {"D": 3}, "x": "F", "por_turno": true},
		{"nome": "Perfurar", "custo": {"D": 3}}]},
	"arco_curto": {"nome": "Arco Curto", "tipo": "projetil", "maos": 2, "dano": 4, "alcance": DIST_4, "modos": [
		{"nome": "Disparo", "custo": {"D": 4}}]},
	"arco_longo": {"nome": "Arco Longo", "tipo": "projetil", "maos": 2, "dano": 6, "alcance": DIST_6, "modos": [
		{"nome": "Disparo", "custo": {"D": 5}}]},
	"besta_leve": {"nome": "Besta Leve", "tipo": "projetil", "maos": 1, "dano": 4, "alcance": DIST_4, "modos": [
		{"nome": "Virote", "custo": {"D": 4}, "por_turno": true},
		{"nome": "Virote improvisado", "custo": {}, "x": "D", "x_min": 1, "dano": 0, "por_turno": true}]},
	"besta_pesada": {"nome": "Besta Pesada", "tipo": "projetil", "maos": 2, "dano": 6, "alcance": DIST_6, "modos": [
		{"nome": "Virote pesado", "custo": {"D": 4}, "por_turno": true}]},
	"cajado": {"nome": "Cajado", "tipo": "projetil", "magico": true, "maos": 1, "dano": 5, "alcance": DIST_5, "modos": [
		{"nome": "Raio arcano", "custo": {"I": 4}, "por_turno": true},
		{"nome": "Faísca", "custo": {"I": 2}, "dano": 2}]},
}

## "defesa" diz qual dano o item reduz e qual pode quebrá-lo: "fisica" ou "arcana".
const ARMADURAS := {
	"couro_reforcado": {"nome": "Couro Reforçado", "defesa": "fisica", "reducao": 2, "limiar": 10, "movimento": 0},
	"cota_de_malha": {"nome": "Cota de Malha", "defesa": "fisica", "reducao": 4, "limiar": 14, "movimento": -1, "perde_destreza": 15},
	"placas": {"nome": "Placas", "defesa": "fisica", "reducao": 6, "limiar": 18, "movimento": -2, "perde_destreza": 5},
	"manto_runico": {"nome": "Manto Rúnico", "defesa": "arcana", "reducao": 2, "limiar": 9, "movimento": 0},
	"cota_de_prata": {"nome": "Cota de Prata", "defesa": "arcana", "reducao": 3, "limiar": 12, "movimento": -1},
	"placas_runicas": {"nome": "Placas Rúnicas", "defesa": "arcana", "reducao": 5, "limiar": 15, "movimento": -2, "perde_destreza": 5},
}

const ESCUDOS := {
	"escudo_madeira": {"nome": "Escudo de Madeira", "defesa": "fisica", "reducao": 2, "limiar": 8, "movimento": 0, "custo": {"F": 2}},
	"escudo_metal": {"nome": "Escudo de Metal", "defesa": "fisica", "reducao": 3, "limiar": 12, "movimento": -1, "custo": {"F": 4}},
	"escudo_torre": {"nome": "Escudo Torre", "defesa": "fisica", "reducao": 4, "limiar": 16, "movimento": -1, "custo": {"F": 6}},
	"broquel_runico": {"nome": "Broquel Rúnico", "defesa": "arcana", "reducao": 2, "limiar": 7, "movimento": 0, "custo": {"F": 2}},
	"escudo_espelhado": {"nome": "Escudo Espelhado", "defesa": "arcana", "reducao": 4, "limiar": 12, "movimento": -1, "custo": {"F": 4}},
	"orbe_protetor": {"nome": "Orbe Protetor", "defesa": "arcana", "reducao": 3, "limiar": 9, "movimento": 0, "custo": {"I": 2}},
}

const DANOS := {"fisica": "físico", "arcana": "mágico"}

## Onde fica cada espaço de equipamento do personagem.
const ESPACOS := {"arma": ARMAS, "armadura": ARMADURAS, "escudo": ESCUDOS}


## O equipamento reduz este tipo de dano?
static func protege(item: Dictionary, magico: bool) -> bool:
	return item.get("defesa", "") == ("arcana" if magico else "fisica")


## Nome, custo de uso e descrição de um equipamento, para as telas.
static func ficha(espaco: String, id: String) -> Dictionary:
	var e: Dictionary = ESPACOS[espaco].get(id, MonstrosDB.ARMAS.get(id, {}))
	var texto := ""
	match espaco:
		"arma":
			texto = "Dano base %d%s, alcance %d%s." % [e.dano, " mágico" if e.get("magico", false) else "", e.alcance.alcance_max, "" if MonstrosDB.ARMAS.has(id) else ", uma mão" if e.maos == 1 else ", duas mãos"]
			for modo: Dictionary in e.modos:
				texto += "\n%s: %s%s%s" % [modo.nome, Cartas.texto_custo(modo.custo, modo.get("x", "")), ", dano %d" % modo.dano if modo.get("dano", 0) > 0 else "", " (1/turno)" if modo.get("por_turno", false) else ""]
		"armadura":
			texto = "Reduz %d do dano %s. Quebra com %d em um golpe. Movimento %d." % [e.reducao, DANOS[e.defesa], e.limiar, e.movimento]
			if e.has("perde_destreza"):
				texto += " Ao receber %d ou mais de dano, perca 1D." % e.perde_destreza
		"escudo":
			texto = "Em resposta a um ataque, reduz %d do dano %s. Quebra com %d em um golpe. Movimento %d." % [e.reducao, DANOS[e.defesa], e.limiar, e.movimento]
	return {"id": id, "nome": e.nome, "custo": e.get("custo", {}), "texto": texto}
