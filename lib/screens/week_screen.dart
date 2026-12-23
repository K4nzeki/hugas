import 'package:material_ui/material_ui.dart';
import '../models/family.dart';
import '../models/sibling.dart';
import '../services/app_store.dart';
import '../widgets/feedback_widgets.dart';

class WeekScreen extends StatelessWidget {
  final Family family;
  final AppStore appStore;

  const WeekScreen({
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
          const Text('Weekly Wash Schedule (Monday - Sunday):', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: HugasTheme.textPrimary)),
          const SizedBox(height: 12),
          washes.isEmpty
              ? const Card(child: Padding(padding: EdgeInsets.all(16.0), child: Text('No washes recorded yet.', style: TextStyle(color: HugasTheme.textSecondary))))
              : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: washes.length,
                  itemBuilder: (context, index) {
                    final w = washes[index];
                    final washer = siblings.firstWhere((s) => s.id == w.washerId, orElse: () => Sibling(id: '', familyId: '', name: 'Unknown', ageOrder: 0, startingTotal: 0, isAway: false, createdAt: DateTime.now()));
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.calendar_today, color: HugasTheme.accentBlue),
                        title: Text('${washer.name} washed', style: const TextStyle(color: HugasTheme.textPrimary)),
                        subtitle: Text(_formatDateTime12Hour(w.loggedAt), style: const TextStyle(color: HugasTheme.textSecondary)),
                        trailing: Chip(
                          label: Text(w.status),
                          backgroundColor: w.status == 'confirmed' ? HugasTheme.confirmedGreen.withValues(alpha: 0.2) : HugasTheme.awayOrange.withValues(alpha: 0.2),
                          side: BorderSide(color: w.status == 'confirmed' ? HugasTheme.confirmedGreen : HugasTheme.awayOrange),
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
