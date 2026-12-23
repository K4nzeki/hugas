import 'package:flutter/material.dart';
import 'services/supabase_service.dart';
import 'screens/setup_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const HugasApp());
}

class HugasApp extends StatelessWidget {
  const HugasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hugas Turn',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const SupabaseInitScreen(),
    );
  }
}

class SupabaseInitScreen extends StatefulWidget {
  const SupabaseInitScreen({super.key});

  @override
  State<SupabaseInitScreen> createState() => _SupabaseInitScreenState();
}

class _SupabaseInitScreenState extends State<SupabaseInitScreen> {
  final _urlController = TextEditingController(text: 'https://your-supabase-project.supabase.co');
  final _keyController = TextEditingController(text: 'your-supabase-anon-key');
  bool _isLoading = false;

  Future<void> _connect() async {
    setState(() => _isLoading = true);
    try {
      await SupabaseService.initialize(
        url: _urlController.text.trim(),
        anonKey: _keyController.text.trim(),
      );
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const SetupScreen()),
      );
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to initialize Supabase: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Connect Supabase - Hugas Turn'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.cloud_sync, size: 80, color: Colors.teal),
                const SizedBox(height: 16),
                const Text(
                  'Connect to Supabase',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Enter your Supabase Project URL and Anon Key to enable family sync and fairness rule enforcement.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _urlController,
                  decoration: const InputDecoration(
                    labelText: 'Supabase URL',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _keyController,
                  decoration: const InputDecoration(
                    labelText: 'Supabase Anon Key',
                    border: OutlineInputBorder(),
                  ),
                  obscureText: true,
                ),
                const SizedBox(height: 24),
                _isLoading
                    .toConditionalWidget(
                      onTrue: const CircularProgressIndicator(),
                      onFalse: ElevatedButton.icon(
                        onPressed: _connect,
                        icon: const Icon(Icons.arrow_forward),
                        label: const Text('Connect & Start'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(50),
                        ),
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

extension on bool {
  Widget toConditionalWidget({required Widget onTrue, required Widget onFalse}) {
    return this ? onTrue : onFalse;
  }
}
