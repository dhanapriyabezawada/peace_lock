// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'blocked_number.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class BlockedNumberAdapter extends TypeAdapter<BlockedNumber> {
  @override
  final int typeId = 0;

  @override
  BlockedNumber read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return BlockedNumber(
      number: fields[0] as String,
      isPermanent: fields[1] as bool,
      blockedDate: fields[2] as DateTime,
      expiryDate: fields[3] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, BlockedNumber obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.number)
      ..writeByte(1)
      ..write(obj.isPermanent)
      ..writeByte(2)
      ..write(obj.blockedDate)
      ..writeByte(3)
      ..write(obj.expiryDate);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BlockedNumberAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
