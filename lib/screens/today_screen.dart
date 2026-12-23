import 'package:material_ui/material_ui.dart';
import '../models/family.dart';
import '../models/sibling.dart';
import '../models/wash.dart';
import '../services/app_store.dart';
import '../widgets/feedback_widgets.dart';

class TodayScreen extends StatefulWidget {
  final Family family;
  final AppStore appStore;

  const TodayScreen({
    super.key,
    required this.family,
    required this.appStore,
  });

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  String? _lastSeenNotification;

  @override
  void initState() {
    super.initState();
    widget.appStore.addListener(_onStoreNotification);
  }

  @override
  void dispose() {
    widget.appStore.removeListener(_onStoreNotification);
    super.dispose();
  }

  void _onStoreNotification() {
    if (!mounted) return;
    final notif = widget.appStore.latestFamilyNotification;
    if (notif != null && notif != _lastSeenNotification) {
      _lastSeenNotification = notif;
      HudPill.show(context, notif);
    }
  }

  String _formatTime12Hour(DateTime dt) {
    final local = dt.toLocal();
    int hour = local.hour;
    String period = hour >= 12 ? 'PM' : 'AM';
    hour = hour % 12;
    if (hour == 0) hour = 12;
    String minute = local.minute.toString().padLeft(2, '0');
    return '$hour:$minute $period';
  }

  void _toggleAway(BuildContext context, Sibling currentUser) async {
    HugasHaptics.light();
    final newAway = !currentUser.isAway;
    final success = await widget.appStore.toggleAwayOptimistic(currentUser);
    if (!context.mounted) return;

    if (success) {
      HudPill.show(context, newAway ? '✓ Marked as Away' : '✓ Welcome back! Status Available');
    } else {
      HudPill.show(context, 'Failed to update away status', isError: true);
    }
  }

  void _logWash(BuildContext context, Sibling currentUser) async {
    HugasHaptics.medium();
    final success = await widget.appStore.logWashOptimistic(currentUser.id);
    if (!context.mounted) return;

    if (success) {
      HudPill.show(context, '✓ Wash logged! Awaiting confirmation');
    } else {
      HudPill.show(context, 'Failed to log wash', isError: true);
    }
  }

  void _confirmWash(BuildContext context, Wash wash, Sibling currentUser) async {
    HugasHaptics.medium();
    final success = await widget.appStore.confirmWashOptimistic(wash, currentUser.id);
    if (!context.mounted) return;

    if (success) {
      HudPill.show(context, '✓ Wash confirmed!');
    } else {
      HudPill.show(context, 'Failed to confirm wash', isError: true);
    }
  }

  void _showWhosNextBottomSheet(BuildContext context, Sibling currentUser) async {
    HugasHaptics.light();
    await widget.appStore.refreshFromNetwork();
    await widget.appStore.sendWhosNextNotification(currentUser, widget.appStore.nextSibling);

    if (!context.mounted) return;

    final next = widget.appStore.nextSibling;
    final awaySiblings = widget.appStore.siblings.where((s) => s.isAway).map((s) => s.name).toList();
    final isMe = next?.id == currentUser.id;

    showModalBottomSheet(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.7),
      backgroundColor: HugasTheme.darkCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.notifications_active, color: HugasTheme.accentBlue),
                const SizedBox(width: 8),
                Text(
                  isMe ? 'It\'s Your Turn!' : 'Who\'s Next Washer',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: HugasTheme.textPrimary),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              next == null
                  ? 'All siblings are currently marked as away!'
                  : isMe
                      ? 'You (${currentUser.name}) are next in line to wash the dishes!'
                      : '${next.name} is next in line to wash the dishes.',
              style: const TextStyle(fontSize: 16, color: HugasTheme.textPrimary),
            ),
            if (awaySiblings.isNotEmpty && next != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: HugasTheme.awayOrange.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: HugasTheme.awayOrange.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.flight_takeoff, color: HugasTheme.awayOrange, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Exemption Granted: ${awaySiblings.join(', ')} is currently Away, so turn passed to ${next.name}.',
                        style: const TextStyle(fontSize: 12, color: HugasTheme.awayOrange),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            isMe
                ? Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.pop(ctx);
                            HudPill.show(context, 'Reminder set: Please wash later!');
                          },
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            side: const BorderSide(color: HugasTheme.textSecondary),
                          ),
                          child: const Text('Wash Later', style: TextStyle(color: HugasTheme.textSecondary)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _logWash(context, currentUser);
                          },
                          icon: const Icon(Icons.check),
                          label: const Text('Wash Now'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: HugasTheme.accentBlue,
                            foregroundColor: Colors.black,
                            minimumSize: const Size.fromHeight(48),
                          ),
                        ),
                      ),
                    ],
                  )
                : ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: HugasTheme.accentBlue,
                      foregroundColor: Colors.black,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: const Text('Got It'),
                  ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = widget.appStore.currentUser;
    if (currentUser == null) return const SizedBox.shrink();

    final washes = widget.appStore.washes;
    final siblings = widget.appStore.siblings;
    final next = widget.appStore.nextSibling;

    final todayWashes = washes.where((w) {
      final now = DateTime.now().toLocal();
      final logLocal = w.loggedAt.toLocal();
      return logLocal.year == now.year &&
          logLocal.month == now.month &&
          logLocal.day == now.day;
    }).toList();

    final pendingWashes = washes.where((w) => w.status == 'pending').toList();

    return RefreshIndicator(
      onRefresh: () async {
        await widget.appStore.refreshFromNetwork();
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Greeting & Tap-to-Away Header Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: currentUser.isAway ? HugasTheme.awayOrange : HugasTheme.accentBlue,
                        child: Icon(Icons.person, color: currentUser.isAway ? Colors.white : Colors.black),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(currentUser.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: HugasTheme.textPrimary)),
                          Text(
                            currentUser.isAway ? 'Status: Away 🏖️' : 'Status: Available ✅',
                            style: TextStyle(color: currentUser.isAway ? HugasTheme.awayOrange : HugasTheme.accentBlue, fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _toggleAway(context, currentUser),
                    icon: Icon(currentUser.isAway ? Icons.check_circle : Icons.flight_takeoff, size: 18),
                    label: Text(currentUser.isAway ? 'I\'m Back' : 'I\'m Away'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: currentUser.isAway ? HugasTheme.confirmedGreen : HugasTheme.awayOrange,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Turn Queue Visualizer
          TurnQueueVisualizer(siblings: siblings, nextSibling: next),
          const SizedBox(height: 16),

          // Who's Next Check Button
          ElevatedButton.icon(
            onPressed: () => _showWhosNextBottomSheet(context, currentUser),
            icon: const Icon(Icons.notifications_active, color: Colors.black),
            label: const Text('Who\'s Next? (Check Turn)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: HugasTheme.accentBlue,
              foregroundColor: Colors.black,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 16),

          // Big Next Card
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: HugasTheme.darkCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: HugasTheme.accentBlue, width: 1.5),
              boxShadow: [
                BoxShadow(color: HugasTheme.accentBlue.withValues(alpha: 0.15), blurRadius: 12, offset: const Offset(0, 4)),
              ],
            ),
            child: Column(
              children: [
                const Text(
                  'WHO IS NEXT TO WASH',
                  style: TextStyle(color: HugasTheme.textSecondary, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                ),
                const SizedBox(height: 12),
                Text(
                  next?.name ?? 'No one available',
                  style: const TextStyle(color: HugasTheme.textPrimary, fontSize: 36, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Fewest confirmed washes / least recently washed',
                  style: TextStyle(color: HugasTheme.textSecondary, fontSize: 12),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: () => _logWash(context, currentUser),
                  icon: const Icon(Icons.check_circle, color: Colors.black),
                  label: Text('I Did The Wash (${currentUser.name})', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: HugasTheme.accentBlue,
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Pending Approvals Banner
          if (pendingWashes.isNotEmpty) ...[
            const Text('Pending Approvals (Needs Eldest Confirmation):', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: HugasTheme.awayOrange)),
            const SizedBox(height: 8),
            ...pendingWashes.map((pw) {
              final washer = siblings.firstWhere((s) => s.id == pw.washerId, orElse: () => Sibling(id: '', familyId: '', name: 'Unknown', ageOrder: 0, startingTotal: 0, isAway: false, createdAt: DateTime.now()));
              final eldestConfirmer = widget.appStore.getEldestConfirmer(pw.washerId);
              final isEldestConfirmer = eldestConfirmer != null && eldestConfirmer.id == currentUser.id;

              return Card(
                color: HugasTheme.darkCard,
                child: ListTile(
                  leading: const Icon(Icons.hourglass_top, color: HugasTheme.awayOrange),
                  title: Text('${washer.name} washed at ${_formatTime12Hour(pw.loggedAt)}', style: const TextStyle(color: HugasTheme.textPrimary)),
                  subtitle: Text(
                    isEldestConfirmer
                        ? 'You are the eldest available confirmer! Please confirm.'
                        : 'Waiting for eldest available confirmer (${eldestConfirmer?.name ?? "Eldest"})',
                    style: const TextStyle(color: HugasTheme.textSecondary, fontSize: 12),
                  ),
                  trailing: isEldestConfirmer
                      ? ElevatedButton(
                          onPressed: () => _confirmWash(context, pw, currentUser),
                          style: ElevatedButton.styleFrom(backgroundColor: HugasTheme.accentBlue, foregroundColor: Colors.black),
                          child: const Text('Confirm'),
                        )
                      : const Chip(label: Text('Awaiting Eldest'), backgroundColor: HugasTheme.awayOrange),
                ),
              );
            }),
            const SizedBox(height: 24),
          ],

          // Today's Washes
          const Text("Today's Washes:", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: HugasTheme.textPrimary)),
          const SizedBox(height: 8),
          todayWashes.isEmpty
              ? const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text('No washes logged today yet. Be the first!', style: TextStyle(color: HugasTheme.textSecondary)),
                  ),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: todayWashes.length,
                  itemBuilder: (context, index) {
                    final tw = todayWashes[index];
                    final washer = siblings.firstWhere((s) => s.id == tw.washerId, orElse: () => Sibling(id: '', familyId: '', name: 'Unknown', ageOrder: 0, startingTotal: 0, isAway: false, createdAt: DateTime.now()));
                    return Card(
                      child: ListTile(
                        leading: PopIcon(
                          icon: tw.status == 'confirmed' ? Icons.verified : Icons.pending,
                          color: tw.status == 'confirmed' ? HugasTheme.confirmedGreen : HugasTheme.awayOrange,
                        ),
                        title: Text(washer.name, style: const TextStyle(color: HugasTheme.textPrimary)),
                        subtitle: Text('Time: ${_formatTime12Hour(tw.loggedAt)} | Status: ${tw.status}', style: const TextStyle(color: HugasTheme.textSecondary)),
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }
}
