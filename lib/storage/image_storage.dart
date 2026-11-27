import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../constants/app_constants.dart';

class ImageStorage {
  ImageStorage({
    Future<Directory> Function()? baseDirectoryProvider,
  }) : _baseDirectoryProvider =
            baseDirectoryProvider ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _baseDirectoryProvider;

  Future<Directory> _getPhotosDirectory() async {
    final baseDir = await _baseDirectoryProvider();
    final photosDir = Directory(
      p.join(baseDir.path, AppConstants.photosFolderName),
    );
    if (!await photosDir.exists()) {
      await photosDir.create(recursive: true);
    }
    return photosDir;
  }

  Future<String> saveImage(String sourcePath, {String? fileName}) async {
    final sourceFile = File(sourcePath);
    if (!await sourceFile.exists()) {
      throw FileSystemException('Source image file does not exist', sourcePath);
    }

    final photosDir = await _getPhotosDirectory();
    final ext = p.extension(sourcePath);
    final targetName = (fileName != null && fileName.isNotEmpty)
        ? fileName
        : 'repic_${DateTime.now().microsecondsSinceEpoch}$ext';
    final targetPath = p.join(photosDir.path, targetName);

    final savedFile = await sourceFile.copy(targetPath);
    return savedFile.path;
  }

  Future<void> deleteImage(String imagePath) async {
    final file = File(imagePath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<bool> exists(String imagePath) async {
    return File(imagePath).exists();
  }
}
