import 'package:material_ui/material_ui.dart';

import '../../domain/progress_photos.dart';
import '../widgets/cards.dart';

class PoseChips extends StatelessWidget {
  final Pose value;
  final ValueChanged<Pose> onChanged;
  const PoseChips({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    children: [for (final p in Pose.values) AppChip(label: p.label, selected: p == value, onTap: () => onChanged(p))],
  );
}
