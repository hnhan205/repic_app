import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:repic_app/app/routes/app_routes.dart';
import 'package:repic_app/app/theme/app_theme.dart';
import 'package:repic_app/database/app_database.dart';
import 'package:repic_app/providers/category/category_provider.dart';
import 'package:repic_app/providers/photo/photo_provider.dart';
import 'package:repic_app/providers/session/session_provider.dart';
import 'package:repic_app/providers/theme/theme_provider.dart';
import 'package:repic_app/repositories/category/category_repository.dart';
import 'package:repic_app/repositories/photo/photo_repository.dart';
import 'package:repic_app/repositories/session/session_repository.dart';
import 'package:repic_app/services/category/category_service.dart';
import 'package:repic_app/services/photo/photo_service.dart';
import 'package:repic_app/services/session/session_service.dart';
import 'package:repic_app/services/storage/storage_service.dart';
import 'package:repic_app/storage/image_storage.dart';

class RepicApp extends StatelessWidget {
  const RepicApp({super.key});

  @override
  Widget build(BuildContext context) {
    final database = AppDatabase.instance;
    final imageStorage = ImageStorage();

    final categoryRepository = CategoryRepository(database);
    final sessionRepository = SessionRepository(database);
    final photoRepository = PhotoRepository(database);

    final storageService = StorageService(imageStorage);
    final categoryService = CategoryService(categoryRepository);
    final sessionService = SessionService(
      sessionRepository,
      photoRepository,
      storageService,
    );
    final photoService = PhotoService(photoRepository, storageService);

    return MultiProvider(
      providers: [
        Provider<AppDatabase>.value(value: database),
        Provider<ImageStorage>.value(value: imageStorage),
        Provider<CategoryRepository>.value(value: categoryRepository),
        Provider<SessionRepository>.value(value: sessionRepository),
        Provider<PhotoRepository>.value(value: photoRepository),
        Provider<StorageService>.value(value: storageService),
        Provider<CategoryService>.value(value: categoryService),
        Provider<SessionService>.value(value: sessionService),
        Provider<PhotoService>.value(value: photoService),
        ChangeNotifierProvider<ThemeProvider>(
          create: (_) => ThemeProvider(),
        ),
        ChangeNotifierProvider<CategoryProvider>(
          create: (_) => CategoryProvider(categoryService),
        ),
        ChangeNotifierProvider<SessionProvider>(
          create: (_) => SessionProvider(sessionService, photoService),
        ),
        ChangeNotifierProvider<PhotoProvider>(
          create: (_) => PhotoProvider(photoService),
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            title: 'Repic',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeProvider.themeMode,
            themeAnimationDuration: const Duration(milliseconds: 240),
            initialRoute: AppRoutes.home,
            onGenerateRoute: AppRoutes.onGenerateRoute,
          );
        },
      ),
    );
  }
}
