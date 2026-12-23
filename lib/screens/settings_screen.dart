import 'package:material_ui/material_ui.dart';
import '../models/family.dart';
import '../models/sibling.dart';
import '../services/supabase_service.dart';

class SettingsScreen extends StatefulWidget {
  final Family family;
  final Sibling currentUser;
  final List<Sibling> siblings;
  final VoidCallback onDataChanged;

  const SettingsScreen({
    super.key,
    required this.family,
    required this.currentUser,
    required this.siblings,
    required this.onDataChanged,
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
                style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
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
    final nameController = TextEditingController(text: siblingToEdit?.name ?? '');
    final ageController = TextEditingController(text: (siblingToEdit?.ageOrder ?? (_siblings.length + 1)).toString());
    final startingController = TextEditingController(text: (siblingToEdit?.startingTotal ?? 0).toString());

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(siblingToEdit == null ? 'Add New Sibling' : 'Edit Sibling'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Sibling Name'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: ageController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Age Order (1 = Eldest)'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: startingController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Starting Total (Old Sheet)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
            onPressed: () async {
              final name = nameController.text.trim();
              final ageOrder = int.tryParse(ageController.text) ?? 1;
              final startingTotal = int.tryParse(startingController.text) ?? 0;

              if (name.isEmpty) return;

              Navigator.pop(context);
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
                  // Update sibling in Supabase
                  await SupabaseService.instance.client
                      .from('siblings')
                      .update({
                        'name': name,
                        'age_order': ageOrder,
                        'starting_total': startingTotal,
                      })
                      .eq('id', siblingToEdit.id);
                }

                final updated = await SupabaseService.instance.getSiblings(widget.family.id);
                if (!mounted) return;
                setState(() {
                  _siblings = updated;
                  _isLoading = false;
                });
                widget.onDataChanged();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Sibling saved successfully!')),
                );
              } catch (e) {
                if (!mounted) return;
                setState(() => _isLoading = false);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error saving sibling: $e')),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteSibling(Sibling sibling) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Sibling?'),
        content: Text('Are you sure you want to delete ${sibling.name}? This will remove them from the family turn rotation.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() => _isLoading = true);
      try {
        await SupabaseService.instance.client.from('siblings').delete().eq('id', sibling.id);
        final updated = await SupabaseService.instance.getSiblings(widget.family.id);
        if (!mounted) return;
        setState(() {
          _siblings = updated;
          _isLoading = false;
        });
        widget.onDataChanged();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sibling deleted.')),
        );
      } catch (e) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting sibling: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.currentUser.ageOrder != 1) {
      return Scaffold(
        appBar: AppBar(title: const Text('Family Settings'), backgroundColor: Colors.teal, foregroundColor: Colors.white),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              '🔒 Access Restricted.\nOnly the eldest sibling can access settings.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, color: Colors.grey, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Family Settings (Eldest Only)'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Manage Siblings (CRUD):', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ElevatedButton.icon(
                      onPressed: () => _addOrEditSiblingDialog(),
                      icon: const Icon(Icons.add),
                      label: const Text('Add Sibling'),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ..._siblings.map((s) => Card(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: s.ageOrder == 1 ? Colors.amber : Colors.teal.shade100,
                          child: Text('${s.ageOrder}', style: TextStyle(fontWeight: FontWeight.bold, color: s.ageOrder == 1 ? Colors.white : Colors.teal.shade900)),
                        ),
                        title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('Starting Total: ${s.startingTotal} | ${s.ageOrder == 1 ? "Eldest" : "Sibling"}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.blue),
                              onPressed: () => _addOrEditSiblingDialog(siblingToEdit: s),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _deleteSibling(s),
                            ),
                          ],
                        ),
                      ),
                    )),
              ],
            ),
    );
  }
}
