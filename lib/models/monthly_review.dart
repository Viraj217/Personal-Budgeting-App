import 'package:hive/hive.dart';

part 'monthly_review.g.dart';

@HiveType(typeId: 6)
class MonthlyReview extends HiveObject {
  @HiveField(0) late String id;
  @HiveField(1) late int month;
  @HiveField(2) late int year;
  @HiveField(3) String? notes;             // Free-text reflection, nullable
  @HiveField(4) late DateTime createdAt;
  @HiveField(5) late DateTime updatedAt;
  // All financial figures are computed at view time from FinanceCalculator.
  // Nothing financial is stored in this model.
}
