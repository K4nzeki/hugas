import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/supabase_service.dart';
import 'models/family.dart';
import 'screens/setup_screen.dart';
import 'screens/main_screen.dart';

// Default Fallback Supabase Credentials
const String kSupabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://qrxqawyjnuhrkywghfjn.supabase.co',
);
const String kSupabaseAnonKey = String.fromEnvironment(
  'SUPABASE_ANON_KEY',
  defaultValue: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InFyeHFhd3lqbnVocmt5d2doZmpuIiwicm9sZSI6InFub24iLCJpYXQiOjE3OTc5ODc2NDIsImV4cCI6MjExMzU2MzY0Mn0.2wtB6dYkYPjPeUkwjlZT2GnE5yJeCaVtmlOnhLOGt1g',
);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  Family? autoLoadedFamily;
  bool isConnected = false;

  try {
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString('supabase_url') ?? kSupabaseUrl;
    final savedKey = prefs.getString('supabase_anon_key') ?? kSupabaseAnonKey;

    if (savedUrl.isNotEmpty && savedKey.isNotEmpty) {
      await SupabaseService.initialize(url: savedUrl, anonKey: savedKey);
      isConnected = true;

      // Auto-load saved family if family ID exists
      final savedFamilyId = prefs.getString('saved_family_id');
      if (savedFamilyId != null && savedFamilyId.isNotEmpty) {
        final response = await SupabaseService.instance.client
            .from('families')
            .select()
            .eq('id', savedFamilyId)
            .maybeSingle();
        if (response != null) {
          autoLoadedFamily = Family.fromJson(response);
        }
      }
    }
  } catch (_) {}

  runApp(HugasApp(initialConnected: isConnected, autoLoadedFamily: autoLoadedFamily));
}

class HugasApp extends StatelessWidget {
  final bool initialConnected;
  final Family? autoLoadedFamily;

  const HugasApp({
    super.key,
    required this.initialConnected,
    this.autoLoadedFamily,
  });

  @override
  Widget build(BuildContext context) {
    Widget homeScreen;
    if (autoLoadedFamily != null) {
      homeScreen = MainScreen(family: autoLoadedFamily!);
    } else if (initialConnected) {
      homeScreen = const SetupScreen();
    } else {
      homeScreen = const SupabaseInitScreen();
    }

    return MaterialApp(
      title: 'Hugas Turn',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: homeScreen,
    );
  }
}

class SupabaseInitScreen extends StatefulWidget {
  const SupabaseInitScreen({super.key});

  @override
  State<SupabaseInitScreen> createState() => _SupabaseInitScreenState();
}

class _SupabaseInitScreenState extends State<SupabaseInitScreen> {
  final _urlController = TextEditingController(text: kSupabaseUrl);
  final _keyController = TextEditingController(text: kSupabaseAnonKey);
  bool _isLoading = false;

  Future<void> _connect() async {
    final url = _urlController.text.trim();
    final key = _keyController.text.trim();

    if (url.isEmpty || key.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter both Supabase URL and Anon Key')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await SupabaseService.initialize(url: url, anonKey: key);

      // Save valid credentials to local SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('supabase_url', url);
      await prefs.setString('supabase_anon_key', key);

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const SetupScreen()),
      );
    } catch (e) {
      if (!mounted) return;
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
                const Icon(Icons.cleaning_services, size: 80, color: Colors.teal),
                const SizedBox(height: 16),
                const Text(
                  'Hugas Turn - API Setup',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Double-check your Supabase project URL and Anon Key below:',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _urlController,
                  decoration: const InputDecoration(
                    labelText: 'Supabase Project URL',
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
                    ? const CircularProgressIndicator()
                    : ElevatedButton.icon(
                        onPressed: _connect,
                        icon: const Icon(Icons.arrow_forward),
                        label: const Text('Start Hugas Turn'),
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
