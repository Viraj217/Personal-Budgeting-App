import 'package:hive/hive.dart';

part 'split_item.g.dart';

@HiveType(typeId: 5)
class SplitItem {
  @HiveField(0) late String categoryId;
  @HiveField(1) late double amount;      // Always positive
  @HiveField(2) String? note;            // Optional per-split note
}
