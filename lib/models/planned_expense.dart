import 'package:hive/hive.dart';

part 'planned_expense.g.dart';

@HiveType(typeId: 4)
class PlannedExpense extends HiveObject {
  @HiveField(0) late String id;
  @HiveField(1) late String label;          // e.g. "College fee", "Amazon order"
  @HiveField(2) late double amount;
  @HiveField(3) late String categoryId;
  @HiveField(4) late DateTime dueDate;
  @HiveField(5) String? note;
  @HiveField(6) bool isCompleted = false;   // User marks done; disappears from upcoming
  @HiveField(7) late DateTime createdAt;
}
