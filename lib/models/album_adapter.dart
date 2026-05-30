import 'package:hive/hive.dart';
import '../models/album.dart';

class AlbumAdapter extends TypeAdapter<Album> {
  @override
  final int typeId = 0;

  @override
  Album read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};
    for (int i = 0; i < numOfFields; i++) {
      fields[reader.readByte()] = reader.read();
    }
    return Album(
      id: fields[0] as String,
      name: fields[1] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(fields[2] as int),
      rule: fields[3] as String,
      photoCount: fields[4] as int,
      photoIds: (fields[5] as List).cast<String>(),
      tags: fields[6] != null ? (fields[6] as List).cast<String>() : [],
    );
  }

  @override
  void write(BinaryWriter writer, Album obj) {
    writer.writeByte(7); // 字段数量
    writer.writeByte(0);
    writer.write(obj.id);
    writer.writeByte(1);
    writer.write(obj.name);
    writer.writeByte(2);
    writer.write(obj.createdAt.millisecondsSinceEpoch);
    writer.writeByte(3);
    writer.write(obj.rule);
    writer.writeByte(4);
    writer.write(obj.photoCount);
    writer.writeByte(5);
    writer.write(obj.photoIds);
    writer.writeByte(6);
    writer.write(obj.tags);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AlbumAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}