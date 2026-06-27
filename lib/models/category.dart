import 'package:hive/hive.dart';

part 'category.g.dart';

@HiveType(typeId: 2)
class Category extends HiveObject {
  @HiveField(0) late String id;
  @HiveField(1) late String name;
  @HiveField(2) late String emoji;
  @HiveField(3) late String colorHex;
  @HiveField(4) late String type;       // 'expense' | 'income' | 'both'
  @HiveField(5) bool isSystem = true;
  @HiveField(6) bool isArchived = false;
}
