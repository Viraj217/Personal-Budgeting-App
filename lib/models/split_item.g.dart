// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'split_item.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class SplitItemAdapter extends TypeAdapter<SplitItem> {
  @override
  final int typeId = 5;

  @override
  SplitItem read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return SplitItem()
      ..categoryId = fields[0] as String
      ..amount = fields[1] as double
      ..note = fields[2] as String?;
  }

  @override
  void write(BinaryWriter writer, SplitItem obj) {
    writer
      ..writeByte(3)
      ..writeByte(0)
      ..write(obj.categoryId)
      ..writeByte(1)
      ..write(obj.amount)
      ..writeByte(2)
      ..write(obj.note);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SplitItemAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
