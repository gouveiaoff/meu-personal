import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../domain/progress_photos.dart';
import '../exercise/exercise_detail_screen.dart' show fmtKg;
import '../theme.dart';
import '../widgets/before_after.dart';
import '../widgets/cards.dart';
import 'format.dart';
import 'new_photo_screen.dart';
import 'photo_image.dart';
import 'photo_timeline_screen.dart';
import 'pose_chips.dart';

/// "Antes e depois": compara duas fotos da mesma pose.
class PhotosScreen extends StatefulWidget {
  final PickPhoto? pick;
  const PhotosScreen({super.key, this.pick});

  @override
  State<PhotosScreen> createState() => _PhotosScreenState();
}

class _PhotosScreenState extends State<PhotosScreen> {
  Pose _pose = Pose.frente;
  final _chosen = <Pose, (int, int)>{};
  final _stats = <(int, int), Future<CompareStats>>{};

  (PhotoMeta, PhotoMeta)? _pair(List<PhotoMeta> photos) {
    final chosen = _chosen[_pose];
    if (chosen != null) {
      final a = photos.where((p) => p.id == chosen.$1).firstOrNull;
      final b = photos.where((p) => p.id == chosen.$2).firstOrNull;
      if (a != null && b != null) return (a, b);
    }
    return defaultPair(photos, _pose);
  }

  Future<void> _newPhoto() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => NewPhotoScreen(initialPose: _pose, pick: widget.pick),
    ),
  );

  Future<void> _timeline() async {
    final r = await Navigator.of(context)
        .push<(PhotoMeta, PhotoMeta)>(MaterialPageRoute(builder: (_) => PhotoTimelineScreen(pose: _pose)));
    if (r != null && mounted) {
      setState(() {
        _pose = r.$1.pose;
        _chosen[_pose] = (r.$1.id, r.$2.id);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final ofPose = [
      for (final p in s.photos)
        if (p.pose == _pose) p,
    ];
    final pair = _pair(s.photos);
    return Scaffold(
      appBar: AppBar(title: const Text('Antes e depois')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Gaps.side, 8, Gaps.side, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PoseChips(value: _pose, onChanged: (p) => setState(() => _pose = p)),
            const SizedBox(height: Gaps.block),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: KeyedSubtree(
                key: ValueKey((_pose, pair?.$1.id, pair?.$2.id, ofPose.length)),
                child: pair != null
                    ? _Compare(
                        pair: pair,
                        stats: _stats[(pair.$1.id, pair.$2.id)] ??= s.compareStatsFor(pair.$1, pair.$2),
                      )
                    : ofPose.length == 1
                    ? _Single(photo: ofPose.single)
                    : _Empty(pose: _pose),
              ),
            ),
            const SizedBox(height: Gaps.block),
            PrimaryButton('Foto de hoje', icon: Icons.photo_camera_outlined, onPressed: _newPhoto),
            if (ofPose.isNotEmpty) ...[
              const SizedBox(height: 10),
              OutlineButton('Linha do tempo', icon: Icons.grid_view_rounded, onPressed: _timeline),
            ],
            const SizedBox(height: 14),
            const Row(
              children: [
                Icon(Icons.lock_outline, size: 16, color: AppColors.muted),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'As fotos ficam só neste celular. Não vão para o backup de texto.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12.5),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Frame extends StatelessWidget {
  final Widget child;
  const _Frame({required this.child});

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(Gaps.cardRadius),
    child: AspectRatio(aspectRatio: 3 / 4, child: child),
  );
}

class _Compare extends StatelessWidget {
  final (PhotoMeta, PhotoMeta) pair;
  final Future<CompareStats> stats;
  const _Compare({required this.pair, required this.stats});

  @override
  Widget build(BuildContext context) {
    final (a, b) = pair;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Frame(
          child: LayoutBuilder(
            builder: (c, box) => PhotoBytes(
              ids: [a.id, b.id],
              builder: (c, bytes) => BeforeAfter(
                key: ValueKey((a.id, b.id)),
                before: sized(c, bytes[0], box.maxWidth),
                after: sized(c, bytes[1], box.maxWidth),
                autoSweep: true,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        FutureBuilder<CompareStats>(
          future: stats,
          builder: (c, snap) {
            final st = snap.data;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: _DateLabel('ANTES · ${fmtDay(a.date)}', st?.kgBefore)),
                    _DateLabel('DEPOIS · ${fmtDay(b.date)}', st?.kgAfter, end: true),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _Stat(_kg(st?.kgDiff), 'kg')),
                    const SizedBox(width: 10),
                    Expanded(child: _Stat(st == null ? '—' : '${st.weeks}', 'semanas')),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Stat(st?.trainedPercent == null ? '—' : '${st!.trainedPercent}%', 'treinos feitos'),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  static String _kg(double? d) => d == null ? '—' : '${d >= 0 ? '+' : '−'}${fmtKg(d.abs())}';
}

class _DateLabel extends StatelessWidget {
  final String text;
  final double? kg;
  final bool end;
  const _DateLabel(this.text, this.kg, {this.end = false});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
    children: [
      Text(
        text,
        style: TextStyle(
          color: end ? AppColors.accent : AppColors.muted2,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
      if (kg != null) Text('${fmtKg(kg!)} kg', style: display(16)),
    ],
  );
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  const _Stat(this.value, this.label);

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: display(22, color: AppColors.accent)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
      ],
    ),
  );
}

class _Single extends StatelessWidget {
  final PhotoMeta photo;
  const _Single({required this.photo});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Frame(child: PhotoImage(photo.id)),
      const SizedBox(height: 10),
      Text(
        'ANTES · ${fmtDay(photo.date)}',
        style: const TextStyle(
          color: AppColors.muted2,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
      const SizedBox(height: 6),
      const Text(
        'Daqui a um mês, tire a próxima para comparar.',
        style: TextStyle(color: AppColors.muted, fontSize: 14),
      ),
    ],
  );
}

class _Empty extends StatelessWidget {
  final Pose pose;
  const _Empty({required this.pose});

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
    child: Column(
      children: [
        const Icon(Icons.accessibility_new_rounded, size: 56, color: AppColors.accent),
        const SizedBox(height: 12),
        Text('Nenhuma foto de ${pose.label.toLowerCase()} ainda.', style: display(18), textAlign: TextAlign.center),
        const SizedBox(height: 6),
        const Text(
          'Tire a primeira hoje. Daqui a um mês você já compara.',
          style: TextStyle(color: AppColors.muted, fontSize: 14),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}
