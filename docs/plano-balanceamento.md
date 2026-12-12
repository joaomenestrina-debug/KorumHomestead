# Plano de ação: balanceamento e novidades (11/12/2026)

**Estado: aprovado pelo dono em 11/12, com as recomendações da §6.** O que entrou e a medição final estão na §7.

Os números vêm de um jogador robô que joga a vila de um save novo até 150 dias, no simulador dos testes. São dois perfis:
**ativo** (2 sessões de 1 h por dia) e **casual** (3 visitas de 10 min por dia). Cada resultado é a média de 3 partidas
(o T7.11 sozinho, de 2). O robô não clica na tela nem usa poção, comida ou chefe opcional: serve para comparar versões,
não para prever o dia exato de um jogador.

## 1. O que a medição mostrou

| Problema | Medida no jogo de hoje |
|---|---|
| Muito tempo sem construção nova | casual: 34 a 39 dias seguidos, até a Vila 20; ativo: 13 dias |
| Oficina e Estalagem chegam tarde | Oficina no dia 20 (ativo) e 63 (casual); Estalagem no dia 34 e 86 |
| A Oficina rende pouco | 10% a 15% das moedas a partir da Vila 30; as encomendas de ervas, 39% a 72% |
| As masmorras dão pouco XP ao ativo | 8% a 10% do XP da vila |
| Sobram moedas no fim | 1,1 a 1,6 milhão por dia, sem nada para comprar |
| Onyxia com grupo cheio | pede 288 peixes; a Lagoa para de encher em 280, o teto do Celeiro no nível 7 |
| Lendários raros | em 44 partidas de 150 dias (todas as versões testadas), só 11 tiveram algum |

**O balanço aprovado em 26/11 (T7.11, `economia.md` §7) ainda não foi feito, e não deve entrar como está.** Sozinho, ele
acerta as fontes, mas atrasa o começo: no casual, a Vila 20 passa do dia 62 para o 84 e a Estalagem do 86 para o 111. O
motivo é o corte do XP das encomendas de ervas antes de existirem masmorras.

## 2. Pacote de balanceamento (B)

| # | Mudança | Hoje | Proposta |
|---|---|---|---|
| B1 | Oficina abre com a Sede | 4 (Vila 20) | **3 (Vila 12)** |
| B2 | Estalagem abre com a Sede | 5 (Vila 30) | **4 (Vila 20)** |
| B3 | XP da vila nas masmorras (`xpShare`) | 0,5% | **2%** (o T7.11 pedia 5%: passava de 75% do XP no casual) |
| B4 | XP das encomendas de ervas (`xpFactor`) | 3 | **3 até a Vila 19, 2 a partir da 20** |
| B5 | Pagamento das encomendas de ervas | 1,6× | **1,3×** (como no T7.11) |
| B6 | Tempo de fabricação paga | 2 moedas por minuto | **0,7 h de renda da Horta por hora** (como no T7.11) |
| B7 | Pagamento das encomendas de itens | 1,6× | **2×** |
| B8 | Peixe da Onyxia | 288 com 6 seguidores | **240**: cabe no Celeiro nível 7 |
| B9 | Vagas de itens no Mercado | só enchem ao abrir o Mercado ou no login | enchem **assim que a Oficina fica pronta** |

Resultado medido de B1 a B7 juntos (B8 e B9 ainda não foram simulados):

| | Ativo: hoje → proposta | Casual: hoje → proposta |
|---|---|---|
| Oficina | dia 20 → **7** | dia 63 → **23** |
| Estalagem | dia 34 → **13** | dia 86 → **35** |
| Vila 30 | dia 32 → **22** | dia 83 → **46** |
| Vila 60 | dia 57 → **44** | dia 126 → **67** |
| Maior intervalo sem construção nova | 13 → **10 a 12 dias** | 34–39 → **15 a 16 dias** |
| Oficina nas moedas (Vila 30–44 / 45–59 / 60) | 12 / 10 / 15% → **26 / 39 / 44%** | 11 / 11 / 14% → **44 / 38 / 46%** |
| Masmorras no XP (Vila 30–44 / 45–59 / 60) | 8 / 8 / 10% → **41 / 37 / 38%** | 32 / 21 / 11% → **69 / 61 / 45%** |

As masmorras viram a maior fonte de XP nos dois perfis a partir da Vila 30. A Oficina vira a maior fonte de moedas, com uma
exceção: no ativo, entre as Vilas 30 e 44, as encomendas de ervas ainda passam dela (49% contra 26%).

**O custo:** a vila termina antes, 22% no ativo e 47% no casual, e sobra ainda mais moeda no fim (1,2 a 2,5 milhões por dia).
Por isso N3 (gastar moedas) faz parte do plano, e não é um extra.

Depois, em separado:

| # | Mudança | Motivo |
|---|---|---|
| B10 | "100 mil colheitas" passa a **50 mil** | em 150 dias, o ativo colhe 70 mil e o casual 33 mil; quem já tem a conquista fica com ela |
| B11 | **Garantia de Lendário:** cada Onyxia vencida sem Lendário soma 3 pontos à chance, até vir | hoje são 2% por semana, sem garantia |

## 3. Novidades (N)

| # | Novidade | O que resolve | Estado |
|---|---|---|---|
| N1 | **Amizade** entre seguidores | motivo para variar os grupos | aprovada em 22/11, atrasada |
| N2 | **Treino** na Estalagem: um seguidor do Alojamento por vez, 4 h, paga em moedas, até 5 níveis abaixo do melhor | quem não está num quarto nunca ganha XP: hoje é preciso trocar à mão | nova |
| N3 | **Obras da vila:** 10 decorações no mapa, só aparência | dá uso às moedas depois da Vila 60 | nova; usa a arte A9, já prevista |
| N4 | **Missão pessoal**, etapa 1 (nível 10) | história e objetivo por seguidor | aprovada em 22/11, atrasada |
| N5 | O **Livro** mostra o que falta em cada masmorra (ida, troféu, combo) e abre o grupo | motivo para voltar às masmorras baixas | nova |
| N6 | Herbário; missão pessoal, etapas 2 e 3; seguidores no mapa | conteúdo para depois da Vila 60 | aprovadas, depois da 2.3.0 |

**Preço das Obras (N3):** 12, 24, 36, 48, 72, 96, 120, 144, 168 e 240 horas da renda da Horta. São 960 h, ou cerca de 82
milhões na Vila 60: uns 35 a 65 dias de moedas no ritmo medido. O preço do treino (N2) sai da simulação antes do código.

## 4. Cronograma

| Pacote | Conteúdo | Claude | Codex | Dono |
|---|---|---|---|---|
| **`v2.3.0-alpha2`**, dom 13/12 | B1 a B9, robô em `ferramentas/` | código, testes, medição | revisar os textos de 01/12, que ainda faltam | aprovar este plano até 12/12; testar |
| **`v2.3.0-alpha3`**, dom 20/12 | N1, N5, B10, B11 | código, textos | revisar textos; começar a arte A9 (10 decorações) | testar |
| **`v2.3.0-alpha4`**, dom 27/12 | N2, N4 | código | revisar as 18 histórias | testar |
| **`v2.3.0-alpha5`**, dom 03/01 | N3 | código e tela das Obras | entregar a A9 até 30/12 | aprovar a arte; testar |
| **Release 2.3.0**, dom 10/01 | só correções | medição final com tudo ligado | — | aprovar a Release |

Se a aprovação passar de 12/12, a alpha2 fica para 20/12 e o resto anda uma semana. Se a arte A9 atrasar, N3 sai depois da
2.3.0, e as outras partes não esperam por ela.

## 5. Como saber que deu certo

O robô roda antes de cada pacote, nos dois perfis, com 3 partidas cada. O pacote só sai se:

- não houver erro de Lua e os testes passarem;
- o casual tiver a Oficina até o dia 25 e a Estalagem até o dia 40;
- nenhum perfil passar mais de 17 dias seguidos sem construção nova antes da Vila 60;
- as masmorras forem a maior fonte de XP a partir da Vila 30;
- a Oficina for a maior fonte de moedas a partir da Vila 45;
- a Vila 60 não chegar antes do dia 40 no ativo nem do 60 no casual;
- com N3, os preços das Obras consumirem pelo menos 30 dias de moedas depois da Vila 60.

**Saves:** nada se perde. Construções, moedas e seguidores ficam como estão. Quem já tem a Vila 12 ou 20 só vê a Oficina ou a
Estalagem liberada mais cedo, e as encomendas abertas mantêm o preço antigo até serem entregues.

## 6. Decisões do dono (todas aprovadas em 11/12)

1. **B1 a B9 entram no lugar do T7.11 como foi aprovado?** Recomendado: sim.
2. **A vila pode terminar mais cedo?** Recomendado: sim, com as Obras (N3) como conteúdo do fim. A alternativa é encarecer as
   construções das Vilas 42 e 55, o que precisa de nova medição.
3. **N2, N3 e N5, que são novas, estão aprovadas?** Recomendado: sim.

## 7. O que entrou no código

**B1 a B11** entraram em 12/12, com duas diferenças para a tabela da §2:

- **B5:** as encomendas de ervas pagam **1,2×**, e não 1,3×. Com 1,3× e tudo ligado, a Oficina ficava em 35% das moedas do
  ativo entre as Vilas 45 e 59, atrás das ervas (39%), e a meta da §5 não era cumprida.
- **Visitantes:** com os itens valendo mais, precisaram de um limite por unidade (`eventos.md`).

O robô está em `ferramentas/robo.py`, e `ferramentas/robo_resumo.py` compara as partidas.

| 3 partidas por perfil, B1 a B11 | Ativo | Casual |
|---|---|---|
| Oficina / Estalagem | dia 6,6 / 12,9 | dia 23,5 / 36,2 |
| Vila 30 / Vila 60 | dia 23 / 43 | dia 47 / 66 |
| Maior intervalo sem construção nova | 10 a 11 dias | 15 dias |
| Oficina nas moedas (Vila 30–44 / 45–59 / 60) | 43 / 49 / 42% | 59 / 51 / 39% |
| Masmorras no XP (Vila 30–44 / 45–59 / 60) | 39 / 39 / 43% | 60 / 50 / 48% |

### Novidades (12/12)

| # | Estado | O que difere da §3 |
|---|---|---|
| N1 Amizade | ✅ no código | no grupo, cada um ajuda com um amigo só; sem isso, a raide ganharia até +90% |
| N2 Treino | ✅ no código | preço: 1 hora da renda da Horta por treino |
| N3 Obras | ✅ no código, com a arte A9 | chegou antes do previsto (03/01) e entra já na alpha2; depois do primeiro teste do dono (12/12), as peças ficaram menores, com chão de terra ligado à estrada e em grupos: chafariz no centro, banco com poste, flores com estandarte, poço no Celeiro, moinho na colina |
| N4 Missão pessoal, etapa 1 | ✅ no código | 18 histórias em inglês e português, a revisar pelo Codex |
| N5 Livro | ✅ no código | o combo abre por um clique na linha dele, e não em cada masmorra |

### Medição final, com tudo ligado (3 partidas de 150 dias por perfil, 0 erros de Lua)

| Meta da §5 | Ativo | Casual | |
|---|---|---|---|
| Oficina até o dia 25, Estalagem até o dia 40 (casual) | 6,6 / 13,4 | 23,5 / 35,7 | ✅ |
| No máximo 17 dias sem construção nova | 10 | 15,4 | ✅ |
| Vila 60 não antes do dia 40 / 60 | 43,7 | 66,8 | ✅ |
| Masmorras a maior fonte de XP desde a Vila 30 | 37 / 39 / 44% | 71 / 64 / 49% | ✅ |
| Oficina a maior fonte de moedas desde a Vila 45 | 50 / 40% | **31** / 46% | ativo ✅; no casual, entre as Vilas 45 e 59, as masmorras dão 34% |
| Obras consomem pelo menos 30 dias de moedas | 39 a 46 dias | 37 a 44 dias | ✅ |

A fatia de cada fonte entre as Vilas 45 e 59 varia muito de uma partida para outra (são 7 dias de jogo): em 6 partidas do
ativo sem as Obras, a Oficina liderou nas 6. O treino não mudou o total de seguidores no nível 30 em 150 dias: o robô já
trocava os quartos todo dia. Ele serve para quem não faz essa troca.
