import 'package:material_ui/material_ui.dart';
import '../models/family.dart';
import '../models/sibling.dart';
import '../services/app_store.dart';
import '../services/supabase_service.dart';
import '../widgets/feedback_widgets.dart';

class SettingsScreen extends StatefulWidget {
  final Family family;
  final Sibling currentUser;
  final List<Sibling> siblings;
  final AppStore appStore;

  const SettingsScreen({
    super.key,
    required this.family,
    required this.currentUser,
    required this.siblings,
    required this.appStore,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late List<Sibling> _siblings;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _siblings = List.from(widget.siblings);

    // Enforce Eldest-only rule
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.currentUser.ageOrder != 1) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => AlertDialog(
            title: const Text('🔒 Access Restricted'),
            content: Text('Sorry ${widget.currentUser.name}, only the eldest sibling (Age Order #1) can access family settings and perform edits or CRUD operations!'),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: HugasTheme.accentBlue, foregroundColor: Colors.black),
                onPressed: () {
                  Navigator.pop(context); // close dialog
                  Navigator.pop(context); // return to main screen
                },
                child: const Text('Go Back'),
              ),
            ],
          ),
        );
      }
    });
  }

  Future<void> _addOrEditSiblingDialog({Sibling? siblingToEdit}) async {
    HugasHaptics.light();
    final nameController = TextEditingController(text: siblingToEdit?.name ?? '');
    final ageController = TextEditingController(text: (siblingToEdit?.ageOrder ?? (_siblings.length + 1)).toString());
    final startingController = TextEditingController(text: (siblingToEdit?.startingTotal ?? 0).toString());

    await showModalBottomSheet(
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
            Text(
              siblingToEdit == null ? 'Add New Sibling' : 'Edit Sibling',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: HugasTheme.textPrimary),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Sibling Name', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ageController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Age Order (1 = Eldest)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: startingController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Starting Total (Old Sheet)', border: OutlineInputBorder()),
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
                    style: ElevatedButton.styleFrom(backgroundColor: HugasTheme.accentBlue, foregroundColor: Colors.black),
                    onPressed: () async {
                      final name = nameController.text.trim();
                      final ageOrder = int.tryParse(ageController.text) ?? 1;
                      final startingTotal = int.tryParse(startingController.text) ?? 0;

                      if (name.isEmpty) return;

                      Navigator.pop(ctx);
                      setState(() => _isLoading = true);

                      try {
                        if (siblingToEdit == null) {
                          await SupabaseService.instance.createSibling(
                            familyId: widget.family.id,
                            name: name,
                            ageOrder: ageOrder,
                            startingTotal: startingTotal,
                          );
                        } else {
                          await SupabaseService.instance.client
                              .from('siblings')
                              .update({
                                'name': name,
                                'age_order': ageOrder,
                                'starting_total': startingTotal,
                              })
                              .eq('id', siblingToEdit.id);
                        }

                        await widget.appStore.refreshFromNetwork();
                        if (!mounted) return;
                        setState(() {
                          _siblings = widget.appStore.siblings;
                          _isLoading = false;
                        });
                        HudPill.show(context, '✓ Sibling saved successfully!');
                      } catch (e) {
                        if (!mounted) return;
                        setState(() => _isLoading = false);
                        HudPill.show(context, 'Error saving sibling: $e', isError: true);
                      }
                    },
                    child: const Text('Save'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteSiblingWithUndo(Sibling sibling) async {
    HugasHaptics.heavy();
    bool undoTriggered = false;

    // Remove locally first
    setState(() {
      _siblings.removeWhere((s) => s.id == sibling.id);
    });

    ScaffoldMessenger.of(context).clearSnackBars();
    final snackBarController = ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Deleted ${sibling.name}'),
        action: SnackBarAction(
          label: 'UNDO',
          textColor: HugasTheme.accentBlue,
          onPressed: () {
            undoTriggered = true;
            setState(() {
              _siblings.add(sibling);
            });
            HudPill.show(context, 'Restored ${sibling.name}');
          },
        ),
        duration: const Duration(seconds: 4),
      ),
    );

    await snackBarController.closed;

    if (!undoTriggered) {
      try {
        await SupabaseService.instance.client.from('siblings').delete().eq('id', sibling.id);
        await widget.appStore.refreshFromNetwork();
      } catch (e) {
        if (!mounted) return;
        HudPill.show(context, 'Error deleting sibling: $e', isError: true);
        await widget.appStore.refreshFromNetwork();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.currentUser.ageOrder != 1) {
      return Scaffold(
        appBar: AppBar(title: const Text('Family Settings')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              '🔒 Access Restricted.\nOnly the eldest sibling can access settings.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, color: HugasTheme.textSecondary, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Family Settings (Eldest Only)'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Manage Siblings:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: HugasTheme.textPrimary)),
                    ElevatedButton.icon(
                      onPressed: () => _addOrEditSiblingDialog(),
                      icon: const Icon(Icons.add),
                      label: const Text('Add Sibling'),
                      style: ElevatedButton.styleFrom(backgroundColor: HugasTheme.accentBlue, foregroundColor: Colors.black),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text('Swipe left to delete a sibling with Undo option.', style: TextStyle(color: HugasTheme.textSecondary, fontSize: 12)),
                const SizedBox(height: 12),
                ..._siblings.map((s) => Dismissible(
                      key: Key(s.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        decoration: BoxDecoration(
                          color: HugasTheme.destructiveRed,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      onDismissed: (_) => _deleteSiblingWithUndo(s),
                      child: Card(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: s.ageOrder == 1 ? Colors.amber : HugasTheme.accentBlue.withValues(alpha: 0.2),
                            child: Text('${s.ageOrder}', style: TextStyle(fontWeight: FontWeight.bold, color: s.ageOrder == 1 ? Colors.black : HugasTheme.accentBlue)),
                          ),
                          title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.bold, color: HugasTheme.textPrimary)),
                          subtitle: Text('Starting Total: ${s.startingTotal} | ${s.ageOrder == 1 ? "Eldest" : "Sibling"}', style: const TextStyle(color: HugasTheme.textSecondary)),
                          trailing: IconButton(
                            icon: const Icon(Icons.edit, color: HugasTheme.accentBlue),
                            onPressed: () => _addOrEditSiblingDialog(siblingToEdit: s),
                          ),
                        ),
                      ),
                    )),
              ],
            ),
    );
  }
}
