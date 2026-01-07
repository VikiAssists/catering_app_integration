// lib/main.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';

import 'package:catering_app/screens/tabs.dart';
import 'package:catering_app/screens/orders_screen.dart';
import 'package:catering_app/screens/edit_menu_items_screen.dart';
import 'package:catering_app/screens/OrderPlacementScreen.dart';
import 'package:catering_app/screens/manager/manager_calendar_screen.dart';

import 'package:catering_app/models/menu-item.dart';

// 🔥 REQUIRED for Firebase
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const App());
}

final theme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    // brightness: Brightness.dark,
    seedColor: const Color.fromARGB(255, 0, 128, 0),
  ),
  textTheme: GoogleFonts.latoTextTheme(),
);

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Catering App',
      theme: theme,
      home: const TabsScreen(),

      /// Routes WITHOUT arguments
      routes: {
        OrdersScreen.routeName: (ctx) => const ManagerCalendarScreen(),
      },

      /// Routes WITH arguments
      onGenerateRoute: (settings) {
        if (settings.name == EditMenuItemsScreen.routeName) {
          final args = settings.arguments as Map<String, dynamic>?;

          if (args != null &&
              args['plateTitle'] != null &&
              args['menuItems'] != null) {
            return MaterialPageRoute(
              builder: (ctx) => EditMenuItemsScreen(
                plateTitle: args['plateTitle'],
                menuItems: args['menuItems'] as List<MenuItem>,
              ),
            );
          }

          return _errorRoute('Invalid args for EditMenuItemsScreen');
        }

        if (settings.name == OrderPlacementScreen.routeName) {
          final args = settings.arguments as Map<String, dynamic>?;

          if (args != null &&
              args['plateTitle'] != null &&
              args['menuItems'] != null) {
            return MaterialPageRoute(
              builder: (ctx) => OrderPlacementScreen(
                plateTitle: args['plateTitle'],
                menuItems: args['menuItems'] as List<MenuItem>,
              ),
            );
          }

          return _errorRoute('Invalid args for OrderPlacementScreen');
        }

        return null;
      },
    );
  }

  /// Simple reusable error route
  static MaterialPageRoute _errorRoute(String message) {
    return MaterialPageRoute(
      builder: (_) => Scaffold(
        body: Center(child: Text(message)),
      ),
    );
  }
}
