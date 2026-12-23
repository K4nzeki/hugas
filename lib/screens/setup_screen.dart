import 'package:flutter/material.dart';
import '../models/family.dart';
import '../models/sibling.dart';
import '../services/supabase_service.dart';
import 'main_screen.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _familyCodeController = TextEditingController();
  bool _isLoading = false;
  Family? _selectedFamily;
  List<SiblingSetupItem> _siblingItems = [
    SiblingSetupItem('Sibling A', 1, 0),
    SiblingSetupItem('Sibling B', 2, 0),
    SiblingSetupItem('Sibling C', 3, 0),
  ];

  Future<void> _findOrCreateFamily() async {
    final code = _familyCodeController.text.trim();
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a family code')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      var family = await SupabaseService.instance.getFamilyByCode(code);
      family ??= await SupabaseService.instance.createFamily(code);

      final existingSiblings = await SupabaseService.instance.getSiblings(family.id);

      setState(() {
        _selectedFamily = family;
        if (existingSiblings.isNotEmpty) {
          _siblingItems = existingSiblings
              .map((s) => SiblingSetupItem(s.name, s.ageOrder, s.startingTotal, id: s.id))
              .toList();
        }
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _saveAndEnter() async {
    if (_selectedFamily == null) return;

    setState(() => _isLoading = true);
    try {
      // Save siblings if not already saved
      final existing = await SupabaseService.instance.getSiblings(_selectedFamily!.id);
      if (existing.isEmpty) {
        for (var item in _siblingItems) {
          await SupabaseService.instance.createSibling(
            familyId: _selectedFamily!.id,
            name: item.name,
            ageOrder: item.ageOrder,
            startingTotal: item.startingTotal,
          );
        }
      }

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => MainScreen(family: _selectedFamily!),
        ),
      );
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving setup: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hugas Turn - Family Setup'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _selectedFamily == null
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.cleaning_services, size: 80, color: Colors.teal),
                      const SizedBox(height: 16),
                      const Text(
                        'Welcome to Hugas Turn!',
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Enter your shared family code to join or create your family group.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 24),
                      TextField(
                        controller: _familyCodeController,
                        decoration: const InputDecoration(
                          labelText: 'Family Code (e.g. smith_family)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _findOrCreateFamily,
                        icon: const Icon(Icons.login),
                        label: const Text('Continue'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(50),
                        ),
                      ),
                    ],
                  )
                : ListView(
                    children: [
                      Text(
                        'Family: ${_selectedFamily!.familyCode}',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.teal),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Configure Siblings, Age Order (1 = Eldest), and Starting Totals from old sheet:',
                        style: TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 16),
                      ..._siblingItems.asMap().entries.map((entry) {
                        final index = entry.key;
                        final item = entry.value;
                        return Card(
                          margin: const EdgeInsets.symmetric(vertical: 8),
                          child: Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: Column(
                              children: [
                                TextField(
                                  controller: TextEditingController(text: item.name),
                                  onChanged: (val) => item.name = val,
                                  decoration: InputDecoration(labelText: 'Sibling ${index + 1} Name'),
                                ),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: TextEditingController(text: item.ageOrder.toString()),
                                        keyboardType: TextInputType.number,
                                        onChanged: (val) => item.ageOrder = int.tryParse(val) ?? 1,
                                        decoration: const InputDecoration(labelText: 'Age Order (1=Eldest)'),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: TextField(
                                        controller: TextEditingController(text: item.startingTotal.toString()),
                                        keyboardType: TextInputType.number,
                                        onChanged: (val) => item.startingTotal = int.tryParse(val) ?? 0,
                                        decoration: const InputDecoration(labelText: 'Starting Total (Old Sheet)'),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () {
                          setState(() {
                            _siblingItems.add(SiblingSetupItem('Sibling ${_siblingItems.length + 1}', _siblingItems.length + 1, 0));
                          });
                        },
                        icon: const Icon(Icons.add),
                        label: const Text('Add Another Sibling'),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: _saveAndEnter,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(50),
                        ),
                        child: const Text('Save & Open Hugas Turn'),
                      ),
                    ],
                  ),
      ),
    );
  }
}

class SiblingSetupItem {
  String name;
  int ageOrder;
  int startingTotal;
  String? id;

  SiblingSetupItem(this.name, this.ageOrder, this.startingTotal, {this.id});
}
