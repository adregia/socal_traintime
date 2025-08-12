import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/trip_provider.dart';
import 'providers/saved_trips_provider.dart';
import 'screens/trip_search_screen.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize notification service
  await NotificationService().initialize();
  
  runApp(const SoCalTrainTimeApp());
}

class SoCalTrainTimeApp extends StatelessWidget {
  const SoCalTrainTimeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => TripProvider()),
        ChangeNotifierProvider(create: (_) => SavedTripsProvider()),
      ],
      child: MaterialApp(
        title: 'SoCal Train Time',
        theme: ThemeData(
          primarySwatch: Colors.blue,
          primaryColor: const Color(0xFF0066CC),
          visualDensity: VisualDensity.adaptivePlatformDensity,
        ),
        home: const TripSearchScreen(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
