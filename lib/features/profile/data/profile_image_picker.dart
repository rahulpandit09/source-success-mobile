import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

class PickedProfileImage {
  final Uint8List bytes;
  final String filename;

  const PickedProfileImage({required this.bytes, required this.filename});
}

abstract class ProfileImagePicker {
  Future<PickedProfileImage?> pickFromGallery();

  Future<PickedProfileImage?> pickFromCamera();
}

class DeviceProfileImagePicker implements ProfileImagePicker {
  final ImagePicker _picker;

  DeviceProfileImagePicker({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  @override
  Future<PickedProfileImage?> pickFromGallery() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 90,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    return PickedProfileImage(bytes: bytes, filename: file.name);
  }

  @override
  Future<PickedProfileImage?> pickFromCamera() async {
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 90,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    return PickedProfileImage(bytes: bytes, filename: file.name);
  }
}
