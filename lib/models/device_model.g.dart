// GENERATED-STYLE FILE — hand-written to match what `flutter pub run
// build_runner build` would produce for DeviceModel, so the project builds
// immediately even before you run codegen yourself. If you later run
// build_runner, let it overwrite this file.
part of 'device_model.dart';

class DeviceModelAdapter extends TypeAdapter<DeviceModel> {
  @override
  final int typeId = 0;

  @override
  DeviceModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return DeviceModel(
      ipAddress: fields[0] as String,
      hostname: fields[1] as String?,
      macAddress: fields[2] as String?,
      manufacturer: fields[3] as String?,
      customName: fields[4] as String?,
      isFavorite: fields[5] as bool? ?? false,
      isOnline: fields[6] as bool? ?? true,
      lastSeen: fields[7] as DateTime?,
      firstSeen: fields[8] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, DeviceModel obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.ipAddress)
      ..writeByte(1)
      ..write(obj.hostname)
      ..writeByte(2)
      ..write(obj.macAddress)
      ..writeByte(3)
      ..write(obj.manufacturer)
      ..writeByte(4)
      ..write(obj.customName)
      ..writeByte(5)
      ..write(obj.isFavorite)
      ..writeByte(6)
      ..write(obj.isOnline)
      ..writeByte(7)
      ..write(obj.lastSeen)
      ..writeByte(8)
      ..write(obj.firstSeen);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeviceModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
