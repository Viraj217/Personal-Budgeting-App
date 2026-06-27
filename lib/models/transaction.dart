import 'package:hive/hive.dart';
import 'split_item.dart';

part 'transaction.g.dart';

@HiveType(typeId: 0)
class Transaction extends HiveObject {
  @HiveField(0)  late String id;             // UUID v4
  @HiveField(1)  late double amount;         // Always positive; = sum of splitItems if isSplit
  @HiveField(2)  late String type;           // 'income' | 'expense'
  @HiveField(3)  late String categoryId;     // Empty string '' if isSplit = true
  /// Full DateTime including time-of-day; displayed as "dd MMM yyyy · hh:mm a" in detail view.
  @HiveField(4)  late DateTime date;
  @HiveField(5)  String? note;
  @HiveField(6)  late DateTime createdAt;
  @HiveField(7)  bool isSplit = false;
  @HiveField(8)  List<SplitItem> splitItems = []; // Non-empty only when isSplit = true
  @HiveField(9)  String? receiptImagePath;   // Absolute file path, nullable
}
