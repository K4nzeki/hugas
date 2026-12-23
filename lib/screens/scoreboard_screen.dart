import 'package:flutter/material.dart';
import '../models/family.dart';
import '../models/sibling.dart';
import '../models/wash.dart';
import '../services/supabase_service.dart';

class ScoreboardScreen extends StatefulWidget {
  final Family family;
  const ScoreboardScreen({super.key, required this.family});

  @override
  State<ScoreboardScreen> createState() => _ScoreboardScreenState();
}

class _ScoreboardScreenState extends State<ScoreboardScreen> {
  bool _isLoading = true;
  List<Sibling> _siblings = [];
  List<Wash> _washes = [];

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
      setState(() {
        _siblings = siblings;
        _washes = washes;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final confirmedWashes = _washes.where((w) => w.status == 'confirmed').toList();

    Map<String, int> allTimeTotals = {};
    Map<String, int> weeklyTotals = {};
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));

    for (var s in _siblings) {
      allTimeTotals[s.id] = s.startingTotal;
      weeklyTotals[s.id] = 0;
    }

    for (var w in confirmedWashes) {
      allTimeTotals[w.washerId] = (allTimeTotals[w.washerId] ?? 0) + 1;
      if (w.loggedAt.isAfter(startOfWeek)) {
        weeklyTotals[w.washerId] = (weeklyTotals[w.washerId] ?? 0) + 1;
      }
    }

    // Sort siblings by all time washes descending
    final sortedSiblings = List<Sibling>.from(_siblings);
    sortedSiblings.sort((a, b) => (allTimeTotals[b.id] ?? 0).compareTo(allTimeTotals[a.id] ?? 0));

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Scoreboard - Total Washes', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.teal)),
          const SizedBox(height: 16),
          ...sortedSiblings.asMap().entries.map((entry) {
            final rank = entry.key + 1;
            final s = entry.value;
            final allTime = allTimeTotals[s.id] ?? 0;
            final weekly = weeklyTotals[s.id] ?? 0;

            return Card(
              elevation: 3,
              margin: const EdgeInsets.symmetric(vertical: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: rank == 1 ? Colors.amber : Colors.teal.shade100,
                  child: Text('$rank', style: TextStyle(fontWeight: FontWeight.bold, color: rank == 1 ? Colors.white : Colors.teal.shade900)),
                ),
                title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                subtitle: Text('Weekly Washes: $weekly | Starting Total: ${s.startingTotal}'),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('$allTime', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.teal)),
                    const Text('All-Time', style: TextStyle(fontSize: 10, color: Colors.grey)),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
