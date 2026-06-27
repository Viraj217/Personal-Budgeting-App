import 'package:hive/hive.dart';

part 'budget.g.dart';

@HiveType(typeId: 1)
class Budget extends HiveObject {
  @HiveField(0) late String id;
  @HiveField(1) late String categoryId;
  @HiveField(2) late double limitAmount;  // Base user-set limit (never includes rollover)
  @HiveField(3) late int month;           // 1–12
  @HiveField(4) late int year;
  @HiveField(5) bool isRollover = false;  // If true, unused previous month budget rolls forward
  // 'spent' is NEVER stored — always computed at runtime from FinanceCalculator
}
