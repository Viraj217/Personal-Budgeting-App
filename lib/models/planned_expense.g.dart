// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'planned_expense.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class PlannedExpenseAdapter extends TypeAdapter<PlannedExpense> {
  @override
  final int typeId = 4;

  @override
  PlannedExpense read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return PlannedExpense()
      ..id = fields[0] as String
      ..label = fields[1] as String
      ..amount = fields[2] as double
      ..categoryId = fields[3] as String
      ..dueDate = fields[4] as DateTime
      ..note = fields[5] as String?
      ..isCompleted = fields[6] as bool
      ..createdAt = fields[7] as DateTime;
  }

  @override
  void write(BinaryWriter writer, PlannedExpense obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.label)
      ..writeByte(2)
      ..write(obj.amount)
      ..writeByte(3)
      ..write(obj.categoryId)
      ..writeByte(4)
      ..write(obj.dueDate)
      ..writeByte(5)
      ..write(obj.note)
      ..writeByte(6)
      ..write(obj.isCompleted)
      ..writeByte(7)
      ..write(obj.createdAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlannedExpenseAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
