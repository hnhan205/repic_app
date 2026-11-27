import 'package:flutter/material.dart';
import 'package:repic_app/models/photo/photo.dart';
import 'package:repic_app/screens/camera/camera_screen.dart';
import 'package:repic_app/screens/gallery/gallery_screen.dart';
import 'package:repic_app/screens/gallery/photo_detail_screen.dart';
import 'package:repic_app/screens/home/home_pager_screen.dart';

class AppRoutes {
  AppRoutes._();

  static const String home = '/';
  static const String camera = '/camera';
  static const String gallery = '/gallery';
  static const String photoDetail = '/photo-detail';

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case home:
        return MaterialPageRoute(
          builder: (_) => const HomePagerScreen(),
          settings: settings,
        );
      case camera:
        return MaterialPageRoute(
          builder: (_) => const CameraScreen(),
          settings: settings,
        );
      case gallery:
        return MaterialPageRoute(
          builder: (_) => const GalleryScreen(),
          settings: settings,
        );
      case photoDetail:
        final photo = settings.arguments;
        if (photo is Photo) {
          return MaterialPageRoute(
            builder: (_) => PhotoDetailScreen(photo: photo),
            settings: settings,
          );
        }
        return MaterialPageRoute(
          builder: (_) => const Scaffold(
            body: Center(
              child: Text('Không tìm thấy thông tin ảnh'),
            ),
          ),
          settings: settings,
        );
      default:
        return MaterialPageRoute(
          builder: (_) => const HomePagerScreen(),
          settings: settings,
        );
    }
  }
}
