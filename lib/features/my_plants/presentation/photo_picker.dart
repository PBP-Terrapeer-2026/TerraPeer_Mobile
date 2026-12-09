import 'package:image_picker/image_picker.dart';

import '../domain/entities/plant_photo.dart';

enum PhotoSource { camera, gallery }

/// Picks a photo on the device. An interface so widget tests can hand back
/// fixed bytes instead of opening the camera.
abstract class PhotoPicker {
  /// Null when the user cancels.
  Future<PhotoUpload?> pick(PhotoSource source);
}

class ImagePickerPhotoPicker implements PhotoPicker {
  final ImagePicker _picker;

  ImagePickerPhotoPicker([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  @override
  Future<PhotoUpload?> pick(PhotoSource source) async {
    // Resized on the device first: faster uploads. The server still checks
    // the type and size, strips EXIF (location) and re-encodes the image.
    final file = await _picker.pickImage(
      source: source == PhotoSource.camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
    );
    if (file == null) return null;
    return PhotoUpload(filename: file.name, bytes: await file.readAsBytes());
  }
}
