import 'package:material_ui/material_ui.dart';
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

  String _formatDateTime12Hour(DateTime dt) {
    final local = dt.toLocal();
    int hour = local.hour;
    String period = hour >= 12 ? 'PM' : 'AM';
    hour = hour % 12;
    if (hour == 0) hour = 12;
    String minute = local.minute.toString().padLeft(2, '0');
    return '${local.month}/${local.day}/${local.year} at $hour:$minute $period';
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
          const Text('Weekly Wash Schedule (Monday - Sunday):', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          _washes.isEmpty
              ? const Card(child: Padding(padding: EdgeInsets.all(16.0), child: Text('No washes recorded yet.')))
              : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _washes.length,
                  itemBuilder: (context, index) {
                    final w = _washes[index];
                    final washer = _siblings.firstWhere((s) => s.id == w.washerId, orElse: () => Sibling(id: '', familyId: '', name: 'Unknown', ageOrder: 0, startingTotal: 0, isAway: false, createdAt: DateTime.now()));
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.calendar_today, color: Colors.teal),
                        title: Text('${washer.name} washed'),
                        subtitle: Text(_formatDateTime12Hour(w.loggedAt)),
                        trailing: Chip(
                          label: Text(w.status),
                          backgroundColor: w.status == 'confirmed' ? Colors.green.shade100 : Colors.orange.shade100,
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
