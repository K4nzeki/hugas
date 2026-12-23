import 'package:material_ui/material_ui.dart';
import '../models/family.dart';
import '../models/sibling.dart';
import '../services/app_store.dart';
import '../widgets/feedback_widgets.dart';

class HistoryScreen extends StatelessWidget {
  final Family family;
  final AppStore appStore;

  const HistoryScreen({
    super.key,
    required this.family,
    required this.appStore,
  });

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
    final washes = appStore.washes;
    final siblings = appStore.siblings;

    return RefreshIndicator(
      onRefresh: () async {
        await appStore.refreshFromNetwork();
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('History & Audit Trail', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: HugasTheme.textPrimary)),
          const SizedBox(height: 8),
          const Text('Every wash log, confirmation, and correction is recorded here securely.', style: TextStyle(color: HugasTheme.textSecondary)),
          const SizedBox(height: 16),
          washes.isEmpty
              ? const Card(child: Padding(padding: EdgeInsets.all(16.0), child: Text('No history logs found.', style: TextStyle(color: HugasTheme.textSecondary))))
              : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: washes.length,
                  itemBuilder: (context, index) {
                    final w = washes[index];
                    final washer = siblings.firstWhere((s) => s.id == w.washerId, orElse: () => Sibling(id: '', familyId: '', name: 'Unknown', ageOrder: 0, startingTotal: 0, isAway: false, createdAt: DateTime.now()));
                    final confirmer = w.confirmedById != null
                        ? siblings.firstWhere((s) => s.id == w.confirmedById, orElse: () => Sibling(id: '', familyId: '', name: 'Unknown', ageOrder: 0, startingTotal: 0, isAway: false, createdAt: DateTime.now()))
                        : null;

                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      child: ListTile(
                        leading: Icon(
                          w.status == 'confirmed' ? Icons.check_circle_outline : Icons.history,
                          color: w.status == 'confirmed' ? HugasTheme.confirmedGreen : HugasTheme.awayOrange,
                        ),
                        title: Text('${washer.name} washed', style: const TextStyle(color: HugasTheme.textPrimary)),
                        subtitle: Text('Logged at: ${_formatDateTime12Hour(w.loggedAt)}\nStatus: ${w.status}${confirmer != null ? ' | Confirmed by: ${confirmer.name}' : ''}', style: const TextStyle(color: HugasTheme.textSecondary)),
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
