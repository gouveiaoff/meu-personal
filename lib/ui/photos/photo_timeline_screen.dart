import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../domain/progress_photos.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/motion.dart';
import 'format.dart';
import 'photo_image.dart';
import 'pose_chips.dart';

/// Uma foto por mês. Toque em duas para comparar; segure para apagar.
class PhotoTimelineScreen extends StatefulWidget {
  final Pose pose;
  const PhotoTimelineScreen({super.key, required this.pose});

  @override
  State<PhotoTimelineScreen> createState() => _PhotoTimelineScreenState();
}

class _PhotoTimelineScreenState extends State<PhotoTimelineScreen> {
  late Pose _pose = widget.pose;
  final _selected = <PhotoMeta>[];

  void _toggle(PhotoMeta p) => setState(() {
    if (_selected.any((s) => s.id == p.id)) {
      _selected.removeWhere((s) => s.id == p.id);
    } else {
      if (_selected.length == 2) _selected.removeAt(0);
      _selected.add(p);
    }
  });

  Future<void> _delete(PhotoMeta p) async {
    final s = context.read<AppState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Apagar esta foto?'),
        content: Text('${p.pose.label} de ${fmtDay(p.date)}. Não dá para desfazer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Apagar')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _selected.removeWhere((x) => x.id == p.id));
    await s.deletePhoto(p.id);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final months = monthlyTimeline(s.photos, _pose);
    final chosen = [..._selected]..sort((a, b) => a.date.compareTo(b.date));
    return Scaffold(
      appBar: AppBar(title: const Text('Linha do tempo')),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Gaps.side, 8, Gaps.side, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PoseChips(
                value: _pose,
                onChanged: (p) => setState(() {
                  _pose = p;
                  _selected.clear();
                }),
              ),
              const SizedBox(height: 10),
              const Text(
                'Toque em duas fotos para comparar. Segure uma para apagar.',
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: months.isEmpty
                    ? Center(
                        child: Text(
                          'Nenhuma foto de ${_pose.label.toLowerCase()} ainda.',
                          style: const TextStyle(color: AppColors.muted),
                        ),
                      )
                    : GridView.builder(
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 3 / 4,
                        ),
                        itemCount: months.length,
                        itemBuilder: (c, i) {
                          final p = months[i];
                          final idx = chosen.indexWhere((x) => x.id == p.id);
                          return _Tile(
                            key: ValueKey(p.id),
                            photo: p,
                            badge: idx < 0
                                ? null
                                : (chosen.length == 2 && idx == 0 ? 'A' : (chosen.length == 2 ? 'D' : '✓')),
                            onTap: () => _toggle(p),
                            onLongPress: () => _delete(p),
                            index: i,
                          );
                        },
                      ),
              ),
              const SizedBox(height: 12),
              PrimaryButton(
                chosen.length == 2
                    ? 'Comparar ${monthAbbr(chosen[0].date)} → ${monthAbbr(chosen[1].date)}'
                    : 'Escolha duas fotos',
                icon: Icons.compare_rounded,
                onPressed: chosen.length == 2 ? () => Navigator.of(context).pop((chosen[0], chosen[1])) : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final PhotoMeta photo;
  final String? badge;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final int index;
  const _Tile({
    super.key,
    required this.photo,
    required this.badge,
    required this.onTap,
    required this.onLongPress,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    final selected = badge != null;
    final kg = _kgNear(context.read<AppState>().weighIns, photo.date);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: motion(context, Duration(milliseconds: 260 + 40 * (index % 9))),
      curve: enterCurve,
      builder: (c, t, child) => Opacity(
        opacity: t,
        child: Transform.scale(scale: 0.9 + 0.1 * t, child: child),
      ),
      child: GestureDetector(
        onTap: onTap,
        onLongPress: onLongPress,
        child: AnimatedScale(
          scale: selected ? 0.95 : 1,
          duration: motion(context, const Duration(milliseconds: 160)),
          child: AnimatedContainer(
            duration: motion(context, const Duration(milliseconds: 160)),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: selected ? AppColors.accent : AppColors.line, width: selected ? 3 : 1),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PhotoImage(photo.id),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x000E0F12), Color(0xCC0E0F12)],
                        stops: [0.55, 1],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 8,
                    bottom: 6,
                    right: 8,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(fmtMonth(photo.date), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                        if (kg != null) Text(kg, style: const TextStyle(color: AppColors.muted2, fontSize: 11)),
                      ],
                    ),
                  ),
                  if (badge != null)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
                        child: Text(
                          badge!,
                          style: const TextStyle(color: AppColors.bg, fontWeight: FontWeight.w800, fontSize: 12),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String? _kgNear(List<(DateTime, double)> weighIns, DateTime day) {
    final st = compareStats(before: day, after: day, weighIns: weighIns, marks: const {});
    final kg = st.kgBefore;
    return kg == null ? null : '${kg.toStringAsFixed(1).replaceAll('.', ',')} kg';
  }
}
