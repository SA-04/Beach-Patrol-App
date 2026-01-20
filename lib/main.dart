import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map_tile_caching/flutter_map_tile_caching.dart';
import 'screens/dashboard_screen.dart';
import 'services/gps_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize tile caching for offline maps
  try {
    print('Initializing FMTC...');
    await FMTCObjectBoxBackend().initialise();
    print('FMTC backend initialized');

    // Check if store exists, if not create it
    final storeExists = await FMTCStore('mapCache').manage.ready;
    if (!storeExists) {
      print('Creating mapCache store...');
      await FMTCStore('mapCache').manage.createAsync();
      print('mapCache store created');
    } else {
      print('mapCache store already exists');
    }

    final length = await FMTCStore('mapCache').stats.length;
    print('Current cache contains: $length tiles');
  } catch (e, stackTrace) {
    print('Error initializing FMTC: $e');
    print('Stack trace: $stackTrace');
  }

  runApp(const BeachPatrolApp());
}

class BeachPatrolApp extends StatelessWidget {
  const BeachPatrolApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<GpsService>(
          create: (_) => GpsService(),
          dispose: (_, service) => service.dispose(),
        ),
      ],
      child: MaterialApp(
        title: 'Beach Patrol',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          primarySwatch: Colors.blue,
          primaryColor: const Color(0xFF2196F3),
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF2196F3),
            brightness: Brightness.light,
          ),
          useMaterial3: true,
          appBarTheme: const AppBarTheme(
            elevation: 2,
            centerTitle: true,
            backgroundColor: Color(0xFF2196F3),
            foregroundColor: Colors.white,
          ),
          floatingActionButtonTheme: const FloatingActionButtonThemeData(
            backgroundColor: Color(0xFF2196F3),
            foregroundColor: Colors.white,
          ),
          inputDecorationTheme: InputDecorationTheme(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            filled: true,
            fillColor: Colors.grey[50],
          ),
        ),
        home: const DashboardScreen(),
      ),
    );
  }
}
