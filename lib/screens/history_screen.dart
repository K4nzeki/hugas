import 'package:flutter/material.dart';
import '../models/family.dart';
import '../models/wash.dart';
import '../models/sibling.dart';
import '../services/supabase_service.dart';

class HistoryScreen extends StatefulWidget {
  final Family family;
  const HistoryScreen({super.key, required this.family});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  bool _isLoading = true;
  List<Wash> _washes = [];
  List<Sibling> _siblings = [];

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

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('History & Audit Trail', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.teal)),
          const SizedBox(height: 8),
          const Text('Every wash log, confirmation, and correction is recorded here securely.', style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 16),
          ..._washes.map((w) {
            final washer = _siblings.firstWhere((s) => s.id == w.washerId, orElse: () => Sibling(id: '', familyId: '', name: 'Unknown', ageOrder: 0, startingTotal: 0, isAway: false, createdAt: DateTime.now()));
            final confirmer = w.confirmedById != null
                ? _siblings.firstWhere((s) => s.id == w.confirmedById, orElse: () => Sibling(id: '', familyId: '', name: 'Unknown', ageOrder: 0, startingTotal: 0, isAway: false, createdAt: DateTime.now()))
                : null;

            return Card(
              margin: const EdgeInsets.symmetric(vertical: 6),
              child: ListTile(
                leading: Icon(
                  w.status == 'confirmed' ? Icons.check_circle_outline : Icons.history,
                  color: w.status == 'confirmed' ? Colors.green : Colors.orange,
                ),
                title: Text('${washer.name} washed'),
                subtitle: Text('Logged at: ${w.loggedAt}\nStatus: ${w.status}${confirmer != null ? ' | Confirmed by: ${confirmer.name}' : ''}'),
                isThreeLine: true,
              ),
            );
          }),
        ],
      ),
    );
  }
}
