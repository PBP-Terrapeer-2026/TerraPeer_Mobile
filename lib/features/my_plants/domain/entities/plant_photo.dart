import 'dart:typed_data';

import 'plant.dart';

enum PhotoKind {
  start('start', 'Foto pertama'),
  stage('stage', 'Ganti tahap'),
  progress('progress', 'Foto perkembangan');

  final String value;
  final String label;

  const PhotoKind(this.value, this.label);

  static PhotoKind fromValue(String? value) => values.firstWhere(
    (k) => k.value == value,
    orElse: () => PhotoKind.progress,
  );
}

/// One entry of a plant's photo diary.
class PlantPhoto {
  final int id;

  /// Authenticated image URL; show it with `AuthenticatedImage`.
  final String url;
  final GrowthStage stage;
  final PhotoKind kind;
  final String caption;

  /// Days since planting when the photo was taken.
  final int day;
  final DateTime createdAt;

  const PlantPhoto({
    required this.id,
    required this.url,
    required this.stage,
    required this.kind,
    required this.caption,
    required this.day,
    required this.createdAt,
  });
}

/// A photo picked on the device, ready to upload.
class PhotoUpload {
  final String filename;
  final Uint8List bytes;

  const PhotoUpload({required this.filename, required this.bytes});
}
