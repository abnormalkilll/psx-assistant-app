import 'package:app_dev/screens/alerts_screen.dart';
import 'package:app_dev/screens/daily_close_screen.dart';
import 'package:flutter/material.dart';
import 'package:app_dev/screens/watchlist_screen.dart';

class HomeShell extends StatefulWidget{
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell>{
  int selected = 0;
  final List<Widget> screens = const [
    WatchlistScreen(),
    DailyCloseScreen(),
    AlertsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: selected,
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selected,
        onDestinationSelected: (int index) {
          setState(() {
            selected = index;
          });
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.show_chart), label: "Watchlist"),
          NavigationDestination(icon: Icon(Icons.summarize), label: "Daily Summary"),
          NavigationDestination(icon: Icon(Icons.notifications), label: "Alerts"),
        ],
      ),
    );
  }
}