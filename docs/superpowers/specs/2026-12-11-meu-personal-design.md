# Meu Personal: projeto do app

Data: 11/12/2026 · Dono: Kaio · Plataforma: Android (APK)

Telas aprovadas (exemplos visuais): https://claude.ai/artifact/PL3d3es4yYWACphpmpVTyT

## 1. O que é e por quê

Um personal trainer no bolso, feito só para o Kaio. O objetivo dele é **ficar bombado em 1 ano** (hipertrofia), treinando em **academia**, cedo, antes do trabalho (começa às 09:00). O app tem que ensinar a treinar, montar e acompanhar o treino, a alimentação, os suplementos e a rotina do dia (sono incluído), e lembrar de tudo por notificação.

Ele quer que o app pareça **dele**: chama pelo nome ("Bom dia, Kaio"), é moderno, bonito, organizado e bem espaçado.

## 2. Objetivos

- Plano de 1 ano em fases, gerado a partir de um questionário, que evolui sozinho (carga, calorias).
- Treino **pesado** de hipertrofia, com foco escolhido pelo usuário (até 3 grupos musculares).
- Ensinar cada exercício/máquina: fotos reais, nome, ajuste, passo a passo, erros comuns, séries, reps, descanso.
- Dieta separada por refeição e horário, com quantidades em gramas e troca de alimentos.
- Suplementos: o que comprar, dose, horário, frequência semanal, aviso de fim de estoque.
- Marcar presença (fui/faltei) com calendário e frequência.
- "Meu dia": horário de acordar, dormir, treinar, comer, montado em volta do horário da academia e do trabalho.
- Notificações no celular.
- **Mente**: ajudar o Kaio a ficar mais calmo, paciente e menos ansioso, e a trabalhar a dependência emocional (de pessoas, do namorado), com motivação ligada ao treino.
- **Tudo grátis e offline.**

## 3. Fora do escopo (não-objetivos)

- Inteligência artificial (o usuário recusou qualquer coisa paga). O "personal" é feito de regras fixas.
- Conta, login, nuvem, sincronização entre aparelhos.
- iPhone, Play Store, compartilhar com outras pessoas.
- Treino em casa (só academia).
- Orientação médica ou terapia: o app mostra sugestões gerais e indica médico, nutricionista e psicólogo. A área Mente apoia, não substitui terapia.

## 4. O que faria o app ser um fracasso (mesmo funcionando)

- Precisar de internet para funcionar na academia.
- Perder os dados do usuário (por exemplo, ao instalar uma atualização).
- Mandar carga pesada sem antes ensinar a técnica (risco de lesão).
- Tom frio, julgador ou de "coach" agressivo na área Mente; ou conteúdo que trate ansiedade como frescura.
- Visual bagunçado, apertado ou genérico; texto cortado; espaçamento irregular.
- Ser chato de usar no meio do treino (muitos toques para marcar uma série).

## 5. Restrições

- Só Android; entregue como APK instalado manualmente.
- Custo zero: nenhuma API paga, nenhum serviço pago.
- O APK é gerado pelo **GitHub Actions** no repositório do usuário (o ambiente onde o código é escrito não baixa o Android SDK).
- Atualizações precisam instalar **por cima** da versão anterior sem apagar dados: todas as versões são assinadas com a **mesma chave**, guardada como segredo do repositório.
- Idioma: português do Brasil.
- Celular alvo: Samsung Galaxy M23 (Android 12 ou mais novo, One UI). O app suporta Android 8+.
- iPhone fica fora: instalar sem a App Store exige conta paga da Apple (US$ 99/ano) ou reinstalar a cada 7 dias por um Mac. Flutter deixa a porta aberta se um dia ele quiser.

## 6. Abordagens consideradas

| Abordagem | Prós | Contras |
|---|---|---|
| **Flutter** (escolhida) | Reproduz o visual exato aprovado; ótimo offline; notificações locais maduras; build simples no GitHub Actions | App um pouco maior |
| React Native (Expo) | Também multiplataforma | Mais peças externas, build em nuvem do Expo ou configuração manual; menos fiel ao desenho detalhado |
| Kotlin nativo (Compose) | O mais "Android" | Mais código e mais lento para iterar; sem ganho real aqui |

Escolha do Claude, aceita pelo usuário: **Flutter**. Também foi considerado e **rejeitado** pelo usuário: IA (Claude) acoplada, porque é paga.

## 7. Decisões do usuário

- Nome do app: **Meu Personal**.
- Visual: **Estilo A, "Energia"**: fundo escuro, destaque verde-limão.
- Treino pesado, em academia, ensinando a usar as máquinas com exemplos ilustrados.
- Escolher até 3 focos; os dele hoje são **glúteos, abdômen (trincar) e peitoral**. Treina o corpo todo, com mais ênfase nos focos.
- Marcar "fui"/"faltei".
- Rotina do dia com horário de dormir e acordar, academia cedo, trabalho às 09:00.
- Notificações.
- Área **Mente**: motivação, ansiedade, dependência emocional, calma e paciência.
- Celular: **Samsung Galaxy M23**. iPhone 11 fica fora (ver seção 5).
- Plano baseado em regras (sem IA), gratuito.

## 8. Identidade visual (do Estilo A)

- Cores: fundo `#0E0F12`, cartão `#17181D`, cartão secundário `#26272D`, linhas `#2A2B31`, destaque `#C6F432`, texto `#F4F4F5`, texto secundário `#A1A1AA` / `#D4D4D8`, alerta/falta `#7F1D1D` com texto `#FECACA`, aviso de erro `#2A1414` com título `#FCA5A5`.
- Fontes: **Space Grotesk** (títulos e números grandes) e **Inter** (texto). Embutidas no app (sem baixar da internet).
- Cantos: cartões 18–20 px, botões 12–14 px, chips 99 px.
- Espaçamento: margem lateral 20, entre blocos 16, dentro dos cartões 16. Toques ≥ 44 px.
- Barra inferior com 5 abas: **Hoje, Treino, Dieta, Mente, Progresso**. Suplementos fica dentro de Dieta (segunda aba interna "Suplementos"). Decisão do Claude, para dar lugar à Mente.
- Seguir as telas aprovadas no link acima como referência fiel.

## 9. Telas

1. **Questionário inicial** (primeiro uso; pode refazer em Ajustes): nome, idade, sexo, altura, peso, experiência (iniciante/intermediário/avançado), dias por semana (3–6), tempo por treino (45/60/90 min), focos (até 3), horário da academia, horário de início do trabalho, número de refeições (4–6), alimentos que não come, orçamento (econômico/normal).
2. **Hoje**: saudação com nome, fase e semana (ex.: "Fase 1 · Base · Semana 3 de 52"), barra do ano, sequência de dias, cartão do treino do dia com "Começar treino", próxima refeição, calorias do dia, suplementos pendentes. Acesso a Presença e Meu dia.
3. **Presença**: botões "Fui treinar"/"Faltei" do dia, calendário do mês (fui/faltei/descanso), toque num dia passado para corrigir, totais do mês (treinos, faltas, % de frequência).
4. **Treino do dia / em andamento**: lista de exercícios; para cada série, carga e repetições pré-preenchidas, um toque marca feita (com campo para corrigir reps/carga); cronômetro de descanso automático com "Pular"; aviso de progressão ("fez 10 em todas, na próxima sobe para 170 kg"); botão "Trocar exercício" (equivalente para o mesmo músculo); link "Como usar".
5. **Como usar (exercício/máquina)**: foto da posição de baixo e de cima (alternar), nome, equipamento, séries×reps, descanso, carga atual, músculos, ajuste da máquina, passo a passo, erros comuns.
6. **Biblioteca de exercícios**: busca e filtro por músculo e equipamento; abre a tela "Como usar".
7. **Meus focos**: escolher até 3 grupos; mostra como o plano muda (frequência, séries por semana, principais exercícios); aviso sobre abdômen trincado depender da fase de definição; botão "Salvar e refazer meu plano".
8. **Dieta**: meta do dia (kcal, proteína, carbo, gordura) com progresso; refeições com horário, alimentos e gramas; "Comi" para marcar; "Trocar alimento".
9. **Suplementos**: lista de hoje com "Tomei"; grade da semana; lista de compras com duração estimada de cada pote; aviso de saúde.
10. **Meu dia**: escolher horário da academia; mostra acordar/dormir; linha do tempo do dia; configurações de notificações (liga/desliga por tipo) com exemplo.
11. **Progresso**: peso semanal (registro + gráfico), evolução de carga nos principais exercícios, frequência, fotos de progresso opcionais (ficam só no celular).
12. **Mente**: "Como você está agora?" (5 níveis: muito ansioso, ansioso, ok, calmo, ótimo) com resposta acolhedora para cada um; respiração quadrada guiada (4-4-4-4, 2 min, com animação e vibração leve); frase do dia; desafio do dia (autonomia, paciência, autocuidado); diário rápido; gráfico de 7 dias com ansiedade marcada × dias com treino; textos curtos para ler; cartão fixo de ajuda (psicólogo, clínicas-escola de psicologia, CVV 188, 24 h, grátis).
13. **Ajustes**: refazer questionário, horários, cópia de segurança (exportar/importar arquivo), sobre/aviso de saúde.

## 10. Regras do "personal" (o cérebro sem IA)

### 10.1 Fases do ano (52 semanas, contadas a partir do início)
- **Base**, semanas 1–12: técnica e força. Semanas 1–2 com cargas leves ("sobrando 3 repetições"); depois carga normal.
- **Crescimento**, semanas 13–39: mais volume, dieta com superávit.
- **Definição**, semanas 40–52: na semana 39 o app pergunta se quer definir ou seguir crescendo. Na definição: déficit calórico, mantém treino pesado.
- **Semana leve (deload)** a cada 8 semanas: metade das séries, mesma carga.

### 10.2 Divisão de treino por dias por semana
- 3 dias: corpo inteiro A/B/C.
- 4 dias: superiores/inferiores ×2.
- 5 dias: superiores, inferiores, empurrar, puxar, pernas+glúteos.
- 6 dias: empurrar/puxar/pernas ×2.
- Dias de treino fixos escolhidos no questionário (padrão: segunda a sexta para 5 dias).

### 10.3 Volume e focos
- Músculo sem foco: ~10 séries/semana.
- Músculo em foco: 14–16 séries/semana, frequência 2–3× (abdômen até 4×), exercícios do foco vêm primeiro no treino.
- Tempo do treino respeita o tempo escolhido; se não couber, corta acessórios de músculos sem foco primeiro.

### 10.4 "Pesado" e progressão
- Básicos (agachamento, supino, terra/stiff, remada, desenvolvimento, elevação pélvica): 4 × 6–8, descanso 2:30.
- Acessórios/máquinas: 3 × 8–12, descanso 1:30; isoladores pequenos (lateral, panturrilha, abdômen): 3–4 × 12–15, descanso 1:00.
- **Dupla progressão**: bateu o topo da faixa em todas as séries → sobe a carga no próximo treino (+2,5 kg membros superiores, +5 kg inferiores; em máquina, o menor passo da máquina). Ficou abaixo do mínimo da faixa em 2 treinos seguidos → reduz 10%.
- Primeira vez num exercício: o app pede para escolher uma carga em que faça o topo da faixa "com 2 sobrando" e guarda.

### 10.5 Faltas
- "Faltei" → o treino do dia passa para o próximo dia livre da semana. Se a semana acabar, ele é descartado e a semana seguinte começa normal. Sequência zera.

### 10.6 Calorias e macros
- Gasto basal: Mifflin-St Jeor. Gasto total: basal × fator de atividade (3 dias 1,45; 4–5 dias 1,55; 6 dias 1,7).
- Crescimento/Base: +12% de calorias. Definição: −20%.
- Proteína 2,0 g/kg (2,2 na definição); gordura 0,9 g/kg; carboidrato completa.
- **Ajuste automático** com pesagem semanal: no crescimento, se ganhar < 0,1 kg/semana por 2 semanas → +150 kcal; se > 0,6 kg/semana → −150 kcal. Na definição, se não perder em 2 semanas → −150 kcal.

### 10.7 Montagem do cardápio
- Tabela de alimentos brasileiros comuns com macros por 100 g (base: Tabela TACO), categorizados (proteína, carboidrato, gordura, fruta, legume, laticínio).
- Modelos de refeição por tipo (café, lanche, almoço, pré-treino, pós-treino, jantar), com porções ajustadas para bater a meta do dia (tolerância ±5%).
- Respeita "alimentos que não come" e orçamento (econômico prioriza ovo, frango, carne moída, arroz, feijão, aveia, banana).
- **Trocar alimento**: mesma categoria, quantidade recalculada para a mesma proteína (ou carboidrato, conforme a categoria).
- Horários das refeições vêm do "Meu dia".

### 10.8 Suplementos
- Creatina monohidratada 5 g/dia, todo dia (inclusive descanso), qualquer horário.
- Whey 30 g após o treino nos dias de treino, ou em qualquer dia em que a proteína planejada da dieta não bata a meta.
- Cafeína opcional, 200 mg, 30 min antes do treino (desligada por padrão).
- Estoque: o usuário informa o tamanho do pote ao comprar; cada "Tomei" desconta a dose; aviso quando faltar ≤ 7 dias.

### 10.9 Meu dia
- Acordar = academia − 45 min. Dormir = acordar − 8 h. Desligar telas = dormir − 30 min.
- Pré-treino leve = acordar + 15 min; café da manhã + whey = fim do treino + ~15 min; depois do início do trabalho, refeições a cada ~3 h; jantar ≥ 1 h antes de dormir.
- Dias de descanso: mesmo horário de acordar e dormir (constância); sem bloco de treino.

### 10.10 Notificações (locais, sem internet)
- Acordar, treino (15 min antes), cada refeição, suplementos, hora de dormir (30 min antes), pesagem semanal, estoque acabando.
- Cada tipo pode ser desligado. Mensagens usam o nome ("Bora, Kaio!").
- Reagendar após reiniciar o celular.

### 10.11 Mente
- Check-in de humor: pedido 1× por dia (notificação opcional) e oferecido ao terminar o treino ("Como você está agora?"), para o gráfico mostrar o efeito do treino.
- Muito ansioso/ansioso → sugere a respiração na hora.
- Frases do dia e desafios: banco de ~90 frases e ~60 desafios escritos em português, em 4 temas (ansiedade, dependência emocional/autonomia, paciência, disciplina no treino), sem repetir antes de passar por todos; tom acolhedor e direto, nunca julgador.
- Textos para ler: ~12 textos curtos (3 min) escritos para o app, sobre: por que o exercício reduz ansiedade, dependência emocional, paciência, o que fazer numa crise de ansiedade, sono e humor, autoestima e corpo.
- Diário e humor ficam só no celular. Notificação de motivação opcional antes do treino.
- Cartão de ajuda sempre visível no fim da tela; se marcar "muito ansioso" 3 dias seguidos, o app sugere com carinho procurar um psicólogo.

## 11. Exercícios e fotos

- Fonte: **free-exercise-db** (github.com/yuhonas/free-exercise-db), domínio público (Unlicense), ~880 exercícios com 2 fotos cada.
- O app usa uma **seleção de ~120 exercícios** de academia (máquinas, polia, barra, halteres), com nome, passo a passo, ajuste e erros comuns **traduzidos/escritos em português**, e fotos **embutidas** no app (offline).
- Cada exercício tem: grupo principal, secundários, equipamento, tipo (básico/acessório/isolador) e lista de equivalentes para "Trocar exercício".

## 12. Dados

- Tudo salvo no celular (banco local). Nada sai do aparelho.
- Cópia de segurança: exportar/importar um arquivo, para não perder o ano se trocar de celular.

## 13. Entrega

- Repositório no GitHub do usuário (ex.: `meu-personal`).
- GitHub Actions gera o APK assinado a cada versão e publica em "Releases", de onde o usuário baixa no celular.
- Etapas:
  - **v1**: questionário, Hoje, Treino (com progressão e descanso), Como usar + biblioteca, Presença, Meu dia + notificações, Mente (humor, respiração, frase e desafio do dia, diário, cartão de ajuda).
  - **v2**: Dieta, Suplementos, Focos, Mente completa (gráfico, textos para ler).
  - **v3**: Progresso (gráficos, fotos), cópia de segurança, polimento.

## 14. Decisões tomadas pelo Claude (o usuário pode mudar)

- **Nível de experiência** muda o plano: iniciante tem 4 semanas leves (em vez de 2) e 20% menos séries na fase Base; intermediário segue as regras acima; avançado tem 10% mais séries a partir do Crescimento.
- **Refazer questionário / focos** não apaga nada: mantém a contagem de semanas, cargas, histórico, presença e sequência. Só o plano das próximas semanas é refeito.
- **Depois da semana 52**: começa o "Ano 2" com nova fase de Crescimento (o app pergunta antes). Se na semana 39 ele escolher seguir crescendo, as semanas 40–52 viram Crescimento.
- **Chave de assinatura**: o Claude gera a chave, guarda como segredo do repositório e entrega uma cópia ao usuário para guardar (ex.: Google Drive). O usuário cria o repositório e dá acesso.
- **Pesagem semanal** já entra na v1 (um campo no Hoje às segundas), porque a dieta da v2 depende dela.
- **Celular**: Android 8 ou mais novo, testado pensando no Galaxy M23. Pedir as permissões de notificação e de alarme exato, e mostrar um guia da Samsung para tirar o app de "Apps em suspensão" / colocar como "Sem restrições" na bateria, senão os lembretes falham.

## 15. Deixado para quem constrói

- Estrutura do código, bibliotecas Flutter (banco local, notificações, gráficos), gerenciamento de estado.
- Seleção exata dos ~120 exercícios e textos em português.
- Tabela de alimentos e modelos de refeição exatos.
- Ícone do app (no Estilo A, com o nome "Meu Personal").
- Detalhes de animação e microinterações, desde que sigam o visual aprovado.
