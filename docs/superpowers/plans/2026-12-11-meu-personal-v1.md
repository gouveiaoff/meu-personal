# Meu Personal v1: plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Entregar a v1 do app Android "Meu Personal" (APK assinado gerado no GitHub Actions) com questionário, Hoje, Treino com progressão, Como usar + Biblioteca, Presença, Meu dia + notificações e Mente (v1).

**Architecture:** App Flutter. Todas as regras do "personal" ficam em Dart puro em `lib/domain/` (sem Flutter, 100% testadas). Dados locais em SQLite (`sqflite`) atrás de um repositório. Um `AppState` (`ChangeNotifier` + `provider`) liga domínio, dados e telas. Notificações locais com `flutter_local_notifications`. O APK é gerado e assinado no GitHub Actions; aqui no ambiente rodam `flutter analyze` e `flutter test`.

**Tech Stack:** Flutter 3.50.3 (Dart 3.14.3), provider, sqflite, sqflite_common_ffi (testes), path, flutter_local_notifications, timezone, flutter_timezone, permission_handler, intl. Usar as versões estáveis mais recentes dos pacotes no `flutter pub add`.

**Spec:** `docs/superpowers/specs/2026-12-11-meu-personal-design.md` (seções 8–14). Telas de referência: https://claude.ai/artifact/PL3d3es4yYWACphpmpVTyT

## Global Constraints

- Android only, minSdk 26 (Android 8), alvo principal Samsung Galaxy M23. applicationId `app.meupersonal`. Nome exibido: **Meu Personal**.
- Tudo offline e grátis: nenhuma chamada de rede no app; fontes e fotos embutidas como assets.
- Textos da interface em português do Brasil; identificadores de código em inglês.
- Cores (spec §8): fundo `#0E0F12`, cartão `#17181D`, cartão secundário `#26272D`, linhas `#2A2B31`, destaque `#C6F432`, texto `#F4F4F5`, secundário `#A1A1AA`/`#D4D4D8`, falta `#7F1D1D` + `#FECACA`, erro `#2A1414` + `#FCA5A5`.
- Fontes: Space Grotesk (títulos/números) e Inter (texto), TTF estáticos OFL baixados dos repositórios oficiais no GitHub.
- Espaçamento: margem lateral 20, entre blocos 16, padding de cartão 16; cantos cartão 18–20, botão 12–14, chip 99; alvo de toque ≥ 44.
- Abas: **Hoje, Treino, Dieta, Mente, Progresso**. Na v1, Dieta mostra "Chega na versão 2"; Progresso contém Presença e pesagens.
- Toda versão é assinada com a mesma chave; o CI **falha** se a chave não estiver nos segredos (nunca assina com chave de debug).
- O app chama o usuário pelo nome do perfil em saudações e notificações.

## Review Focus

1. **Horários extremos no Meu dia**: academia 05:00 → acordar 04:15, dormir 20:15; a ordem da linha do tempo começa no acordar mesmo quando dormir "vira o dia". Teste na Task 5.
2. **Academia que não termina antes do trabalho**: o questionário recusa academia + duração + 15 min > início do trabalho, com mensagem clara. Teste na Task 5 (`validateSchedule`) e uso na Task 10.
3. **Virada de dia e contagem de semanas**: semana calculada por data (sem hora), para abrir o app às 00:05 não pular nem repetir semana. Teste na Task 2.
4. **Registro de série inválido**: repetições fora de 0–50 ou carga fora de 0–500 kg são recusadas; 0 repetições conta como série abaixo do mínimo. Teste na Task 4.
5. **Notificações com permissão negada ou após reiniciar**: sem alarme exato, agenda inexato; horários já passados hoje não são agendados; após reboot, o receiver do plugin reagenda. Teste na Task 7 (`planNotifications`).

---

### Task 1: Projeto, tema, fontes e CI que gera o APK assinado

**Files:**
- Create: projeto Flutter em `/home/user/meu-personal` (`flutter create --org app --project-name meu_personal --platforms android .`)
- Create: `lib/ui/theme.dart`, `lib/main.dart`, `assets/fonts/*`, `.github/workflows/build-apk.yml`, `android/key.properties` (ignorado), `.gitignore` (adicionar `*.jks`, `android/key.properties`)
- Modify: `android/app/build.gradle(.kts)` (applicationId, minSdk 26, signingConfig release lendo `key.properties`), `android/app/src/main/AndroidManifest.xml` (label "Meu Personal")
- Test: `test/theme_test.dart`

**Interfaces:**
- Produces: `class AppColors` com constantes `bg, card, card2, line, accent, text, muted, muted2, missBg, missText, errorBg, errorTitle`; `ThemeData buildTheme()`; `TextStyle display(double size, {FontWeight weight})` (Space Grotesk); família padrão Inter.

- [ ] **Step 1:** Instalar Flutter 3.50.3 em `/opt/flutter` a partir de `storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.50.3-stable.tar.xz`; `flutter --version` mostra 3.50.3.
- [ ] **Step 2:** Criar o projeto, adicionar os pacotes do Tech Stack, baixar as fontes (Inter 400/500/600/700, Space Grotesk 500/700) e declarar em `pubspec.yaml`.
- [ ] **Step 3: Teste que falha** `test/theme_test.dart`: `buildTheme().scaffoldBackgroundColor == Color(0xFF0E0F12)`; `buildTheme().colorScheme.primary == Color(0xFFC6F432)`; `display(28).fontFamily == 'SpaceGrotesk'`.
- [ ] **Step 4:** Implementar `theme.dart` e um `main.dart` mínimo que abre uma tela escura com "Meu Personal".
- [ ] **Step 5:** `flutter test` e `flutter analyze` sem erros.
- [ ] **Step 6:** Gerar a chave: `keytool -genkeypair -v -keystore /home/user/meu-personal-chave/meu-personal.jks -alias meupersonal -keyalg RSA -keysize 2048 -validity 10000` (fora do repositório), com senha aleatória forte salva em `/home/user/meu-personal-chave/LEIA-guarde-isto.txt`.
- [ ] **Step 7:** Workflow `build-apk.yml`: dispara em push na `main`, em tags `v*` e manual. Passos: checkout, Java 17, `subosito/flutter-action` com `flutter-version: 3.50.3`, `flutter pub get`, `flutter analyze`, `flutter test`, falha com mensagem "Faltam os segredos da chave de assinatura" se `ANDROID_KEYSTORE_BASE64` estiver vazio, decodifica a chave e escreve `key.properties` a partir de `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` e `ANDROID_KEY_PASSWORD`, `flutter build apk --release`, sobe o artefato `meu-personal-apk`, e em tag cria a Release com o APK (`permissions: contents: write`).
- [ ] **Step 8:** Commit: `chore: projeto Flutter, tema Estilo A e build do APK assinado`.

### Task 2: Perfil e fases do ano

**Files:**
- Create: `lib/domain/profile.dart`, `lib/domain/phase.dart`
- Test: `test/domain/phase_test.dart`, `test/domain/profile_test.dart`

**Interfaces:**
- Produces:
  - `enum Experience { iniciante, intermediario, avancado }`, `enum Sex { masculino, feminino }`
  - `enum Muscle { gluteos, abdomen, peitoral, costas, ombros, bracos, coxas, panturrilha }` com `String get label` ("Glúteos", "Abdômen", "Peitoral", "Costas", "Ombros", "Braços", "Coxas", "Panturrilha")
  - `class Profile { String name; int age; Sex sex; int heightCm; double weightKg; Experience experience; Set<int> trainingWeekdays /*1=seg..7=dom*/; int sessionMinutes /*45|60|90*/; List<Muscle> focuses /*≤3*/; int gymMinute; int workMinute; int mealsPerDay /*4..6*/; List<String> excludedFoods; bool budget; DateTime startDate; }` com `toJson()`, `Profile.fromJson`, `copyWith`
  - `enum Phase { base, crescimento, definicao }`, `enum CutChoice { undecided, definir, crescer }`
  - `class PhaseInfo { int year; int week /*1..52*/; Phase phase; bool isDeload; bool isTechniqueWeek; }`
  - `PhaseInfo phaseFor({required DateTime start, required DateTime today, required Experience experience, required CutChoice cutChoice})`
  - `int daysBetweenDates(DateTime a, DateTime b)`: diferença em dias de calendário, ignorando a hora

- [ ] **Step 1: Testes que falham** (`start = DateTime(2026,12,10)`):
  - hoje = start → `year 1, week 1, base, isTechniqueWeek true`.
  - `start + 84 dias` → `week 13, crescimento`.
  - `start + 7*7 dias` → `week 8, isDeload true`; week 9 → `false`.
  - `start + 364 dias` → `year 2, week 1, crescimento`, `isTechniqueWeek false`.
  - week 40 com `CutChoice.definir` → `definicao`; com `undecided` ou `crescer` → `crescimento`.
  - week 3: iniciante → `isTechniqueWeek true`; intermediario → `false`; iniciante week 5 → `false`.
  - `start = DateTime(2026,12,10,23,50)` e `today = DateTime(2026,12,17,0,5)` → week 2 (Review Focus 3).
  - `Profile` faz ida e volta pelo JSON igual ao original.
- [ ] **Step 2:** Rodar `flutter test test/domain` e ver falhar.
- [ ] **Step 3:** Implementar: week = `daysBetweenDates(start,today) ~/ 7`; `year = week0 ~/ 52 + 1`; `week = week0 % 52 + 1`; base 1–12, crescimento 13–39, 40–52 conforme `cutChoice` (só no ano 1; no ano 2+ as semanas 1–12 também são crescimento); deload quando `week % 8 == 0`; semana de técnica só no ano 1, até a semana 2 (iniciante até a 4).
- [ ] **Step 4:** Testes passam.
- [ ] **Step 5:** Commit: `feat(domínio): perfil e fases do ano`.

### Task 3: Catálogo de exercícios (dados em português + fotos)

**Files:**
- Create: `lib/domain/exercise.dart`, `assets/exercises/catalog.json`, `assets/exercises/img/<id>/0.jpg|1.jpg`, `tool/fetch_exercise_images.py`
- Test: `test/domain/catalog_test.dart`

**Interfaces:**
- Produces:
  - `enum Equipment { maquina, polia, barra, halteres, pesoCorporal }` com `label`
  - `enum ExerciseKind { basico, acessorio, isolador }`
  - `class Exercise { String id; String sourceId; String name; Muscle primary; List<Muscle> secondary; Equipment equipment; ExerciseKind kind; String setup; List<String> steps; List<String> mistakes; List<String> images /*asset paths*/; List<String> equivalents /*ids*/; double loadStepKg; }`
  - `class ExerciseCatalog { factory ExerciseCatalog.fromJson(String json); Exercise byId(String id); List<Exercise> forMuscle(Muscle m); List<Exercise> all; }`
  - `Future<ExerciseCatalog> loadCatalog()` (lê o asset)

- [ ] **Step 1: Testes que falham** em `catalog_test.dart` (lendo o arquivo real `assets/exercises/catalog.json`):
  - pelo menos 110 exercícios; ids únicos.
  - cada `Muscle` tem ≥ 6 exercícios com `primary` nele; peitoral, costas, coxas, glúteos e ombros têm ≥ 1 `basico`.
  - glúteos inclui os ids `elevacao_pelvica_barra`, `agachamento_bulgaro`, `stiff_barra` e `abducao_maquina`; abdômen inclui `abdominal_polia`, `elevacao_pernas_barra` e `prancha`; coxas inclui `leg_press_45`, `agachamento_livre` e `cadeira_extensora`.
  - todo `equivalents` aponta para ids existentes com o mesmo `primary`; cada exercício tem ≥ 1 equivalente.
  - cada exercício tem `steps.length >= 3`, `mistakes.length >= 2`, `setup` não vazio e os 2 arquivos de imagem existem.
  - `loadStepKg`: 5.0 para coxas/glúteos com barra ou máquina, 2.5 para os demais (exceto `pesoCorporal` = 0).
- [ ] **Step 2:** Ver falhar.
- [ ] **Step 3:** Escrever `catalog.json`. Cada entrada mapeia `sourceId` para um id real do `dist/exercises.json` do free-exercise-db (domínio público) e tem nome, ajuste, passos e erros comuns **escritos em português**, curtos e práticos, no tom das telas aprovadas. Priorizar máquinas, polias, barras e halteres comuns em academias brasileiras.
- [ ] **Step 4:** `tool/fetch_exercise_images.py <catalog> <saída>` baixa `exercises/<sourceId>/0.jpg` e `1.jpg` de `raw.githubusercontent.com/yuhonas/free-exercise-db/main/` e falha listando cada `sourceId` sem imagem. Rodar o script e corrigir os ids que falharem.
- [ ] **Step 5:** Implementar `exercise.dart` e registrar os assets.
- [ ] **Step 6:** Testes passam. Commit: `feat(conteúdo): catálogo de exercícios em português com fotos`.

### Task 4: Gerador de treino e progressão de carga

**Files:**
- Create: `lib/domain/workout_plan.dart`, `lib/domain/progression.dart`
- Test: `test/domain/workout_plan_test.dart`, `test/domain/progression_test.dart`

**Interfaces:**
- Consumes: `Profile`, `PhaseInfo`, `Muscle`, `ExerciseCatalog`, `Exercise` (Tasks 2–3)
- Produces:
  - `class PlannedExercise { String exerciseId; int sets; int repMin; int repMax; int restSeconds; }`
  - `class SessionPlan { String id /*'A','B',...*/; String title; List<Muscle> muscles; List<PlannedExercise> exercises; }`
  - `List<SessionPlan> buildSessions({required Profile profile, required PhaseInfo phase, required ExerciseCatalog catalog})`
  - `int estimateMinutes(SessionPlan s)`: 45 s por série + descanso de cada série + 1 min por exercício
  - `class SetLog { String exerciseId; DateTime date; int setIndex; double loadKg; int reps; }`
  - `String? validateSetInput({required String reps, required String load})`: `null` se ok, senão uma mensagem em português
  - `class LoadDecision { double loadKg; int missStreak; bool increased; bool decreased; }`
  - `LoadDecision nextLoad({required List<SetLog> lastSession, required PlannedExercise plan, required Exercise exercise, required double currentLoad, required int missStreak})`

Regras (spec §10.2–10.4 e §14):
- Divisão por número de dias: 3 → A/B/C corpo inteiro; 4 → Superiores/Inferiores ×2; 5 → Superiores, Inferiores, Empurrar, Puxar, Pernas + Glúteos; 6 → Empurrar/Puxar/Pernas ×2. Superiores = peitoral, costas, ombros, braços, abdômen; Inferiores = glúteos, coxas, panturrilha, abdômen; Empurrar = peitoral, ombros, braços; Puxar = costas, braços, abdômen; Pernas = glúteos, coxas, panturrilha, abdômen.
- Séries por semana: músculo sem foco 10; com foco 15. Abdômen em foco entra em até 4 sessões. Iniciante na fase base: ×0,8 (arredondado). Avançado a partir do crescimento: ×1,1. Deload: ×0,5. As séries são repartidas igualmente entre as sessões que têm o músculo.
- Faixas: `basico` 4 séries, 6–8, descanso 150 s; `acessorio` 3 séries, 8–12, 90 s; `isolador` 3 séries, 12–15, 60 s (o último exercício pode ficar com 2 séries).
- Escolha: para cada músculo, `basico` primeiro, depois `acessorio`, depois `isolador`, rodando a lista pelo índice da sessão para variar entre sessões. Músculos em foco vêm primeiro na sessão.
- Tempo: se `estimateMinutes > sessionMinutes`, remove primeiro isoladores e acessórios de músculos sem foco (do fim para o começo), depois tira 1 série dos exercícios sem foco. Nunca remove o último exercício de um músculo.

- [ ] **Step 1: Testes que falham** (`workout_plan_test.dart`, catálogo real):
  - 5 dias → 5 sessões com títulos `Superiores`, `Inferiores`, `Empurrar`, `Puxar` e `Pernas + Glúteos`.
  - focos glúteos, abdômen e peitoral, 5 dias, intermediário, crescimento: total de séries semanais de glúteos 15±1, peitoral 15±1, costas 10±1; abdômen aparece em 4 sessões.
  - toda sessão tem `estimateMinutes <= sessionMinutes` para 45, 60 e 90 min (3 focos).
  - deload → total de séries é metade (±2) da semana normal.
  - na sessão com glúteos em foco, o primeiro exercício treina glúteos.
  - todos os `basico` têm `repMin 6`, `repMax 8`, `restSeconds 150`.
- [ ] **Step 2: Testes que falham** (`progression_test.dart`), com plano 4×8–10 no leg press (`loadStepKg 5`):
  - reps [10,10,10,10] com 160 → 165, `increased true`, `missStreak 0`.
  - reps [10,9,10,8] → 160, sem mudança.
  - reps [10,7,8,8] com `missStreak 0` → 160, `missStreak 1`; de novo com `missStreak 1` → 144, `decreased true`, `missStreak 0`.
  - `validateSetInput(reps:'', load:'40')` → mensagem; `reps:'51'` → mensagem; `load:'-5'` → mensagem; `load:'40,5'` (vírgula) → `null`.
  - reps [0,0,0,0] conta como abaixo do mínimo.
- [ ] **Step 3:** Ver falhar; implementar; testes passam. A carga reduzida é arredondada para baixo em 0,5 kg.
- [ ] **Step 4:** Commit: `feat(domínio): gerador de treino por focos e progressão dupla`.

### Task 5: Agenda da semana, presença e Meu dia

**Files:**
- Create: `lib/domain/attendance.dart`, `lib/domain/day_plan.dart`
- Test: `test/domain/attendance_test.dart`, `test/domain/day_plan_test.dart`

**Interfaces:**
- Consumes: `Profile`, `SessionPlan`
- Produces:
  - `enum DayStatus { fui, faltei }` (ausência na tabela = sem marcação)
  - `class ScheduledDay { DateTime date; String? sessionId; DayStatus? status; }`
  - `List<ScheduledDay> scheduleWeek({required DateTime monday, required List<String> sessionIds, required Set<int> trainingWeekdays, required Map<DateTime, DayStatus> marks})`
  - `int streak({required DateTime today, required List<ScheduledDay> history})`
  - `class MonthStats { int fui; int faltei; int frequencyPercent; }` e `MonthStats monthStats(Map<DateTime, DayStatus> marks, int year, int month)`
  - `enum EventKind { acordar, preTreino, treino, refeicao, suplemento, trabalho, telas, dormir }`
  - `class DayEvent { int minute /*0..1439*/; EventKind kind; String title; String subtitle; }`
  - `List<DayEvent> buildDay({required Profile profile, required bool isTrainingDay, String? sessionTitle})`, ordenado a partir do acordar
  - `String? validateSchedule({required int gymMinute, required int sessionMinutes, required int workMinute})`
  - `String formatMinute(int minute)`, por exemplo `"05:15"`, com módulo de 1440

Regras:
- Fila de treinos: as sessões são consumidas em ordem. Um dia entra na agenda se é dia de treino, ou se a fila tem mais treinos do que os dias de treino que ainda restam na semana depois dele. "Faltei" mantém o treino na fila; "fui" consome; um "fui" num dia de descanso também consome. O que sobrar no domingo é descartado.
- Sequência: conta os dias para trás a partir de hoje (ou de ontem, se hoje não tiver marcação); zera num "faltei" ou num dia de treino passado sem marcação.
- Meu dia: acordar = academia − 45; dormir = acordar − 480; telas = dormir − 30; pré-treino = acordar + 15; café + whey = academia + sessionMinutes + 15; creatina = café + 5. Num dia de descanso: café = acordar + 30, sem pré-treino e sem treino. As outras refeições (`mealsPerDay − 1`) ficam igualmente espaçadas entre trabalho + 90 e dormir − 75 (contando dormir depois da meia-noite como +1440), arredondadas para 15 min.

- [ ] **Step 1: Testes que falham** (seg 2026-12-07, dias seg–sex, sessões A–E):
  - sem marcações → seg A, ter B, qua C, qui D, sex E, sáb e dom sem treino.
  - faltei na seg → ter A, qua B, qui C, sex D, sáb E.
  - faltei no domingo, na semana seguinte → segunda volta para A.
  - streak: fui seg–qua, hoje qui sem marcação → 3; faltei na qua → 0 contando da qua.
  - `monthStats` sem marcações → `frequencyPercent 0` (sem divisão por zero); 8 fui e 1 faltei → 89.
  - `buildDay` com academia 06:00, trabalho 09:00, 60 min, 5 refeições: acordar `05:15`, dormir `21:15`, telas `20:45`, café `07:15`, e o primeiro evento é acordar.
  - academia 05:00 → acordar `04:15`, dormir `20:15` (Review Focus 1).
  - `validateSchedule(gym 07:30, 90 min, trabalho 09:00)` → mensagem; `(06:00, 60, 09:00)` → `null` (Review Focus 2).
- [ ] **Step 2:** Ver falhar; implementar; testes passam.
- [ ] **Step 3:** Commit: `feat(domínio): agenda com faltas, sequência e Meu dia`.

### Task 6: Banco de dados local e repositório

**Files:**
- Create: `lib/data/database.dart`, `lib/data/repository.dart`
- Test: `test/data/repository_test.dart` (usa `sqflite_common_ffi` em memória)

**Interfaces:**
- Consumes: `Profile`, `SetLog`, `DayStatus`, `CutChoice`
- Produces: `class AppRepository` com:
  - `static Future<AppRepository> open({String? path})`
  - `Future<Profile?> loadProfile()`, `Future<void> saveProfile(Profile p)` (se já existir perfil, mantém o `startDate` antigo)
  - `Future<void> setAttendance(DateTime day, DayStatus? status)` (`null` apaga), `Future<Map<DateTime, DayStatus>> attendanceBetween(DateTime from, DateTime to)`
  - `Future<void> addSetLogs(List<SetLog> logs)`, `Future<List<SetLog>> lastSessionLogs(String exerciseId)`
  - `Future<(double, int)?> loadState(String exerciseId)`, `Future<void> putLoadState(String exerciseId, double load, int missStreak)`
  - `Future<void> addWeighIn(DateTime day, double kg)`, `Future<List<(DateTime, double)>> weighIns()`
  - `Future<void> addMood(DateTime at, int level, String? note)`, `Future<List<MoodEntry>> moodsSince(DateTime from)`
  - `Future<void> saveJournal(DateTime day, String text)`, `Future<String?> journal(DateTime day)`
  - `Future<String?> getSetting(String key)`, `Future<void> setSetting(String key, String value)` (prefs de notificação, `cutChoice`, bateria já orientada)
- `MoodEntry` é definido na Task 8. Nesta task, crie `lib/domain/mood.dart` só com `class MoodEntry { DateTime at; int level; String? note; }`.
- O banco tem versão de schema 1 e uma função `onUpgrade` vazia, pronta para as migrações da v2.

- [ ] **Step 1: Testes que falham:** salvar o perfil e salvar de novo com outro peso mantém o `startDate` e as presenças e logs continuam lá (spec §14); presença de ida e volta, e `null` apaga; `lastSessionLogs` devolve só as séries da data mais recente daquele exercício; pesagem no mesmo dia substitui a anterior.
- [ ] **Step 2:** Ver falhar; implementar; testes passam.
- [ ] **Step 3:** Commit: `feat(dados): banco local e repositório`.

### Task 7: Notificações

**Files:**
- Create: `lib/domain/notifications_plan.dart`, `lib/services/notification_service.dart`
- Modify: `android/app/src/main/AndroidManifest.xml` (permissões `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, `RECEIVE_BOOT_COMPLETED`, `VIBRATE` e os receivers do `flutter_local_notifications`, incluindo `ScheduledNotificationBootReceiver`), ícone de notificação monocromático
- Test: `test/domain/notifications_plan_test.dart`

**Interfaces:**
- Consumes: `DayEvent`, `EventKind`
- Produces:
  - `class NotificationPrefs { bool acordar, treino, refeicoes, suplementos, dormir, humor, pesagem; }` com JSON (tudo ligado por padrão)
  - `class PlannedNotification { int id; DateTime at; String title; String body; }`
  - `List<PlannedNotification> planNotifications({required DateTime date, required DateTime now, required List<DayEvent> events, required NotificationPrefs prefs, required String name, String? sessionTitle})`
  - `class NotificationService { Future<void> init(); Future<bool> requestPermissions(); Future<void> rescheduleWeek(List<List<PlannedNotification>> days); }`

Regras: treino 15 min antes ("Bora, {nome}! {treino} em 15 min."); dormir 30 min antes; acordar, refeições e suplementos no horário; humor às 20:00; pesagem na segunda, no horário de acordar. O id é determinístico (`yyyymmdd*100 + índice`). Eventos já passados (`at <= now`) são descartados. O serviço agenda os próximos 7 dias sempre que o app abre ou algo muda, usa alarme exato se permitido e inexato se não.

- [ ] **Step 1: Testes que falham:** treino às 06:00 → notificação às 05:45 com o corpo contendo "Bora, Kaio!"; `prefs.refeicoes = false` → nenhuma de refeição; `now` às 12:00 → nada antes das 12:00 hoje; ids únicos no dia e diferentes entre dias.
- [ ] **Step 2:** Ver falhar; implementar `planNotifications`; testes passam.
- [ ] **Step 3:** Implementar `NotificationService` (timezone local via `flutter_timezone`, canal "Lembretes do personal") e `flutter analyze` limpo.
- [ ] **Step 4:** Commit: `feat: notificações locais do dia`.

### Task 8: Conteúdo e regras da Mente

**Files:**
- Modify: `lib/domain/mood.dart`
- Create: `assets/mente/frases.json`, `assets/mente/desafios.json`
- Test: `test/domain/mood_test.dart`

**Interfaces:**
- Produces:
  - `enum MoodLevel { muitoAnsioso(1), ansioso(2), ok(3), calmo(4), otimo(5) }` com `label` e `reply` (os textos aprovados da tela Mente)
  - `T pickDaily<T>(List<T> items, DateTime day)`: embaralha com semente fixa e avança 1 por dia, sem repetir antes de passar por todos
  - `bool shouldSuggestPsychologist(List<MoodEntry> entries, DateTime today)`: verdadeiro se hoje, ontem e anteontem tiveram cada um pelo menos um registro nível 1
  - Conteúdo: `frases.json` com 90 frases e `desafios.json` com 60 objetos `{tema, titulo, texto}`, em 4 temas (`ansiedade`, `autonomia`, `paciencia`, `disciplina`). Tom acolhedor e direto, nunca julgador (spec §4 e §10.11).

- [ ] **Step 1: Testes que falham:** `pickDaily` em 90 dias seguidos devolve 90 frases distintas; o mesmo dia devolve o mesmo item; `shouldSuggestPsychologist` é verdadeiro com nível 1 em 3 dias seguidos e falso se um deles tiver só nível 3; os arquivos têm 90 e 60 itens, todos os temas aparecem ≥ 10 vezes e nenhum texto está vazio.
- [ ] **Step 2:** Ver falhar; escrever o conteúdo e implementar; testes passam.
- [ ] **Step 3:** Commit: `feat(mente): humor, frases e desafios`.

### Task 9: Estado do app e navegação

**Files:**
- Create: `lib/app_state.dart`, `lib/ui/shell.dart`, `lib/ui/widgets/cards.dart` (cartão, chip, botão principal, botão contorno no Estilo A)
- Modify: `lib/main.dart`
- Test: `test/ui/shell_test.dart`

**Interfaces:**
- Consumes: tudo das Tasks 2–8
- Produces: `class AppState extends ChangeNotifier` com `Profile? profile`, `PhaseInfo get phase`, `List<SessionPlan> get sessions`, `List<ScheduledDay> get thisWeek`, `SessionPlan? get todaySession`, `List<DayEvent> get today`, `int get streak`, `Future<void> saveProfile(Profile)`, `Future<void> markAttendance(DateTime, DayStatus?)`, `Future<void> finishSet(...)`, `ExerciseCatalog catalog`, `AppRepository repo`, `DateTime Function() clock` (injetável para testes). Toda mudança reagenda as notificações.
- `Shell`: barra inferior com Hoje, Treino, Dieta, Mente e Progresso (ícones de linha, ativo em `#C6F432`). Sem perfil salvo, abre o questionário.

- [ ] **Step 1: Teste que falha:** com repositório vazio aparece o questionário; com perfil salvo aparecem as 5 abas e a aba Dieta mostra "Chega na versão 2".
- [ ] **Step 2:** Implementar; teste passa. Commit: `feat(ui): estado do app e navegação`.

### Task 10: Questionário inicial

**Files:**
- Create: `lib/ui/onboarding/onboarding_screen.dart`
- Test: `test/ui/onboarding_test.dart`

Passos do questionário, um por tela com barra de progresso: nome → idade, sexo, altura, peso → experiência → dias da semana (escolher os dias; o padrão para 5 é seg–sex) → tempo por treino → focos (até 3, com o aviso do abdômen) → horário da academia e do trabalho (validado com `validateSchedule`) → refeições por dia, alimentos que não come e orçamento → resumo e "Montar meu plano". Também abre em Ajustes com as respostas atuais preenchidas.

- [ ] **Step 1: Testes que falham:** sem nome, "Continuar" fica desativado; um 4º foco não é aceito e aparece "Máximo de 3 focos"; academia 07:30 com 90 min e trabalho às 09:00 mostra a mensagem de `validateSchedule`; ao terminar, o `Profile` salvo tem os valores escolhidos.
- [ ] **Step 2:** Implementar; testes passam. Commit: `feat(ui): questionário inicial`.

### Task 11: Tela Hoje

**Files:**
- Create: `lib/ui/today/today_screen.dart`
- Test: `test/ui/today_test.dart`

Conteúdo, conforme o mockup do Estilo A:
- Saudação: "Bom dia" (<12h), "Boa tarde" (<18h) ou "Boa noite", com o nome.
- Linha da fase: "Fase N · {Base|Crescimento|Definição} · Semana W de 52", com barra do ano e sequência.
- Cartão do treino de hoje ou "Dia de descanso", com "Começar treino".
- Próximo evento do Meu dia.
- Na segunda, cartão de pesagem.
- Atalho "Como você está?" (Mente).
- Entradas para Presença e Meu dia.
- Na semana 39, se `cutChoice == undecided`, pergunta "Definir ou seguir crescendo?".

- [ ] **Step 1: Testes que falham** (clock fixo qui 2026-12-24 07:00, início 2026-12-10): mostra "Bom dia, Kaio", "Semana 3 de 52" e o título da sessão de hoje; num sábado sem treino mostra "Dia de descanso".
- [ ] **Step 2:** Implementar; testes passam. Commit: `feat(ui): tela Hoje`.

### Task 12: Treino em andamento, Como usar e Biblioteca

**Files:**
- Create: `lib/ui/workout/workout_screen.dart`, `lib/ui/workout/rest_timer.dart`, `lib/ui/exercise/exercise_detail_screen.dart`, `lib/ui/exercise/library_screen.dart`
- Test: `test/ui/workout_test.dart`, `test/ui/exercise_detail_test.dart`

Comportamento:
- Lista de exercícios da sessão. Cada série vem preenchida com a carga (do `loadState`) e o topo da faixa; um toque marca a série, e um toque longo abre a edição validada por `validateSetInput`.
- Ao marcar uma série, começa o descanso com contagem regressiva e "Pular", vibrando no fim.
- Exercício sem carga salva: pede "Escolha uma carga em que faça {repMax} com 2 sobrando".
- Ao terminar o exercício, roda `nextLoad`, salva e mostra o aviso ("Na próxima eu subo para 165 kg").
- "Trocar exercício" lista os `equivalents`.
- "Como usar" abre o detalhe: foto embaixo/em cima com alternância, séries×reps, descanso, carga, músculos, ajuste, passo a passo e erros comuns.
- A Biblioteca (na aba Treino) busca por nome e filtra por músculo e equipamento.
- Ao terminar o treino: marca "fui" no dia e oferece o check-in de humor.

- [ ] **Step 1: Testes que falham:** marcar uma série inicia o cronômetro com o `restSeconds` do plano; carga "-5" na edição mostra o erro e não salva; terminar as séries com reps no topo grava as séries e mostra "Na próxima eu subo para"; o detalhe do `leg_press_45` mostra "Leg press 45°", os botões "Embaixo"/"Em cima" e pelo menos 3 passos; a Biblioteca filtrada por Glúteos mostra só exercícios de glúteos.
- [ ] **Step 2:** Implementar; testes passam. Commit: `feat(ui): treino, como usar e biblioteca`.

### Task 13: Progresso (presença e pesagem), Meu dia e Ajustes

**Files:**
- Create: `lib/ui/progress/progress_screen.dart`, `lib/ui/progress/attendance_view.dart`, `lib/ui/day/my_day_screen.dart`, `lib/ui/settings/settings_screen.dart`, `lib/ui/settings/battery_guide.dart`
- Test: `test/ui/attendance_test.dart`, `test/ui/my_day_test.dart`

Comportamento:
- **Presença:** "Fui treinar"/"Faltei" do dia, calendário do mês com as cores do mockup, toque num dia passado para trocar ou limpar, e os totais (`monthStats`).
- **Pesagens:** lista e um campo para registrar.
- **Meu dia:** horário da academia (de 05:00 a 08:00, de 15 em 15 min, validado), acordar e dormir, linha do tempo, e liga/desliga de cada tipo de notificação.
- **Ajustes:** refazer o questionário, guia da bateria Samsung ("Configurações › Bateria › Limites de uso em segundo plano › tirar Meu Personal de Apps em suspensão" e "Apps › Meu Personal › Bateria › Sem restrições", com botão que abre os ajustes do app) e o aviso de saúde. O guia também aparece uma vez depois do questionário.

- [ ] **Step 1: Testes que falham:** tocar "Faltei" pinta o dia de vermelho e o treino do dia passa para amanhã; mudar a academia para 05:30 mostra acordar 04:45; desligar "Refeições" salva o `NotificationPrefs` com `refeicoes = false`.
- [ ] **Step 2:** Implementar; testes passam. Commit: `feat(ui): progresso, meu dia e ajustes`.

### Task 14: Tela Mente (v1)

**Files:**
- Create: `lib/ui/mind/mind_screen.dart`, `lib/ui/mind/breathing.dart`
- Test: `test/ui/mind_test.dart`

Comportamento:
- "Como você está agora, {nome}?" com os 5 níveis; tocar salva o humor e mostra a resposta do nível.
- Muito ansioso ou ansioso destaca a respiração.
- Respiração quadrada com 4 fases de 4 s, círculo animado e vibração leve na troca de fase, por 2 min.
- Frase do dia e desafio do dia (`pickDaily`); diário rápido salvo por dia.
- Cartão "Precisa conversar com alguém?" sempre no fim, com o texto aprovado e o CVV 188.
- Quando `shouldSuggestPsychologist` for verdadeiro, mostra um cartão gentil sugerindo procurar um psicólogo.

- [ ] **Step 1: Testes que falham:** tocar "Ansioso" grava o nível 2 e mostra a resposta; a respiração mostra "Puxe o ar" e depois de 4 s "Segure" (com `tester.pump`); o texto "188" sempre aparece; com 3 dias de nível 1 aparece a sugestão de psicólogo.
- [ ] **Step 2:** Implementar; testes passam. Commit: `feat(ui): tela Mente`.

### Task 15: Ícone, revisão visual e primeira versão no GitHub

**Files:**
- Create: `assets/icon/icon.png` (fundo `#0E0F12`, "MP" ou halter em `#C6F432`), ícones adaptativos do Android
- Modify: `pubspec.yaml` (`version: 1.0.0+1`)

- [ ] **Step 1:** Gerar o ícone (adaptativo) e conferir que aparece em `android/app/src/main/res`.
- [ ] **Step 2:** Revisão visual: rodar golden tests ou screenshots de widget (390×844) de Hoje, Treino, Como usar, Presença, Meu dia e Mente; comparar com os mockups e corrigir espaçamentos e textos cortados.
- [ ] **Step 3:** `flutter analyze` e `flutter test` com tudo passando.
- [ ] **Step 4:** Com o repositório do usuário conectado: subir a `main`, cadastrar os 4 segredos da chave (`gh secret set`, ou o usuário cadastra em Settings › Secrets se faltar permissão), criar a tag `v1.0.0` e acompanhar o Actions até a Release ter `app-release.apk`.
- [ ] **Step 5:** Entregar ao usuário: link da Release, como instalar (permitir "fontes desconhecidas"), e a chave em `/home/user/meu-personal-chave/` para ele guardar no Google Drive.
