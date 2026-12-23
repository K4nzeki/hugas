import 'package:flutter/material.dart';
import '../models/family.dart';
import 'today_screen.dart';
import 'week_screen.dart';
import 'scoreboard_screen.dart';
import 'history_screen.dart';

class MainScreen extends StatefulWidget {
  final Family family;
  const MainScreen({super.key, required this.family});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final screens = [
      TodayScreen(family: widget.family),
      WeekScreen(family: widget.family),
      ScoreboardScreen(family: widget.family),
      HistoryScreen(family: widget.family),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('Hugas Turn (${widget.family.familyCode})'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        selectedItemColor: Colors.teal,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.today), label: 'Today'),
          BottomNavigationBarItem(icon: Icon(Icons.view_week), label: 'Week'),
          BottomNavigationBarItem(icon: Icon(Icons.leaderboard), label: 'Scoreboard'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'History'),
        ],
      ),
    );
  }
}
