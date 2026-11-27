import 'package:repic_app/storage/image_storage.dart';

class StorageService {
  final ImageStorage _imageStorage;

  StorageService(this._imageStorage);

  Future<String> saveImage(String sourcePath, {String? fileName}) {
    return _imageStorage.saveImage(sourcePath, fileName: fileName);
  }

  Future<void> deleteImage(String imagePath) {
    return _imageStorage.deleteImage(imagePath);
  }

  Future<bool> exists(String imagePath) {
    return _imageStorage.exists(imagePath);
  }
}
