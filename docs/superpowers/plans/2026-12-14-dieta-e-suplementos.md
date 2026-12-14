# Meu Personal: Dieta com os alimentos do Kaio e suplementos

> Adendo ao plano v1, pedido do Kaio em 14/12/2026: "quero poder escolher uma minha [alimentação] ... frango, ovo, carne vermelha, arroz, tomate, whey, creatina, pré-treino e tribulus. Monte em cima disso, explique para que cada um serve, opção de adicionar mais suplementos, e coloque alguns só se eu quiser, que sejam bons."

**Spec:** `docs/superpowers/specs/2026-12-11-meu-personal-design.md` §10.6–10.8 (calorias, cardápio, suplementos). Muda: a Dieta sai da v2 e entra agora; o cardápio usa **só os alimentos que o Kaio marcou** ("meus alimentos"), em vez de uma tabela inteira.

## Global Constraints

As do plano v1 (offline, grátis, português, Estilo A, nomes em inglês no código), mais:

- Números de alimentos por 100 g, base Tabela TACO (valores arredondados). Nenhuma promessa de saúde; suplementos com evidência honesta (forte, moderada, fraca) e cuidado quando houver.
- Metas (spec §10.6): Mifflin-St Jeor × fator de atividade (3 dias 1,45; 4–5 dias 1,55; 6 dias 1,7); +12% na base/crescimento, −20% na definição; proteína 2,0 g/kg (2,2 na definição); gordura 0,9 g/kg; carboidrato completa.
- Tribulus: evidência fraca para músculo e testosterona em homens saudáveis; dizer isso com respeito, sem proibir.
- Pré-treino tem cafeína: aviso gentil por causa da ansiedade e do sono, nunca depois das 14h.

## Tarefas

### D1: Alimentos, metas e cardápio (domínio)
- Create: `assets/dieta/alimentos.json` (id, nome, categoria, kcal/P/C/G por 100 g, unidade opcional, "serve"), `tool/build_foods.py`, `lib/domain/diet.dart`
- Produces: `Food`, `FoodCatalog`, `MacroTargets targetsFor(Profile, PhaseInfo)`, `List<MealPlan> buildMenu({profile, targets, pantry, meals, isTrainingDay, day})`, `MealPlan {minute, title, items: [(Food, grams)]}`, totais.
- Testes: metas do Kaio (≈2.980 kcal, 145 g P, 65 g G); cardápio só com frango, ovo, carne, arroz, tomate e whey usa só esses; proteína do dia dentro de ±10% e calorias ±5%; pré-treino sem carboidrato rápido vira dica; alimentos excluídos nunca aparecem; frango e carne revezam entre almoço e jantar.

### D2: Suplementos (domínio)
- Create: `assets/dieta/suplementos.json`, `lib/domain/supplements.dart`
- Produces: `Supplement {id, nome, serve, dose, quando (slot), frequencia, evidencia, cuidado, sugestao}`, slots (`preTreino`, `posTreino`, `cafe`, `almoco`, `jantar`, `antesDeDormir`, `qualquerHora`), suplemento próprio (nome, dose, slot), `supplementEvents(...)` para o Meu dia.
- Testes: creatina todo dia; pré-treino só em dia de treino, 30 min antes; whey depois do treino; suplemento próprio aparece no horário escolhido; catálogo tem tribulus com evidência fraca e sugestões marcadas "só se quiser".

### D3: Estado do app
- Modify: `lib/app_state.dart`. Despensa e suplementos salvos em configurações; "Tomei" por dia; Meu dia e notificações usam o cardápio (subtítulo da refeição) e os suplementos do Kaio.
- Testes: padrão do Kaio (frango, ovo, carne vermelha, arroz, tomate, whey; creatina, whey, pré-treino, tribulus); salvar e recarregar; refeição no Meu dia mostra os alimentos.

### D4: Telas
- Create: `lib/ui/diet/diet_screen.dart`, `pantry_screen.dart`, `supplements_screen.dart`, `info_sheet.dart`
- Dieta: metas, cardápio de hoje, "Meus alimentos", suplementos de hoje com "Tomei", explicação ao tocar; Suplementos: os meus, sugestões "só se quiser", criar o meu.
- Testes: aba Dieta mostra metas e refeições; tocar num alimento explica para que serve; adicionar sugestão e criar suplemento próprio; marcar "Tomei".
