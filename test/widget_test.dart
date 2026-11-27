import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:repic_app/app/theme/app_theme.dart';
import 'package:repic_app/constants/app_constants.dart';
import 'package:repic_app/database/app_database.dart';
import 'package:repic_app/providers/category/category_provider.dart';
import 'package:repic_app/providers/photo/photo_provider.dart';
import 'package:repic_app/providers/session/session_provider.dart';
import 'package:repic_app/providers/theme/theme_provider.dart';
import 'package:repic_app/repositories/category/category_repository.dart';
import 'package:repic_app/repositories/photo/photo_repository.dart';
import 'package:repic_app/repositories/session/session_repository.dart';
import 'package:repic_app/screens/gallery/gallery_screen.dart';
import 'package:repic_app/services/category/category_service.dart';
import 'package:repic_app/services/photo/photo_service.dart';
import 'package:repic_app/services/session/session_service.dart';
import 'package:repic_app/services/storage/storage_service.dart';
import 'package:repic_app/storage/image_storage.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  Widget buildTestApp(Database db) {
    final appDb = AppDatabase.forTest(db);
    final storageService = StorageService(ImageStorage());
    final categoryRepo = CategoryRepository(appDb);
    final sessionRepo = SessionRepository(appDb);
    final photoRepo = PhotoRepository(appDb);

    final categoryService = CategoryService(categoryRepo);
    final sessionService = SessionService(sessionRepo, photoRepo, storageService);
    final photoService = PhotoService(photoRepo, storageService);

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => CategoryProvider(categoryService)),
        ChangeNotifierProvider(
          create: (_) => SessionProvider(sessionService, photoService),
        ),
        ChangeNotifierProvider(create: (_) => PhotoProvider(photoService)),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeProvider.themeMode,
            home: const GalleryScreen(),
          );
        },
      ),
    );
  }

  testWidgets(
      'GalleryScreen loads categories, toggles theme, and opens AddCategoryDialog',
      (WidgetTester tester) async {
    late Database db;
    await tester.runAsync(() async {
      db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: AppConstants.dbVersion,
          onConfigure: AppDatabase.onConfigure,
          onCreate: AppDatabase.onCreate,
        ),
      );
    });

    try {
      await tester.pumpWidget(buildTestApp(db));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pumpAndSettle();

      expect(find.text('REPIC'), findsOneWidget);
      expect(find.text('Tất cả'), findsOneWidget);
      expect(find.text('Học tập'), findsOneWidget);

      // Toggle dark mode via AppBar icon
      await tester.tap(find.byIcon(Icons.dark_mode_outlined));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.light_mode_outlined), findsOneWidget);

      // Open AddCategoryDialog and create a new category
      await tester.ensureVisible(find.text('Nhãn'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nhãn'));
      await tester.pumpAndSettle();

      expect(find.text('Tạo nhãn mới'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Hóa đơn');
      await tester.tap(find.text('Lưu nhãn'));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 250)),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Hóa đơn'), findsOneWidget);
    } finally {
      await tester.runAsync(() => db.close());
    }
  });
}
