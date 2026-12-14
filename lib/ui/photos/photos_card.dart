import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../domain/progress_photos.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import 'format.dart';
import 'photo_image.dart';
import 'photos_screen.dart';

/// Atalho do Progresso para o "Antes e depois".
class PhotosCard extends StatelessWidget {
  const PhotosCard({super.key});

  @override
  Widget build(BuildContext context) {
    final photos = context.select<AppState, List<PhotoMeta>>((s) => s.photos);
    final pair = defaultPair(photos, Pose.frente);
    final thumbs = pair != null ? [pair.$1, pair.$2] : (photos.isEmpty ? const <PhotoMeta>[] : [photos.last]);
    return AppCard(
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PhotosScreen())),
      child: Row(
        children: [
          if (thumbs.isEmpty)
            Container(
              width: 52,
              height: 68,
              decoration: BoxDecoration(color: AppColors.card2, borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.add_a_photo_outlined, color: AppColors.accent),
            )
          else
            for (final p in thumbs) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(width: 52, height: 68, child: PhotoImage(p.id)),
              ),
              const SizedBox(width: 6),
            ],
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Antes e depois', style: display(18)),
                const SizedBox(height: 4),
                Text(
                  photos.isEmpty
                      ? 'Tire a primeira foto hoje: frente, lado e costas.'
                      : '${photos.length} ${photos.length == 1 ? 'foto' : 'fotos'} · última em ${fmtDay(photos.last.date)}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 13, height: 1.35),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
        ],
      ),
    );
  }
}
