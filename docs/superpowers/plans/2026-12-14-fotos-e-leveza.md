# Antes e depois + app mais leve e animado

Aprovado pelo Kaio em 14 dez 2026 (canvas "Meu Personal · Antes e depois").

## F1 — Fotos: domínio e banco
- `lib/domain/progress_photos.dart`: `Pose` (frente/lado/costas), `PhotoMeta`, `photoDayOfMonth(start)`,
  `isPhotoDay(day, start)`, `compareStats(before, after, weighIns, marks)` → kg, semanas, % treinos.
- Banco schema v2: tabela `photos (id, date, pose, bytes BLOB, UNIQUE(date, pose))`; migração de v1.
  Fotos fora do backup de texto; backup v1 continua aceito.
- AppState: `photos`, `photoBytes(id)`, `addPhoto(pose, bytes)`, `deletePhoto(id)`, `compareStatsFor(a, b)`.

## F2 — Telas
- Cartão "Antes e depois" no Progresso → `PhotosScreen` (poses, comparação com linha arrastável que
  desliza sozinha na primeira vez, números), `NewPhotoScreen` (guia de pose / foto anterior clarinha,
  dicas, câmera ou galeria, prévia e salvar), `PhotoTimelineScreen` (um por mês, toque em duas).
- Lembrete "Foto do mês" no dia do início do plano (máx. 28): notificação no Android, evento mensal no .ics.

## P1 — Mais leve
- Fotos dos exercícios recomprimidas; fontes Inter/SpaceGrotesk só com letras latinas; avaliar `--wasm`.
- Medir o tamanho da primeira abertura antes e depois.

## P2 — Animações (respeitam "reduzir movimento")
- Troca de abas, transição de páginas, cartões entrando em sequência, toque que afunda,
  confirmação animada, anel do descanso contínuo, números subindo.
