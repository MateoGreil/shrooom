import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

class FakeImagePicker extends ImagePickerPlatform {
  final List<XFile> gallery = [];
  XFile? camera;
  int? requestedLimit;

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async => source == ImageSource.camera ? camera : null;

  @override
  Future<List<XFile>> getMultiImageWithOptions({
    MultiImagePickerOptions options = const MultiImagePickerOptions(),
  }) async {
    requestedLimit = options.limit;
    return List.of(gallery);
  }
}
