// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'video.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class VideoAdapter extends TypeAdapter<Video> {
  @override
  final int typeId = 0;

  @override
  Video read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Video(
      contentId: fields[0] as String,
      title: fields[1] as String,
      mp4Url: fields[2] as String,
      thumbnailUrl: fields[3] as String,
      affiliateUrl: fields[4] as String,
      releaseDate: fields[5] as DateTime,
      isNew: fields[6] as bool,
      actressNames: (fields[7] as List).cast<String>(),
      genres: (fields[8] as List).cast<String>(),
      description: fields[9] as String?,
      watchedAt: fields[10] as DateTime?,
      reviewAverage: fields[11] as double?,
      reviewCount: fields[12] as int?,
      actressIds: fields[13] == null ? [] : (fields[13] as List).cast<String>(),
      genreIds: fields[14] == null ? [] : (fields[14] as List).cast<String>(),
    );
  }

  @override
  void write(BinaryWriter writer, Video obj) {
    writer
      ..writeByte(15)
      ..writeByte(0)
      ..write(obj.contentId)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.mp4Url)
      ..writeByte(3)
      ..write(obj.thumbnailUrl)
      ..writeByte(4)
      ..write(obj.affiliateUrl)
      ..writeByte(5)
      ..write(obj.releaseDate)
      ..writeByte(6)
      ..write(obj.isNew)
      ..writeByte(7)
      ..write(obj.actressNames)
      ..writeByte(8)
      ..write(obj.genres)
      ..writeByte(9)
      ..write(obj.description)
      ..writeByte(10)
      ..write(obj.watchedAt)
      ..writeByte(11)
      ..write(obj.reviewAverage)
      ..writeByte(12)
      ..write(obj.reviewCount)
      ..writeByte(13)
      ..write(obj.actressIds)
      ..writeByte(14)
      ..write(obj.genreIds);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VideoAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
