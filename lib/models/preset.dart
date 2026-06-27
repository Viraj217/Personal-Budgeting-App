import 'package:hive/hive.dart';

part 'preset.g.dart';

@HiveType(typeId: 3)
class Preset extends HiveObject {
  @HiveField(0) late String id;
  @HiveField(1) late String label;          // e.g. "Auto Fare", "Lunch"
  @HiveField(2) late double amount;         // Default amount (user can edit before saving)
  @HiveField(3) late String type;           // 'income' | 'expense'
  @HiveField(4) late String categoryId;     // Must reference a valid Category
  @HiveField(5) String? note;               // Default note (editable before saving)
  @HiveField(6) late int sortOrder;         // User-defined sort order for display
  @HiveField(7) late DateTime createdAt;
}
