class MoodEntry {
  final DateTime at;
  final int level;
  final String? note;

  const MoodEntry({required this.at, required this.level, this.note});
}
