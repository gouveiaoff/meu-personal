import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../domain/progress_photos.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/motion.dart';
import 'photo_image.dart';
import 'pose_chips.dart';

/// Pega uma foto da câmera (true) ou da galeria (false). Null se desistir.
typedef PickPhoto = Future<Uint8List?> Function(bool camera);

/// Câmera/galeria do sistema, já reduzida (cabe bem no celular e compara igual).
Future<Uint8List?> pickWithSystem(bool camera) async {
  final f = await ImagePicker().pickImage(
    source: camera ? ImageSource.camera : ImageSource.gallery,
    preferredCameraDevice: CameraDevice.rear,
    maxWidth: 1080,
    maxHeight: 1440,
    imageQuality: 82,
  );
  return f?.readAsBytes();
}

/// "Foto de hoje": guia da pose, dicas, câmera ou galeria, prévia e salvar.
class NewPhotoScreen extends StatefulWidget {
  final Pose initialPose;
  final PickPhoto? pick;
  const NewPhotoScreen({super.key, this.initialPose = Pose.frente, this.pick});

  @override
  State<NewPhotoScreen> createState() => _NewPhotoScreenState();
}

class _NewPhotoScreenState extends State<NewPhotoScreen> {
  late Pose _pose = widget.initialPose;
  Uint8List? _preview;
  bool _saving = false;

  Future<void> _pick(bool camera) async {
    try {
      final bytes = await (widget.pick ?? pickWithSystem)(camera);
      if (bytes != null && mounted) setState(() => _preview = bytes);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              camera ? 'Não consegui abrir a câmera. Tente pela galeria.' : 'Não consegui abrir a galeria.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _save() async {
    final bytes = _preview;
    if (bytes == null || _saving) return;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    await context.read<AppState>().addPhoto(_pose, bytes);
    messenger.showSnackBar(SnackBar(content: Text('Foto de ${_pose.label.toLowerCase()} salva.')));
    if (mounted) await nav.maybePop(true);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final previous = s.photos.where((p) => p.pose == _pose).lastOrNull;
    final preview = _preview;
    return Scaffold(
      appBar: AppBar(title: const Text('Foto de hoje')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Gaps.side, 8, Gaps.side, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PoseChips(value: _pose, onChanged: (p) => setState(() => _pose = p)),
            const SizedBox(height: Gaps.block),
            ClipRRect(
              borderRadius: BorderRadius.circular(Gaps.cardRadius),
              child: AspectRatio(
                aspectRatio: 3 / 4,
                child: ColoredBox(
                  color: AppColors.card,
                  child: AnimatedSwitcher(
                    duration: motion(context, const Duration(milliseconds: 300)),
                    child: preview != null
                        ? Image.memory(
                            preview,
                            key: const ValueKey('preview'),
                            fit: BoxFit.cover,
                            gaplessPlayback: true,
                          )
                        : Stack(
                            key: ValueKey(('guide', _pose, previous?.id)),
                            fit: StackFit.expand,
                            children: [
                              if (previous != null) Opacity(opacity: 0.3, child: PhotoImage(previous.id)),
                              _PoseGuide(pose: _pose),
                            ],
                          ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              preview != null
                  ? 'Ficou boa? Salve ou escolha outra.'
                  : previous != null
                  ? 'A foto anterior aparece clarinha: repita a mesma distância e o mesmo ângulo.'
                  : 'Encaixe o corpo no contorno, de corpo inteiro.',
              style: const TextStyle(color: AppColors.muted, fontSize: 13),
            ),
            const SizedBox(height: Gaps.block),
            if (preview == null) ...[
              const _Tips(),
              const SizedBox(height: Gaps.block),
              PrimaryButton('Tirar foto', icon: Icons.photo_camera_outlined, onPressed: () => _pick(true)),
              const SizedBox(height: 10),
              OutlineButton('Escolher da galeria', icon: Icons.photo_library_outlined, onPressed: () => _pick(false)),
            ] else ...[
              PrimaryButton('Salvar foto', icon: Icons.check_rounded, onPressed: _saving ? null : _save),
              const SizedBox(height: 10),
              OutlineButton(
                'Escolher outra',
                icon: Icons.refresh_rounded,
                onPressed: () => setState(() => _preview = null),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Tips extends StatelessWidget {
  const _Tips();

  static const _tips = [
    'Mesma luz e mesmo lugar, de preferência perto de uma janela.',
    'De manhã, em jejum, antes de treinar.',
    'Mesma roupa (ou sem camisa) e postura relaxada.',
    'Celular na altura do peito, a uns 2 metros.',
  ];

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Eyebrow('Para comparar direito'),
        const SizedBox(height: 10),
        for (final t in _tips)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(Icons.check_circle_rounded, size: 16, color: AppColors.accent),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(t, style: const TextStyle(color: AppColors.muted2, fontSize: 14, height: 1.35)),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

/// Contorno tracejado do corpo, "respirando" devagar.
class _PoseGuide extends StatefulWidget {
  final Pose pose;
  const _PoseGuide({required this.pose});

  @override
  State<_PoseGuide> createState() => _PoseGuideState();
}

class _PoseGuideState extends State<_PoseGuide> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: ScaleTransition(
      scale: Tween(begin: 0.98, end: 1.02).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
      child: CustomPaint(painter: _GuidePainter(side: widget.pose == Pose.lado)),
    ),
  );
}

class _GuidePainter extends CustomPainter {
  final bool side;
  const _GuidePainter({required this.side});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final cx = w / 2;
    final body = Path();
    final head = h * 0.065;
    body.addOval(Rect.fromCircle(center: Offset(cx, h * 0.15), radius: head));
    final sh = side ? w * 0.13 : w * 0.24; // meia largura dos ombros
    final hip = side ? w * 0.12 : w * 0.15;
    final top = h * 0.15 + head + h * 0.02;
    body
      ..moveTo(cx - sh, top + h * 0.03)
      ..quadraticBezierTo(cx, top - h * 0.02, cx + sh, top + h * 0.03)
      ..lineTo(cx + hip, h * 0.52)
      ..lineTo(cx + hip * 0.85, h * 0.9)
      ..lineTo(cx + hip * 0.15, h * 0.9)
      ..lineTo(cx, h * 0.58)
      ..lineTo(cx - hip * 0.15, h * 0.9)
      ..lineTo(cx - hip * 0.85, h * 0.9)
      ..lineTo(cx - hip, h * 0.52)
      ..close();
    final paint = Paint()
      ..color = AppColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    for (final m in body.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 14) {
        canvas.drawPath(m.extractPath(d, d + 8), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_GuidePainter old) => old.side != side;
}
