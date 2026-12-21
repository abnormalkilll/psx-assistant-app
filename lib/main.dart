import 'package:app_dev/services/notification_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:app_dev/home_shell.dart';
import 'package:app_dev/providers/watchlist_provider.dart';

Future<void> main() async {

  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.instance.init();
  runApp(
    ChangeNotifierProvider(
      create: (_) => WatchlistProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PSX Assistant',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const HomeShell(),
    );
  }
}
