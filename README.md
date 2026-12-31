# Steel & Mana

RPG tático de cartas em Godot 4.8. Protótipo com times de 1 a 3 personagens, contra outro time (da IA ou controlado por você) ou contra grupos de monstros, e a primeira base da campanha.

## Jogar

Importe `project.godot` no Godot e pressione F5.

No painel de cada time, o **+** chama mais um personagem, até 3. Clique em um retrato para abrir aquele personagem e trocar, equipar ou tirar do time. Na partida, clique no retrato ou no boneco (ou use as teclas 1 a 3) para ver a mão e jogar com cada um.

Em **Trocar personagem** ficam os seus personagens e os prontos, com classe, nível e equipamento, e filtros por classe e nível. Nos seus, você pode editar, copiar e apagar; os prontos servem de base para uma cópia. Cada personagem pronto tem uma versão por nível, de 1 a 5, escolhida na própria ficha. **Criar personagem** pede nome, classe e nível (1 a 5) e já entrega um baralho inicial dentro das regras.

Em **Montar baralho**, clique em uma carta para adicionar e use o botão direito para retirar. Há busca e filtros por classe, vigor, nível, custo e tipo, e o painel ao lado mostra as chances de compra. No mesmo lugar você troca a classe (Soldado ou Mago) e, clicando na arma, na armadura ou no escudo, o equipamento salvo com o baralho. Na linha **Vigor** ficam as melhorias: uma por nível, até o 5. Os baralhos ficam em `%APPDATA%/Godot/app_userdata/Steel & Mana/baralhos.json`.

Para enfrentar monstros, abra a aba **Monstros** no painel do adversário e use − e + para escolher quantos de cada, até 4 no total. Dá para enfrentar o grupo na versão comum, de elite ou corrompida. A lista no topo traz cinco grupos prontos, com o nível recomendado para um herói sozinho.

**Campanha**, no menu principal, põe você no comando de uma guilda: contrate na cidade, saia pelo portão, explore calabouços e venda o que trouxer. As regras estão em [docs/campanha.md](docs/campanha.md). Dá para manter várias campanhas, cada uma guardada sozinha em um arquivo da pasta `campanhas`, ao lado dos baralhos.

## Onde mexer

| O que mudar | Arquivo |
|---|---|
| Vida, movimento, vigor e tamanho da mão | `dados/balanceamento.gd` |
| Baralhos-base | `dados/personagens_db.gd` |
| Cartas e equipamentos | `dados/*_db.gd` |
| Monstros, cartas deles e encontros | `dados/monstros_db.gd` |
| Bonecos dos monstros | `interface/monstro.gd` |
| Terrenos, estilos de campo e mapas | `dados/mapas_db.gd` |
| Preços, itens e calabouços da campanha | `dados/campanha_db.gd` |
| Regras da campanha | `motor/campanha.gd` |
| Desenhos da cidade, do mapa e dos itens | `arte/campanha/<id>.svg` |
| Ilustração das cartas | `arte/cartas/<id>.svg`, ou um `.png` com o mesmo nome |
| Bonecos: corpo, roupas e movimentos | `interface/boneco.gd` |
| Armas e escudos 3D | `interface/modelos.gd` |
| Campo de batalha e obstáculos | `interface/cenario.gd` |
| Sons e música | `arte/sons/<nome>.wav`, ou um `.ogg` com o mesmo nome |
| Texturas da interface e do terreno | `arte/texturas/` |
| Efeitos visuais | `interface/efeitos.gd` |
| Velocidade das animações | `velocidade` em `interface/tabuleiro.gd` |

`motor/` contém as regras e não depende de `interface/`. As regras do jogo estão em `docs/`.

## Testes

Feche o jogo, abra um terminal na pasta do projeto e rode:

```
godot --headless --path . --script res://testes/testes.gd
```

Para simular partidas aleatórias, acrescente `-- lote=0` (0 a 3, 4 para os monstros ou 5 para times). Para partidas da IA, com o placar entre os baralhos, use `-- ia=0` (0 a 5).
