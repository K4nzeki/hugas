import 'package:flutter/material.dart';
import '../models/family.dart';
import '../models/sibling.dart';
import '../models/wash.dart';
import '../services/supabase_service.dart';

class TodayScreen extends StatefulWidget {
  final Family family;
  const TodayScreen({super.key, required this.family});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  bool _isLoading = true;
  List<Sibling> _siblings = [];
  List<Wash> _washes = [];
  Sibling? _nextSibling;
  Sibling? _currentUser; // For simulation/testing, select current sibling using this picker

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final siblings = await SupabaseService.instance.getSiblings(widget.family.id);
      final washes = await SupabaseService.instance.getWashes(widget.family.id);
      final next = await SupabaseService.instance.computeNextSibling(widget.family.id);

      setState(() {
        _siblings = siblings;
        _washes = washes;
        _nextSibling = next;
        if (_currentUser == null && siblings.isNotEmpty) {
          _currentUser = siblings.first;
        }
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error loading data: $e')));
    }
  }

  Future<void> _logWash() async {
    if (_currentUser == null) return;

    try {
      await SupabaseService.instance.logWash(
        familyId: widget.family.id,
        washerId: _currentUser!.id,
        loggedAt: DateTime.now(),
      );
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wash logged! Waiting for eldest confirmer approval.')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error logging wash: $e')));
    }
  }

  Future<void> _confirmWash(Wash wash) async {
    if (_currentUser == null) return;

    final eldestConfirmer = SupabaseService.instance.getEldestConfirmer(_siblings, wash.washerId);
    if (eldestConfirmer == null || eldestConfirmer.id != _currentUser!.id) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Fairness Rule: Only the eldest available sibling (${eldestConfirmer?.name ?? "Eldest"}) can confirm this wash!')),
      );
      return;
    }

    try {
      await SupabaseService.instance.confirmWash(
        washId: wash.id,
        confirmerId: _currentUser!.id,
      );
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wash confirmed successfully!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error confirming wash: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final todayWashes = _washes.where((w) {
      final now = DateTime.now();
      return w.loggedAt.year == now.year &&
          w.loggedAt.month == now.month &&
          w.loggedAt.day == now.day;
    }).toList();

    final pendingWashes = _washes.where((w) => w.status == 'pending').toList();

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Current User Switcher for testing/demo purposes
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Active User View:', style: TextStyle(fontWeight: FontWeight.bold)),
              DropdownButton<Sibling>(
                value: _currentUser,
                items: _siblings.map((s) => DropdownMenuItem(value: s, child: Text('${s.name} (Age ${s.ageOrder})'))).toList(),
                onChanged: (val) => setState(() => _currentUser = val),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Big Next Card
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Colors.teal, Colors.cyan]),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(color: Colors.teal.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5)),
              ],
            ),
            child: Column(
              children: [
                const Text(
                  'WHO IS NEXT TO WASH',
                  style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                ),
                const SizedBox(height: 12),
                Text(
                  _nextSibling?.name ?? 'No one available',
                  style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Fewest confirmed washes / least recently washed',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: _logWash,
                  icon: const Icon(Icons.check_circle, color: Colors.teal),
                  label: const Text('I Did The Wash (Done!)', style: TextStyle(color: Colors.teal, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Pending Approvals Banner
          if (pendingWashes.isNotEmpty) ...[
            const Text('Pending Approvals (Needs Eldest Confirmation):', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.orange)),
            const SizedBox(height: 8),
            ...pendingWashes.map((pw) {
              final washer = _siblings.firstWhere((s) => s.id == pw.washerId, orElse: () => Sibling(id: '', familyId: '', name: 'Unknown', ageOrder: 0, startingTotal: 0, isAway: false, createdAt: DateTime.now()));
              return Card(
                color: Colors.orange.shade50,
                child: ListTile(
                  leading: const Icon(Icons.hourglass_top, color: Colors.orange),
                  title: Text('${washer.name} washed at ${pw.loggedAt.hour}:${pw.loggedAt.minute.toString().padLeft(2, '0')}'),
                  subtitle: const Text('Waiting for eldest available sibling confirmation'),
                  trailing: ElevatedButton(
                    onPressed: () => _confirmWash(pw),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
                    child: const Text('Confirm'),
                  ),
                ),
              );
            }),
            const SizedBox(height: 24),
          ],

          // Today's Washes
          const Text("Today's Washes:", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          todayWashes.isEmpty
              ? const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text('No washes logged today yet. Be the first!'),
                  ),
                )
              : Column(
                  children: todayWashes.map((tw) {
                    final washer = _siblings.firstWhere((s) => s.id == tw.washerId, orElse: () => Sibling(id: '', familyId: '', name: 'Unknown', ageOrder: 0, startingTotal: 0, isAway: false, createdAt: DateTime.now()));
                    return Card(
                      child: ListTile(
                        leading: Icon(tw.status == 'confirmed' ? Icons.verified : Icons.pending, color: tw.status == 'confirmed' ? Colors.green : Colors.orange),
                        title: Text(washer.name),
                        subtitle: Text('Time: ${tw.loggedAt.hour}:${tw.loggedAt.minute.toString().padLeft(2, '0')} | Status: ${tw.status}'),
                      ),
                    );
                  }).toList(),
                ),
        ],
      ),
    );
  }
}
