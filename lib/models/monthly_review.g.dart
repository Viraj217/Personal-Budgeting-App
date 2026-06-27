// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'monthly_review.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class MonthlyReviewAdapter extends TypeAdapter<MonthlyReview> {
  @override
  final int typeId = 6;

  @override
  MonthlyReview read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return MonthlyReview()
      ..id = fields[0] as String
      ..month = fields[1] as int
      ..year = fields[2] as int
      ..notes = fields[3] as String?
      ..createdAt = fields[4] as DateTime
      ..updatedAt = fields[5] as DateTime;
  }

  @override
  void write(BinaryWriter writer, MonthlyReview obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.month)
      ..writeByte(2)
      ..write(obj.year)
      ..writeByte(3)
      ..write(obj.notes)
      ..writeByte(4)
      ..write(obj.createdAt)
      ..writeByte(5)
      ..write(obj.updatedAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MonthlyReviewAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
