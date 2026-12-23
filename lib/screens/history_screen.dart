import 'package:material_ui/material_ui.dart';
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
          const Text('History & Audit Trail', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.teal)),
          const SizedBox(height: 8),
          const Text('Every wash log, confirmation, and correction is recorded here securely.', style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 16),
          _washes.isEmpty
              ? const Card(child: Padding(padding: EdgeInsets.all(16.0), child: Text('No history logs found.')))
              : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _washes.length,
                  itemBuilder: (context, index) {
                    final w = _washes[index];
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
                        subtitle: Text('Logged at: ${_formatDateTime12Hour(w.loggedAt)}\nStatus: ${w.status}${confirmer != null ? ' | Confirmed by: ${confirmer.name}' : ''}'),
                        isThreeLine: true,
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }
}
