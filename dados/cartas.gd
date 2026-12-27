class_name Cartas
## Ponto único de consulta das cartas da Mente.

static func obter(id: String) -> Dictionary:
	for banco: Dictionary in [VigorDB.CARTAS, TruquesDB.CARTAS, HabilidadesDB.CARTAS, DesvantagensDB.CARTAS, MonstrosDB.CARTAS]:
		if banco.has(id):
			return banco[id]
	push_error("Carta desconhecida: " + id)
	return {}


static func existe(id: String) -> bool:
	return VigorDB.CARTAS.has(id) or TruquesDB.CARTAS.has(id) or HabilidadesDB.CARTAS.has(id)


static func nome(id: String) -> String:
	return obter(id).get("nome", id)


static func texto_custo(custo: Dictionary, x: String = "") -> String:
	var partes: PackedStringArray = []
	for tipo: String in custo:
		partes.append(str(custo[tipo]) + ("" if tipo == "Q" else tipo))
	if x in ["F", "D", "I", "M"]:
		partes.append("X" + x)
	return " + ".join(partes) if not partes.is_empty() else "0"


## Quantas cópias da carta cabem em um baralho; 0 se não houver limite.
static func limite_copias(id: String) -> int:
	return {"truque": Balanceamento.COPIAS_TRUQUE, "habilidade": Balanceamento.COPIAS_HABILIDADE}.get(obter(id).get("tipo", ""), 0)
