import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/family.dart';
import '../services/app_store.dart';
import '../widgets/feedback_widgets.dart';
import 'today_screen.dart';
import 'week_screen.dart';
import 'scoreboard_screen.dart';
import 'history_screen.dart';
import 'settings_screen.dart';
import 'setup_screen.dart';

class MainScreen extends StatefulWidget {
  final Family family;
  const MainScreen({super.key, required this.family});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _bottomNavIndex = 0; // 0: My Turn, 1: Week, 2: Scoreboard, 3: History
  late AppStore _store;
  bool _isStoreInitialized = false;

  @override
  void initState() {
    super.initState();
    _store = AppStore();
    _initStoreAndVerifyProfile();
  }

  Future<void> _initStoreAndVerifyProfile() async {
    await _store.initStore(widget.family);
    // Ensure we fetch from network so newly registered siblings are loaded immediately
    await _store.refreshFromNetwork();

    _store.addListener(_onStoreUpdate);

    final prefs = await SharedPreferences.getInstance();
    final deviceSiblingId = prefs.getString('device_sibling_id');

    if (deviceSiblingId == null || deviceSiblingId.isEmpty) {
      _redirectToRegistration();
      return;
    }

    var foundSibling = _store.siblings.where((s) => s.id == deviceSiblingId);
    if (foundSibling.isEmpty) {
      // Retry refresh once in case network was slow
      await _store.refreshFromNetwork();
      foundSibling = _store.siblings.where((s) => s.id == deviceSiblingId);

      if (foundSibling.isEmpty && _store.siblings.isNotEmpty) {
        // Fallback to first available sibling to prevent registration loop
        await prefs.setString('device_sibling_id', _store.siblings.first.id);
      } else if (foundSibling.isEmpty) {
        _redirectToRegistration();
        return;
      }
    }

    if (!mounted) return;
    setState(() {
      _isStoreInitialized = true;
    });
  }

  void _redirectToRegistration() {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const SetupScreen()),
    );
  }

  void _onStoreUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _store.removeListener(_onStoreUpdate);
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isStoreInitialized || !_store.isInitialized) {
      return Scaffold(
        appBar: AppBar(title: Text('Hugas Turn (${widget.family.familyCode})')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final currentUser = _store.currentUser;
    if (currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('Please register your profile for this device.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Hugas Turn - ${currentUser.name}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Family Settings (Eldest Only)',
            onPressed: () {
              HugasHaptics.light();
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SettingsScreen(
                    family: widget.family,
                    currentUser: currentUser,
                    siblings: _store.siblings,
                    appStore: _store,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      // IndexedStack ensures 0ms tab switching delay and preserves state
      body: IndexedStack(
        index: _bottomNavIndex,
        children: [
          TodayScreen(family: widget.family, appStore: _store),
          WeekScreen(family: widget.family, appStore: _store),
          ScoreboardScreen(family: widget.family, appStore: _store),
          HistoryScreen(family: widget.family, appStore: _store),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _bottomNavIndex,
        onDestinationSelected: (index) {
          HugasHaptics.light();
          setState(() => _bottomNavIndex = index);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'My Turn'),
          NavigationDestination(icon: Icon(Icons.view_week_outlined), selectedIcon: Icon(Icons.view_week), label: 'Week'),
          NavigationDestination(icon: Icon(Icons.leaderboard_outlined), selectedIcon: Icon(Icons.leaderboard), label: 'Scoreboard'),
          NavigationDestination(icon: Icon(Icons.history_outlined), selectedIcon: Icon(Icons.history), label: 'History'),
        ],
      ),
    );
  }
}
