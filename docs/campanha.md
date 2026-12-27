# Steel & Mana: campanha

**Versão 1.0.** Primeira base jogável. Os números ficam em `dados/campanha_db.gd`.

O jogador é o gestor de uma equipe de aventureiros. O dinheiro move tudo: contratar, equipar, treinar e curar custam ouro, e o ouro vem do que se vende na cidade. **Combate não dá experiência, só itens.**

## 1. Ciclo

Cidade, viagem até um calabouço, exploração dos andares, viagem de volta e venda do que foi trazido.

O tempo é contado em dias. Cada viagem, de ida ou de volta, leva 1 dia, e na cidade é possível deixar um dia passar. Curas e treinos continuam enquanto o grupo está fora.

## 2. Cidade

| Local | O que faz |
|---|---|
| Guilda | Contratar, equipar, montar o baralho e dispensar |
| Mercado | Vender itens e equipamentos, e comprar equipamentos |
| Centro de Treinamento | Subir de nível ou aprender uma habilidade |
| Enfermaria | Tratar quem caiu |
| Portão | Mapa da região |

A campanha começa com 260 de ouro.

### 2.1. Guilda

São 4 candidatos, trocados a cada 3 dias. Dois deles são sempre de nível 1, um Soldado e um Mago. Os outros chegam até um nível acima do calabouço mais difícil já selado. Cada um traz equipamento e baralho próprios.

| Nível | 1 | 2 | 3 | 4 | 5 |
|---|---:|---:|---:|---:|---:|
| Contrato | 60 | 140 | 250 | 390 | 560 |

Ao contrato se somam 40% do valor do equipamento. A equipe tem até 8 aventureiros. Dispensar custa uma multa de 25% do contrato, e a pessoa leva o que está usando.

Ninguém fica desarmado: a arma só pode ser trocada por outra.

### 2.2. Mercado

Itens são vendidos pelo valor deles; equipamentos usados, por 40% do preço.

### 2.3. Centro de Treinamento

| Treino | Preço | Dias |
|---|---|---:|
| Subir de nível, até o 5 | 90 x nível atual | 2 |
| Aprender uma habilidade | 30 + 25 x nível da carta | 1 |

Só dá para aprender habilidades da própria classe, até o nível do aventureiro. A carta entra no arsenal e pode ser posta no baralho. Truques e vigor são livres, como nas partidas avulsas.

**Na campanha, todos os limites de construção do baralho são obrigatórios**, inclusive os que nas partidas avulsas só geram aviso.

### 2.4. Enfermaria

Quem cai em combate fica fora até ser tratado: 30 de ouro por nível e 2 dias. A outra saída é dispensar e contratar outra pessoa, que fica mais caro, mas é imediato.

**Falência:** a campanha acaba quando não resta ninguém de pé nem em tratamento, e o ouro mais tudo o que há para vender não paga uma cura nem um contrato.

## 3. Região

O mapa mostra os calabouços abertos, até 5 ao mesmo tempo. A campanha começa com 3: dois de nível 1 e um de nível 2. A cada dia há 35% de chance de surgir mais um, até um nível acima do mais difícil já selado. Se não houver nenhum de nível 1 aberto, o próximo será.

**Ladrões:** cada viagem pode ter uma emboscada, com 12% de chance na ida e 30% na volta. Eles vêm em número igual ao de aventureiros de pé.

- Na ida, o jogador luta ou volta para a cidade.
- Na volta, luta ou entrega a mochila inteira.

Vencer dá Moedas Antigas. Perder tem o mesmo efeito de qualquer derrota.

## 4. Calabouço

Vão de 1 a 3 aventureiros. Os andares descem, cada um com 3 salas fechadas que só se revelam ao entrar. Basta explorar uma sala para poder descer, e no último andar está o chefe.

| Sala | O que acontece |
|---|---|
| Encontro | Combate. Há pelo menos um por andar |
| Tesouro | 1 ou 2 itens de valor |
| Descanso | Quem está de pé recupera 12 de vida |
| Chefe | Combate final |

- **A vida perdida continua** de uma sala para a outra. Ao chegar à cidade, quem está de pé se recupera por completo.
- **Quem cai** não volta a lutar nessa expedição.
- **Equipamento quebrado** em combate volta consertado no seguinte.
- **Voltar** é possível a qualquer momento entre as salas, levando a mochila. Na próxima visita, o calabouço recomeça do primeiro andar.
- **Derrota ou desistência:** todos caem, e a mochila é perdida.
- **Chefe derrotado:** o calabouço é selado e sai do mapa. A cidade paga uma recompensa, e o chefe deixa um tesouro.

| Calabouço | Nível | Andares | Chefe | Recompensa |
|---|---:|---:|---|---:|
| Toca | 1 | 3 | Lobo Alfa | 80 |
| Mina | 2 | 3 | Rei Goblin | 150 |
| Cripta | 3 | 4 | Senhor da Cripta | 250 |
| Forte | 4 | 4 | Quebra-Muralhas | 400 |
| Covil | 5 | 5 | Dragão das Cinzas | 700 |

## 5. Itens

Por enquanto só servem para vender. Os de monstro serão ingredientes de armas e artefatos.

Cada monstro deixa sempre o item comum e, em 30% das vezes, também o raro. O chefe sempre deixa os dois.

| Monstro | Comum | Valor | Raro | Valor |
|---|---|---:|---|---:|
| Lobo Corrompido | Pele de Lobo | 7 | Presa Corrompida | 20 |
| Goblins | Tendão de Goblin | 11 | Frasco de Veneno | 30 |
| Esqueleto | Osso Rúnico | 20 | Pó de Cripta | 50 |
| Ogro | Ferro Bruto | 55 | Dente de Ogro | 120 |
| Dragão Jovem | Escama de Dragão | 180 | Coração de Dragão | 450 |

| Tesouro | Valor |
|---|---:|
| Moedas Antigas | 25 |
| Cálice de Prata | 50 |
| Joia Lapidada | 100 |
| Coroa Perdida | 220 |

## 6. Próximas partes

- **Invasão:** calabouços abertos por muito tempo atacam a cidade. O jogador cancela a expedição para defendê-la ou a pausa e usa um time reserva. Até lá, deixar os dias passarem não tem custo.
- **Forja:** armas e artefatos feitos com os ingredientes.
