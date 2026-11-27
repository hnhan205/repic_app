import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:repic_app/constants/app_constants.dart';
import 'package:repic_app/database/app_database.dart';
import 'package:repic_app/models/category/category.dart';
import 'package:repic_app/models/photo/photo.dart';
import 'package:repic_app/models/session/session.dart';
import 'package:repic_app/repositories/category/category_repository.dart';
import 'package:repic_app/repositories/photo/photo_repository.dart';
import 'package:repic_app/repositories/session/session_repository.dart';
import 'package:repic_app/storage/image_storage.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Database db;
  late AppDatabase appDatabase;
  late CategoryRepository categoryRepository;
  late SessionRepository sessionRepository;
  late PhotoRepository photoRepository;

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: AppConstants.dbVersion,
        onConfigure: AppDatabase.onConfigure,
        onCreate: AppDatabase.onCreate,
      ),
    );
    appDatabase = AppDatabase.forTest(db);
    categoryRepository = CategoryRepository(appDatabase);
    sessionRepository = SessionRepository(appDatabase);
    photoRepository = PhotoRepository(appDatabase);
  });

  tearDown(() async {
    await db.close();
  });

  group('Models & Constants', () {
    test('AppConstants has expected defaults', () {
      expect(AppConstants.dbName, 'repic.db');
      expect(AppConstants.dbVersion, 2);
      expect(AppConstants.gridColumns, 3);
      expect(AppConstants.photosFolderName, 'repic_photos');
      expect(AppConstants.defaultCategories.length, 4);
      expect(AppConstants.defaultCategories.first.id, 'cat_study');
    });

    test('Category toMap/fromMap/copyWith', () {
      const cat = Category(
        id: 'cat_custom',
        name: 'Sức khỏe',
        colorValue: 0xFFEF4444,
        isDefault: false,
      );
      final mapped = Category.fromMap(cat.toMap());
      expect(mapped, cat);

      final updated = cat.copyWith(name: 'Thể thao', isDefault: true);
      expect(updated.name, 'Thể thao');
      expect(updated.isDefault, isTrue);
      expect(updated.id, 'cat_custom');
    });

    test('Session isBatchMode and toMap/fromMap/copyWith', () {
      final now = DateTime.fromMillisecondsSinceEpoch(1700000000000);
      final batchSession = Session(
        id: 's1',
        status: SessionStatus.active,
        createdAt: now,
      );
      expect(batchSession.isBatchMode, isTrue);
      expect(Session.fromMap(batchSession.toMap()), batchSession);

      final categorized = batchSession.copyWith(activeCategoryId: 'cat_study');
      expect(categorized.isBatchMode, isFalse);
      expect(categorized.activeCategoryId, 'cat_study');

      final cleared = categorized.copyWith(clearActiveCategoryId: true);
      expect(cleared.isBatchMode, isTrue);
      expect(cleared.activeCategoryId, isNull);
    });

    test('Photo toMap/fromMap/copyWith', () {
      final now = DateTime.fromMillisecondsSinceEpoch(1700000000000);
      final photo = Photo(
        id: 'p1',
        imagePath: '/tmp/p1.jpg',
        categoryId: 'cat_work',
        sessionId: 's1',
        note: 'Hóa đơn ăn trưa',
        createdAt: now,
      );
      expect(Photo.fromMap(photo.toMap()), photo);

      final clearedNote = photo.copyWith(clearNote: true);
      expect(clearedNote.note, isNull);

      final uncategorized = photo.copyWith(clearCategoryId: true);
      expect(uncategorized.categoryId, isNull);
      expect(uncategorized.sessionId, 's1');
    });
  });

  group('CategoryRepository', () {
    test('seeds 4 default categories on database creation', () async {
      final categories = await categoryRepository.getAllCategories();
      expect(categories.length, 4);
      expect(
        categories.map((c) => c.id),
        containsAll(['cat_study', 'cat_work', 'cat_personal', 'cat_other']),
      );
    });

    test('insertCategory and getCategoryById', () async {
      const custom = Category(
        id: 'cat_travel',
        name: 'Du lịch',
        colorValue: 0xFF0EA5E9,
        isDefault: false,
      );
      await categoryRepository.insertCategory(custom);

      final fetched = await categoryRepository.getCategoryById('cat_travel');
      expect(fetched, custom);
      expect(await categoryRepository.getCategoryById('missing'), isNull);
    });
  });

  group('SessionRepository', () {
    test('CRUD and getActiveSession', () async {
      final t1 = DateTime.fromMillisecondsSinceEpoch(1700000001000);
      final t2 = DateTime.fromMillisecondsSinceEpoch(1700000002000);

      final closedSession = Session(
        id: 's_closed',
        activeCategoryId: 'cat_study',
        status: SessionStatus.closed,
        createdAt: t1,
      );
      final activeSession = Session(
        id: 's_active',
        status: SessionStatus.active,
        createdAt: t2,
      );

      await sessionRepository.createSession(closedSession);
      await sessionRepository.createSession(activeSession);

      final current = await sessionRepository.getActiveSession();
      expect(current, activeSession);

      final updated = activeSession.copyWith(
        activeCategoryId: 'cat_work',
        status: SessionStatus.closed,
      );
      await sessionRepository.updateSession(updated);

      expect(await sessionRepository.getActiveSession(), isNull);
      expect(await sessionRepository.getSessionById('s_active'), updated);

      await sessionRepository.deleteSession('s_active');
      expect(await sessionRepository.getSessionById('s_active'), isNull);
    });
  });

  group('PhotoRepository', () {
    test('insert, query, update, batch assign, and delete photos', () async {
      final session1 = Session(
        id: 's1',
        status: SessionStatus.active,
        createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
      );
      final session2 = Session(
        id: 's2',
        activeCategoryId: 'cat_study',
        status: SessionStatus.closed,
        createdAt: DateTime.fromMillisecondsSinceEpoch(1700000005000),
      );
      await sessionRepository.createSession(session1);
      await sessionRepository.createSession(session2);

      final p1 = Photo(
        id: 'p1',
        imagePath: '/photos/1.jpg',
        sessionId: 's1',
        createdAt: DateTime.fromMillisecondsSinceEpoch(1700000001000),
      );
      final p2 = Photo(
        id: 'p2',
        imagePath: '/photos/2.jpg',
        sessionId: 's1',
        createdAt: DateTime.fromMillisecondsSinceEpoch(1700000002000),
      );
      final p3 = Photo(
        id: 'p3',
        imagePath: '/photos/3.jpg',
        categoryId: 'cat_study',
        sessionId: 's2',
        createdAt: DateTime.fromMillisecondsSinceEpoch(1700000003000),
      );

      await photoRepository.insertPhoto(p1);
      await photoRepository.insertPhoto(p2);
      await photoRepository.insertPhoto(p3);

      final all = await photoRepository.getAllPhotos();
      expect(all.map((p) => p.id), ['p3', 'p2', 'p1']);

      final uncategorized = await photoRepository.getUncategorizedPhotos();
      expect(uncategorized.map((p) => p.id), ['p2', 'p1']);

      final studyPhotos = await photoRepository.getPhotosByCategory('cat_study');
      expect(studyPhotos.map((p) => p.id), ['p3']);

      await photoRepository.assignCategoryToSessionPhotos('s1', 'cat_work');
      expect(await photoRepository.getUncategorizedPhotos(), isEmpty);
      final workPhotos = await photoRepository.getPhotosByCategory('cat_work');
      expect(workPhotos.map((p) => p.id), ['p2', 'p1']);

      await photoRepository.updatePhotoCategory('p1', null);
      expect(
        (await photoRepository.getUncategorizedPhotos()).map((p) => p.id),
        ['p1'],
      );

      await photoRepository.deletePhoto('p3');
      expect(
        (await photoRepository.getPhotosBySession('s2')),
        isEmpty,
      );

      await photoRepository.deletePhotosBySession('s1');
      expect(await photoRepository.getAllPhotos(), isEmpty);
    });
  });

  group('ImageStorage', () {
    late Directory tempDir;
    late ImageStorage imageStorage;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('repic_storage_test_');
      imageStorage = ImageStorage(
        baseDirectoryProvider: () async => tempDir,
      );
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('saveImage, exists, and deleteImage', () async {
      final sourceFile = File(p.join(tempDir.path, 'source.jpg'));
      await sourceFile.writeAsBytes([1, 2, 3, 4]);

      final savedPath = await imageStorage.saveImage(
        sourceFile.path,
        fileName: 'custom_photo.jpg',
      );

      expect(
        savedPath,
        p.join(tempDir.path, AppConstants.photosFolderName, 'custom_photo.jpg'),
      );
      expect(await imageStorage.exists(savedPath), isTrue);

      await imageStorage.deleteImage(savedPath);
      expect(await imageStorage.exists(savedPath), isFalse);
    });
  });
}
