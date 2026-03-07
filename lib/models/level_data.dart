class LevelData {
  final int id;
  final String title;
  final List<String> assetKeys;
  final bool isUnlocked;
  final bool isCompleted;

  const LevelData({
    required this.id,
    required this.title,
    required this.assetKeys,
    this.isUnlocked = false,
    this.isCompleted = false,
  });
}
