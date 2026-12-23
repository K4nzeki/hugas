import 'package:material_ui/material_ui.dart';
import '../models/family.dart';
import '../models/sibling.dart';
import '../models/wash.dart';
import '../services/supabase_service.dart';

class TodayScreen extends StatefulWidget {
  final Family family;
  final Sibling currentUser;
  final List<Sibling> siblings;
  final VoidCallback onRefreshNeeded;

  const TodayScreen({
    super.key,
    required this.family,
    required this.currentUser,
    required this.siblings,
    required this.onRefreshNeeded,
  });

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  bool _isLoading = true;
  List<Wash> _washes = [];
  Sibling? _nextSibling;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didUpdateWidget(covariant TodayScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentUser.id != widget.currentUser.id) {
      _loadData();
    }
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final washes = await SupabaseService.instance.getWashes(widget.family.id);
      final next = await SupabaseService.instance.computeNextSibling(widget.family.id);

      if (!mounted) return;
      setState(() {
        _washes = washes;
        _nextSibling = next;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error loading data: $e')));
    }
  }

  String _formatTime12Hour(DateTime dt) {
    int hour = dt.hour;
    String period = hour >= 12 ? 'PM' : 'AM';
    hour = hour % 12;
    if (hour == 0) hour = 12;
    String minute = dt.minute.toString().padLeft(2, '0');
    return '$hour:$minute $period';
  }

  Future<void> _toggleAway() async {
    try {
      final newAwayStatus = !widget.currentUser.isAway;
      await SupabaseService.instance.updateAwayStatus(widget.currentUser.id, newAwayStatus);
      widget.onRefreshNeeded();
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(newAwayStatus ? 'You are marked as Away.' : 'Welcome back! Away status lifted.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error updating away status: $e')));
    }
  }

  Future<void> _checkWhosNext() async {
    await _loadData();
    if (!mounted) return;

    final next = _nextSibling;
    final awaySiblings = widget.siblings.where((s) => s.isAway).map((s) => s.name).toList();

    if (next == null) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('🔔 Who\'s Next?'),
          content: const Text('All siblings are currently marked as away!'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
          ],
        ),
      );
      return;
    }

    final isMe = next.id == widget.currentUser.id;

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(isMe ? '🔔 It\'s Your Turn!' : '🔔 Who\'s Next Washer'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isMe
                  ? 'You (${widget.currentUser.name}) are next in line to wash the dishes!'
                  : '${next.name} is next in line to wash the dishes.',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            if (awaySiblings.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(8)),
                child: Row(
                  children: [
                    const Icon(Icons.flight_takeoff, color: Colors.orange, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Exemption Granted: ${awaySiblings.join(', ')} is currently Away, so the turn passed to ${next.name}.',
                        style: TextStyle(fontSize: 12, color: Colors.orange.shade900),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: isMe
            ? [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Reminder set: Please wash the dishes later!')),
                    );
                  },
                  child: const Text('Wash Later', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.check),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
                  onPressed: () {
                    Navigator.pop(context);
                    _logWash();
                  },
                  label: const Text('Wash Now'),
                ),
              ]
            : [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Got It'),
                ),
              ],
      ),
    );
  }

  Future<void> _logWash() async {
    try {
      if (widget.currentUser.isAway) {
        await SupabaseService.instance.updateAwayStatus(widget.currentUser.id, false);
      }

      await SupabaseService.instance.logWash(
        familyId: widget.family.id,
        washerId: widget.currentUser.id,
        loggedAt: DateTime.now(),
      );
      await _loadData();
      widget.onRefreshNeeded();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Wash logged by ${widget.currentUser.name}! Waiting for eldest confirmer approval.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error logging wash: $e')));
    }
  }

  Future<void> _confirmWash(Wash wash) async {
    final eldestConfirmer = SupabaseService.instance.getEldestConfirmer(widget.siblings, wash.washerId);
    if (eldestConfirmer == null || eldestConfirmer.id != widget.currentUser.id) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Fairness Rule: Only the eldest available sibling (${eldestConfirmer?.name ?? "Eldest"}) can confirm this wash!')),
      );
      return;
    }

    try {
      await SupabaseService.instance.updateAwayStatus(wash.washerId, false);

      await SupabaseService.instance.confirmWash(
        washId: wash.id,
        confirmerId: widget.currentUser.id,
      );
      await _loadData();
      widget.onRefreshNeeded();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wash confirmed successfully! Away status automatically lifted for washer.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error confirming wash: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final todayWashes = _washes.where((w) {
      final now = DateTime.now();
      return w.loggedAt.year == now.year &&
          w.loggedAt.month == now.month &&
          w.loggedAt.day == now.day;
    }).toList();

    final pendingWashes = _washes.where((w) => w.status == 'pending').toList();

    return RefreshIndicator(
      onRefresh: () async {
        await _loadData();
        widget.onRefreshNeeded();
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Greeting & Tap-to-Away Button
          Card(
            color: widget.currentUser.isAway ? Colors.orange.shade100 : Colors.teal.shade50,
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: widget.currentUser.isAway ? Colors.orange : Colors.teal,
                        child: const Icon(Icons.person, color: Colors.white),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.currentUser.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          Text(widget.currentUser.isAway ? 'Status: Away 🏖️' : 'Status: Available ✅', style: TextStyle(color: widget.currentUser.isAway ? Colors.orange.shade800 : Colors.teal.shade800)),
                        ],
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    onPressed: _toggleAway,
                    icon: Icon(widget.currentUser.isAway ? Icons.check_circle : Icons.flight_takeoff, size: 18),
                    label: Text(widget.currentUser.isAway ? 'I\'m Back' : 'I\'m Away'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: widget.currentUser.isAway ? Colors.green : Colors.orange,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Who's Next Action Banner Button
          ElevatedButton.icon(
            onPressed: _checkWhosNext,
            icon: const Icon(Icons.notifications_active, color: Colors.white),
            label: const Text('Who\'s Next? (Check Turn)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber.shade800,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
          const SizedBox(height: 16),

          // Big Next Card
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Colors.teal, Colors.cyan]),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(color: Colors.teal.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 5)),
              ],
            ),
            child: Column(
              children: [
                const Text(
                  'WHO IS NEXT TO WASH',
                  style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                ),
                const SizedBox(height: 12),
                Text(
                  _nextSibling?.name ?? 'No one available',
                  style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Fewest confirmed washes / least recently washed',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: _logWash,
                  icon: const Icon(Icons.check_circle, color: Colors.teal),
                  label: Text('I Did The Wash (${widget.currentUser.name})', style: const TextStyle(color: Colors.teal, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Pending Approvals Banner (Only Eldest Confirmer sees the confirm button)
          if (pendingWashes.isNotEmpty) ...[
            const Text('Pending Approvals (Needs Eldest Confirmation):', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.orange)),
            const SizedBox(height: 8),
            ...pendingWashes.map((pw) {
              final washer = widget.siblings.firstWhere((s) => s.id == pw.washerId, orElse: () => Sibling(id: '', familyId: '', name: 'Unknown', ageOrder: 0, startingTotal: 0, isAway: false, createdAt: DateTime.now()));
              final eldestConfirmer = SupabaseService.instance.getEldestConfirmer(widget.siblings, pw.washerId);
              final isEldestConfirmer = eldestConfirmer != null && eldestConfirmer.id == widget.currentUser.id;

              return Card(
                color: Colors.orange.shade50,
                child: ListTile(
                  leading: const Icon(Icons.hourglass_top, color: Colors.orange),
                  title: Text('${washer.name} washed at ${_formatTime12Hour(pw.loggedAt)}'),
                  subtitle: Text(isEldestConfirmer
                      ? 'You are the eldest available confirmer! Please confirm.'
                      : 'Waiting for eldest available confirmer (${eldestConfirmer?.name ?? "Eldest"})'),
                  trailing: isEldestConfirmer
                      ? ElevatedButton(
                          onPressed: () => _confirmWash(pw),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
                          child: const Text('Confirm'),
                        )
                      : const Chip(label: Text('Awaiting Eldest'), backgroundColor: Colors.orangeAccent),
                ),
              );
            }),
            const SizedBox(height: 24),
          ],

          // Today's Washes
          const Text("Today's Washes:", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          todayWashes.isEmpty
              ? const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text('No washes logged today yet. Be the first!'),
                  ),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: todayWashes.length,
                  itemBuilder: (context, index) {
                    final tw = todayWashes[index];
                    final washer = widget.siblings.firstWhere((s) => s.id == tw.washerId, orElse: () => Sibling(id: '', familyId: '', name: 'Unknown', ageOrder: 0, startingTotal: 0, isAway: false, createdAt: DateTime.now()));
                    return Card(
                      child: ListTile(
                        leading: Icon(tw.status == 'confirmed' ? Icons.verified : Icons.pending, color: tw.status == 'confirmed' ? Colors.green : Colors.orange),
                        title: Text(washer.name),
                        subtitle: Text('Time: ${_formatTime12Hour(tw.loggedAt)} | Status: ${tw.status}'),
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }
}
