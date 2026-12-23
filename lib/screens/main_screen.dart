import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/family.dart';
import '../models/sibling.dart';
import '../services/supabase_service.dart';
import 'today_screen.dart';
import 'week_screen.dart';
import 'scoreboard_screen.dart';
import 'history_screen.dart';
import 'settings_screen.dart';

class MainScreen extends StatefulWidget {
  final Family family;
  const MainScreen({super.key, required this.family});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _bottomNavIndex = 0; // 0: My Turn, 1: Week, 2: Scoreboard, 3: History
  bool _isLoading = true;
  List<Sibling> _siblings = [];
  Sibling? _deviceSibling; // The locked profile for this device

  @override
  void initState() {
    super.initState();
    _loadDeviceProfile();
  }

  Future<void> _loadDeviceProfile() async {
    setState(() => _isLoading = true);
    try {
      final siblings = await SupabaseService.instance.getSiblings(widget.family.id);
      final prefs = await SharedPreferences.getInstance();
      final deviceSiblingId = prefs.getString('device_sibling_id');

      Sibling? lockedSibling;
      if (deviceSiblingId != null) {
        lockedSibling = siblings.firstWhere(
          (s) => s.id == deviceSiblingId,
          orElse: () => siblings.isNotEmpty ? siblings.first : Sibling(id: '', familyId: '', name: 'Unknown', ageOrder: 1, startingTotal: 0, isAway: false, createdAt: DateTime.now()),
        );
      } else if (siblings.isNotEmpty) {
        lockedSibling = siblings.first;
      }

      if (!mounted) return;
      setState(() {
        _siblings = siblings;
        _deviceSibling = lockedSibling;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text('Hugas Turn (${widget.family.familyCode})'), backgroundColor: Colors.teal),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    Widget bodyWidget;
    if (_bottomNavIndex == 0) {
      bodyWidget = _deviceSibling != null
          ? TodayScreen(
              family: widget.family,
              currentUser: _deviceSibling!,
              siblings: _siblings,
              onRefreshNeeded: _loadDeviceProfile,
            )
          : const Center(child: Text('No locked profile found for this device.'));
    } else if (_bottomNavIndex == 1) {
      bodyWidget = WeekScreen(family: widget.family);
    } else if (_bottomNavIndex == 2) {
      bodyWidget = ScoreboardScreen(family: widget.family, onResetDone: _loadDeviceProfile);
    } else {
      bodyWidget = HistoryScreen(family: widget.family);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Hugas Turn - ${_deviceSibling?.name ?? "My Turn"}'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Family Settings (Eldest Only)',
            onPressed: () {
              if (_deviceSibling == null) return;
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SettingsScreen(
                    family: widget.family,
                    currentUser: _deviceSibling!,
                    siblings: _siblings,
                    onDataChanged: _loadDeviceProfile,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: bodyWidget,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _bottomNavIndex,
        onTap: (index) => setState(() => _bottomNavIndex = index),
        selectedItemColor: Colors.teal,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'My Turn'),
          BottomNavigationBarItem(icon: Icon(Icons.view_week), label: 'Week'),
          BottomNavigationBarItem(icon: Icon(Icons.leaderboard), label: 'Scoreboard'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'History'),
        ],
      ),
    );
  }
}
