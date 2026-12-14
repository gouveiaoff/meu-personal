# Meu Personal: versão iPhone (site instalável)

> Pedido do Kaio em 14/12/2026: usar o app no iPhone 11 como site instalado na Tela de Início. Aprovado: lembretes pelo Calendário do iPhone, backup para passar dados entre celulares, repositório público com GitHub Pages.

**Spec:** a do v1; muda que o iPhone entra (antes fora de escopo), via Flutter Web (mesmo código).

## Global Constraints
- Mesmo app, mesmo código. Nada muda no Android além do backup.
- Funciona offline depois do primeiro acesso (sem CDN: CanvasKit local; SQLite em wasm salvo no navegador).
- Web não agenda notificações: os lembretes viram eventos semanais no Calendário (.ics) com alerta.
- Backup em texto (copiar/colar) funciona nos dois; no site também baixa arquivo.

## Tarefas
### W1: Lembretes no Calendário (domínio)
- Create: `lib/domain/calendar_export.dart` — `buildIcs(...)`: um VEVENT semanal (RRULE BYDAY) por evento de cada dia da semana; alerta 15 min antes do treino e 30 min antes de dormir; suplementos do mesmo horário juntos; respeita NotificationPrefs; CRLF e dobra em 75 octetos.
- Testes: segunda tem treino 06:00 com alarme −15 min; domingo (descanso) sem treino; refeição traz o cardápio; prefs desligadas somem; linhas ≤ 75 octetos.
### W2: Backup
- Modify: `lib/data/repository.dart` (`exportAll`, `importAll`), `lib/app_state.dart` (`backupText`, `restoreBackup`).
- Testes: ida e volta preserva perfil, presença, pesos, cargas, humor, diário, configurações; texto inválido não apaga nada.
### W3: Plataforma e telas
- main: banco web (sqflite_common_ffi_web) e sem serviço de notificação no site; Ajustes: "Backup" (copiar, colar, baixar no site) e, no site, "Lembretes no Calendário".
### W4: PWA e publicação
- manifest e index.html (nome, cores do Estilo A, ícone do app, apple-touch-icon), build `--no-web-resources-cdn --base-href /meu-personal/`, job do GitHub Pages.
- Verificação: build web local servido e aberto no Chromium em tamanho de iPhone.
