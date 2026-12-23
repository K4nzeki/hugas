import 'package:material_ui/material_ui.dart';
import '../models/family.dart';
import '../models/sibling.dart';
import '../services/app_store.dart';
import '../services/supabase_service.dart';
import '../widgets/feedback_widgets.dart';

class ScoreboardScreen extends StatelessWidget {
  final Family family;
  final AppStore appStore;

  const ScoreboardScreen({
    super.key,
    required this.family,
    required this.appStore,
  });

  void _showResetCountersBottomSheet(BuildContext context, Sibling currentUser) {
    HugasHaptics.medium();
    final pinController = TextEditingController();

    showModalBottomSheet(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.7),
      backgroundColor: HugasTheme.darkCard,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Reset Family Wash Counters?',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: HugasTheme.destructiveRed),
            ),
            const SizedBox(height: 12),
            const Text(
              'This will wipe all wash history and reset starting totals to 0 for all siblings. Enter your Family PIN code to confirm:',
              style: TextStyle(color: HugasTheme.textSecondary),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: pinController,
              keyboardType: TextInputType.number,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Family Security PIN',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel', style: TextStyle(color: HugasTheme.textSecondary)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: HugasTheme.destructiveRed,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () async {
                      final pin = pinController.text.trim();
                      Navigator.pop(ctx);
                      HugasHaptics.heavy();

                      try {
                        await SupabaseService.instance.client.rpc('reset_family_counters', params: {
                          'p_family_id': family.id,
                          'p_sibling_id': currentUser.id,
                          'p_pin': pin,
                        });
                        await appStore.refreshFromNetwork();
                        if (!context.mounted) return;
                        HudPill.show(context, '✓ Wash counters reset successfully!');
                      } catch (e) {
                        if (!context.mounted) return;
                        HudPill.show(context, 'Reset failed: Unauthorized or invalid PIN', isError: true);
                      }
                    },
                    child: const Text('Reset All'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final siblings = appStore.siblings;
    final washes = appStore.washes;
    final currentUser = appStore.currentUser;

    final confirmedWashes = washes.where((w) => w.status == 'confirmed').toList();

    Map<String, int> allTimeTotals = {};
    Map<String, int> weeklyTotals = {};
    final mondayStart = appStore.startOfWeek;

    for (var s in siblings) {
      allTimeTotals[s.id] = s.startingTotal;
      weeklyTotals[s.id] = 0;
    }

    for (var w in confirmedWashes) {
      allTimeTotals[w.washerId] = (allTimeTotals[w.washerId] ?? 0) + 1;
      if (w.loggedAt.toLocal().isAfter(mondayStart)) {
        weeklyTotals[w.washerId] = (weeklyTotals[w.washerId] ?? 0) + 1;
      }
    }

    final sortedSiblings = List<Sibling>.from(siblings);
    sortedSiblings.sort((a, b) => (allTimeTotals[b.id] ?? 0).compareTo(allTimeTotals[a.id] ?? 0));

    final isEldest = currentUser?.ageOrder == 1;

    return RefreshIndicator(
      onRefresh: () async {
        await appStore.refreshFromNetwork();
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Scoreboard - Total Washes', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: HugasTheme.textPrimary)),
              // Show Reset Counters button ONLY to the eldest sibling
              if (isEldest)
                OutlinedButton.icon(
                  onPressed: () => _showResetCountersBottomSheet(context, currentUser!),
                  icon: const Icon(Icons.refresh, color: HugasTheme.destructiveRed, size: 18),
                  label: const Text('Reset', style: TextStyle(color: HugasTheme.destructiveRed)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: HugasTheme.destructiveRed),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          sortedSiblings.isEmpty
              ? const Card(child: Padding(padding: EdgeInsets.all(16.0), child: Text('No siblings found.', style: TextStyle(color: HugasTheme.textSecondary))))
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
                      elevation: 2,
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: rank == 1 ? Colors.amber : HugasTheme.accentBlue.withValues(alpha: 0.2),
                          child: Text('$rank', style: TextStyle(fontWeight: FontWeight.bold, color: rank == 1 ? Colors.black : HugasTheme.accentBlue)),
                        ),
                        title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: HugasTheme.textPrimary)),
                        subtitle: Text('Weekly Washes: $weekly | Starting Total: ${s.startingTotal}', style: const TextStyle(color: HugasTheme.textSecondary)),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('$allTime', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: HugasTheme.accentBlue)),
                            const Text('All-Time', style: TextStyle(fontSize: 10, color: HugasTheme.textSecondary)),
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
