import 'package:flutter/foundation.dart';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../theme.dart';

/// Lê os bytes da foto (com cache no estado) e entrega quando chegarem.
class PhotoBytes extends StatefulWidget {
  final List<int> ids;
  final Widget Function(BuildContext, List<Uint8List>) builder;
  const PhotoBytes({super.key, required this.ids, required this.builder});

  @override
  State<PhotoBytes> createState() => _PhotoBytesState();
}

class _PhotoBytesState extends State<PhotoBytes> {
  late Future<List<Uint8List?>> _future = _load();

  Future<List<Uint8List?>> _load() {
    final s = context.read<AppState>();
    return Future.wait([for (final id in widget.ids) s.photoBytes(id)]);
  }

  @override
  void didUpdateWidget(PhotoBytes old) {
    super.didUpdateWidget(old);
    if (!listEquals(old.ids, widget.ids)) _future = _load();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Uint8List?>>(
    future: _future,
    builder: (c, snap) {
      final data = snap.data;
      if (data == null || data.any((b) => b == null)) return const ColoredBox(color: AppColors.card2);
      return widget.builder(c, data.cast<Uint8List>());
    },
  );
}

/// Imagem decodificada no tamanho em que aparece (menos memória, rolagem lisa).
ImageProvider sized(BuildContext context, Uint8List bytes, double width) {
  final px = (width * MediaQuery.devicePixelRatioOf(context)).round();
  return ResizeImage.resizeIfNeeded(px > 0 ? px : null, null, MemoryImage(bytes));
}

/// Uma foto salva, recortada para preencher o espaço.
class PhotoImage extends StatelessWidget {
  final int id;
  const PhotoImage(this.id, {super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (c, box) => PhotoBytes(
      ids: [id],
      builder: (c, b) => Image(image: sized(c, b.first, box.maxWidth), fit: BoxFit.cover, gaplessPlayback: true),
    ),
  );
}
