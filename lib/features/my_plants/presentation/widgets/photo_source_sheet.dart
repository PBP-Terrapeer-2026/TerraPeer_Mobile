import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/plant_photo.dart';
import '../photo_picker.dart';

/// Asks camera or gallery, then picks a photo. Null when cancelled or when
/// picking failed; a failure is explained in a snackbar here, so no caller
/// has to handle it.
Future<PhotoUpload?> pickPlantPhoto(BuildContext context) async {
  final picker = context.read<PhotoPicker>();
  final messenger = ScaffoldMessenger.maybeOf(context);
  final source = await showModalBottomSheet<PhotoSource>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Ambil foto'),
            onTap: () => Navigator.pop(context, PhotoSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Pilih dari galeri'),
            onTap: () => Navigator.pop(context, PhotoSource.gallery),
          ),
        ],
      ),
    ),
  );
  if (source == null) return null;
  try {
    return await picker.pick(source);
  } on PhotoPickException catch (e) {
    messenger?.showSnackBar(SnackBar(content: Text(e.message)));
    return null;
  }
}
