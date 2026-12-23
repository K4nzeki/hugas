import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/supabase_service.dart';
import 'main_screen.dart';
import '../main.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _familyCodeController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _startingTotalController = TextEditingController(text: '0');
  DateTime? _selectedBirthday;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _checkSavedFamilyCode();
  }

  Future<void> _checkSavedFamilyCode() async {
    final prefs = await SharedPreferences.getInstance();
    final savedCode = prefs.getString('saved_family_code');
    if (savedCode != null && savedCode.isNotEmpty) {
      _familyCodeController.text = savedCode;
    }
  }

  Future<void> _pickBirthday() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 15, now.month, now.day),
      firstDate: DateTime(1950),
      lastDate: now,
      helpText: 'Select Your Birthday (to determine eldest age order)',
    );
    if (picked != null) {
      setState(() => _selectedBirthday = picked);
    }
  }

  Future<void> _registerAndLaunch() async {
    final familyCode = _familyCodeController.text.trim();
    final firstName = _firstNameController.text.trim();
    final startingTotal = int.tryParse(_startingTotalController.text) ?? 0;

    if (familyCode.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your Family Code')),
      );
      return;
    }

    if (firstName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your First Name')),
      );
      return;
    }

    if (_selectedBirthday == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select your Birthday so we know who is eldest')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      // Find or create family
      var family = await SupabaseService.instance.getFamilyByCode(familyCode);
      family ??= await SupabaseService.instance.createFamily(familyCode);

      final validFamily = family; // Non-nullable local variable

      // Register sibling account (no password needed, age_order calculated by birthday)
      final registeredSibling = await SupabaseService.instance.registerSiblingAccount(
        familyId: validFamily.id,
        name: firstName,
        birthday: _selectedBirthday!,
        startingTotal: startingTotal,
      );

      // Save credentials permanently on this phone so user never logs in again
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('saved_family_code', familyCode);
      await prefs.setString('saved_family_id', validFamily.id);
      await prefs.setString('device_family_id', validFamily.id);
      await prefs.setString('device_sibling_id', registeredSibling.id);

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => MainScreen(family: validFamily),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Registration Error'),
          content: Text('Could not register account:\n$e'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const SupabaseInitScreen()),
                );
              },
              child: const Text('Update API Keys'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final birthdayString = _selectedBirthday != null
        ? '${_selectedBirthday!.month}/${_selectedBirthday!.day}/${_selectedBirthday!.year}'
        : 'Tap to Select Birthday';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hugas Turn - Register Account'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Update API Keys',
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const SupabaseInitScreen()),
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Center(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.cleaning_services, size: 80, color: Colors.teal),
                      const SizedBox(height: 16),
                      const Text(
                        'Sibling Registration',
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'No password needed! Enter your name and birthday so the app knows who is eldest.',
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
                      TextField(
                        controller: _firstNameController,
                        decoration: const InputDecoration(
                          labelText: 'First Name',
                          hintText: 'e.g. Alex',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: _pickBirthday,
                        icon: const Icon(Icons.cake, color: Colors.teal),
                        label: Text('Birthday: $birthdayString', style: const TextStyle(fontSize: 16, color: Colors.teal)),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(50),
                          side: const BorderSide(color: Colors.teal),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _startingTotalController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Starting Total (Old Sheet Washes)',
                          hintText: '0',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: _registerAndLaunch,
                        icon: const Icon(Icons.arrow_forward),
                        label: const Text('Register & Start Hugas Turn'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(50),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
