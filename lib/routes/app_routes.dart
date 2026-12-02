import 'package:flutter/material.dart';

import '../screens/auth_screen.dart';
import '../screens/create_post_screen.dart';
import '../screens/home_shell.dart';

class AppRoutes {
  AppRoutes._();

  static const String auth = '/auth';
  static const String home = '/';
  static const String createPost = '/create-post';

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case auth:
        return MaterialPageRoute(
          builder: (_) => const AuthScreen(),
          settings: settings,
        );
      case createPost:
        return MaterialPageRoute(
          builder: (_) => const CreatePostScreen(),
          settings: settings,
        );
      case home:
      default:
        return MaterialPageRoute(
          builder: (_) => const HomeShell(),
          settings: settings,
        );
    }
  }
}