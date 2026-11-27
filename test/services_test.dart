import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:repic_app/constants/app_constants.dart';
import 'package:repic_app/database/app_database.dart';
import 'package:repic_app/models/session/session.dart';
import 'package:repic_app/providers/theme/theme_provider.dart';
import 'package:repic_app/repositories/category/category_repository.dart';
import 'package:repic_app/repositories/photo/photo_repository.dart';
import 'package:repic_app/repositories/session/session_repository.dart';
import 'package:repic_app/services/category/category_service.dart';
import 'package:repic_app/services/photo/photo_service.dart';
import 'package:repic_app/services/session/session_service.dart';
import 'package:repic_app/services/storage/storage_service.dart';
import 'package:repic_app/storage/image_storage.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Database db;
  late Directory tempDir;
  late PhotoRepository photoRepository;
  late SessionRepository sessionRepository;
  late StorageService storageService;
  late SessionService sessionService;
  late PhotoService photoService;

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: AppConstants.dbVersion,
        onConfigure: AppDatabase.onConfigure,
        onCreate: AppDatabase.onCreate,
      ),
    );
    tempDir = await Directory.systemTemp.createTemp('repic_service_test_');
    final appDb = AppDatabase.forTest(db);
    photoRepository = PhotoRepository(appDb);
    sessionRepository = SessionRepository(appDb);
    storageService = StorageService(
      ImageStorage(baseDirectoryProvider: () async => tempDir),
    );
    sessionService = SessionService(
      sessionRepository,
      photoRepository,
      storageService,
    );
    photoService = PhotoService(photoRepository, storageService);
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<String> createTempSourceImage(String name) async {
    final file = File(p.join(tempDir.path, name));
    await file.writeAsBytes([10, 20, 30, 40]);
    return file.path;
  }

  test('Batch Mode captures uncategorized photos then assigns on endSession',
      () async {
    final session = await sessionService.startSession();
    expect(session.isBatchMode, isTrue);

    final src1 = await createTempSourceImage('a.jpg');
    final src2 = await createTempSourceImage('b.jpg');
    final p1 = await photoService.captureAndSavePhoto(
      tempImagePath: src1,
      session: session,
    );
    final p2 = await photoService.captureAndSavePhoto(
      tempImagePath: src2,
      session: session,
    );

    expect(p1.categoryId, isNull);
    expect(p2.categoryId, isNull);

    final closed = await sessionService.endSession(
      session,
      batchCategoryId: 'cat_study',
    );
    expect(closed.status, SessionStatus.closed);

    final studyPhotos = await photoService.getPhotos(categoryId: 'cat_study');
    expect(studyPhotos.length, 2);
    expect(await photoService.getPhotos(uncategorizedOnly: true), isEmpty);
  });

  test('Pre-selected Mode tags photos immediately and supports Mixed Rule',
      () async {
    final session =
        await sessionService.startSession(activeCategoryId: 'cat_work');
    expect(session.isBatchMode, isFalse);

    final src = await createTempSourceImage('work.jpg');
    final photo = await photoService.captureAndSavePhoto(
      tempImagePath: src,
      session: session,
    );
    expect(photo.categoryId, 'cat_work');

    await photoService.changePhotoCategory(photo.id, 'cat_personal');
    final personal = await photoService.getPhotos(categoryId: 'cat_personal');
    expect(personal.map((e) => e.id), [photo.id]);
  });

  test('discardSession removes both stored files and DB records', () async {
    final session = await sessionService.startSession();
    final src = await createTempSourceImage('temp.jpg');
    final photo = await photoService.captureAndSavePhoto(
      tempImagePath: src,
      session: session,
    );

    expect(await storageService.exists(photo.imagePath), isTrue);

    await sessionService.discardSession(session);

    expect(await storageService.exists(photo.imagePath), isFalse);
    expect(await photoService.getPhotos(), isEmpty);
    expect(await sessionService.getActiveSession(), isNull);
  });

  test('deletePhoto removes stored file and DB record', () async {
    final session =
        await sessionService.startSession(activeCategoryId: 'cat_other');
    final src = await createTempSourceImage('del.jpg');
    final photo = await photoService.captureAndSavePhoto(
      tempImagePath: src,
      session: session,
    );

    await photoService.deletePhoto(photo);

    expect(await storageService.exists(photo.imagePath), isFalse);
    expect(await photoService.getPhotos(), isEmpty);
  });

  test('deletePhotos removes multiple stored files and DB records', () async {
    final session =
        await sessionService.startSession(activeCategoryId: 'cat_work');
    final src1 = await createTempSourceImage('m1.jpg');
    final src2 = await createTempSourceImage('m2.jpg');
    final p1 = await photoService.captureAndSavePhoto(
      tempImagePath: src1,
      session: session,
    );
    final p2 = await photoService.captureAndSavePhoto(
      tempImagePath: src2,
      session: session,
    );

    await photoService.deletePhotos([p1, p2]);

    expect(await storageService.exists(p1.imagePath), isFalse);
    expect(await storageService.exists(p2.imagePath), isFalse);
    expect(await photoService.getPhotos(), isEmpty);
  });

  test('CategoryService creates custom category and rejects empty name',
      () async {
    final categoryService = CategoryService(
      CategoryRepository(AppDatabase.forTest(db)),
    );
    final created = await categoryService.createCategory(
      name: '  Hóa đơn  ',
      colorValue: 0xFFDC2626,
    );
    expect(created.name, 'Hóa đơn');
    expect(created.colorValue, 0xFFDC2626);
    expect(created.isDefault, isFalse);

    final all = await categoryService.getCategories();
    expect(all.any((c) => c.id == created.id), isTrue);

    expect(
      () => categoryService.createCategory(name: '   ', colorValue: 0xFFDC2626),
      throwsArgumentError,
    );
  });

  test('ThemeProvider toggles between light and dark mode', () {
    final themeProvider = ThemeProvider();
    expect(themeProvider.themeMode, ThemeMode.light);
    expect(themeProvider.isDarkMode, isFalse);

    themeProvider.toggleTheme();
    expect(themeProvider.themeMode, ThemeMode.dark);
    expect(themeProvider.isDarkMode, isTrue);

    themeProvider.toggleTheme();
    expect(themeProvider.themeMode, ThemeMode.light);
  });
}
