import 'package:material_ui/material_ui.dart';
import '../models/family.dart';
import '../models/sibling.dart';
import '../models/wash.dart';
import '../services/supabase_service.dart';

class ScoreboardScreen extends StatefulWidget {
  final Family family;
  final VoidCallback onResetDone;

  const ScoreboardScreen({
    super.key,
    required this.family,
    required this.onResetDone,
  });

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
      if (!mounted) return;
      setState(() {
        _siblings = siblings;
        _washes = washes;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _confirmReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Reset Wash Counters?'),
        content: const Text('This will delete all logged washes and reset starting totals to 0 for all siblings, restarting the rotation fresh. Are you sure?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset All'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() => _isLoading = true);
      try {
        await SupabaseService.instance.resetFamilyCounters(widget.family.id);
        await _loadData();
        widget.onResetDone();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Wash counters have been reset successfully!')),
        );
      } catch (e) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error resetting counters: $e')),
        );
      }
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Scoreboard - Total Washes', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.teal)),
              OutlinedButton.icon(
                onPressed: _confirmReset,
                icon: const Icon(Icons.refresh, color: Colors.red),
                label: const Text('Reset Counters', style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          sortedSiblings.isEmpty
              ? const Card(child: Padding(padding: EdgeInsets.all(16.0), child: Text('No siblings found.')))
              : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: sortedSiblings.length,
                  itemBuilder: (context, index) {
                    final rank = index + 1;
                    final s = sortedSiblings[index];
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
                  },
                ),
        ],
      ),
    );
  }
}
