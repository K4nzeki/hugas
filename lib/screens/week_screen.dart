import 'package:flutter/material.dart';
import '../models/family.dart';
import '../models/sibling.dart';
import '../models/wash.dart';
import '../services/supabase_service.dart';

class WeekScreen extends StatefulWidget {
  final Family family;
  const WeekScreen({super.key, required this.family});

  @override
  State<WeekScreen> createState() => _WeekScreenState();
}

class _WeekScreenState extends State<WeekScreen> {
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

  Future<void> _toggleAway(Sibling sibling) async {
    try {
      await SupabaseService.instance.updateAwayStatus(sibling.id, !sibling.isAway);
      await _loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error updating away status: $e')));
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
          const Text('Away Status Management:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('Mark dates/times when siblings are away so they are skipped in turn rotation.', style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 12),
          ..._siblings.map((s) => SwitchListTile(
                title: Text(s.name),
                subtitle: Text(s.isAway ? 'Currently Away' : 'Available'),
                value: s.isAway,
                onChanged: (_) => _toggleAway(s),
              )),
          const Divider(height: 32),
          const Text('Weekly Wash Schedule (Monday - Sunday):', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          ..._washes.map((w) {
            final washer = _siblings.firstWhere((s) => s.id == w.washerId, orElse: () => Sibling(id: '', familyId: '', name: 'Unknown', ageOrder: 0, startingTotal: 0, isAway: false, createdAt: DateTime.now()));
            return Card(
              child: ListTile(
                leading: const Icon(Icons.calendar_today, color: Colors.teal),
                title: Text('${washer.name} washed'),
                subtitle: Text('${w.loggedAt.toLocal()}'),
                trailing: Chip(
                  label: Text(w.status),
                  backgroundColor: w.status == 'confirmed' ? Colors.green.shade100 : Colors.orange.shade100,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
