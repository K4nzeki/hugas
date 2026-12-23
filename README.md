# Hugas Turn

An Android app built with Flutter and Supabase that replaces dishwashing spreadsheets for siblings so they stop arguing about whose turn it is.

## Security & GitHub Safety

To prevent your Supabase API keys from being exposed when you push this repository to GitHub, this project uses Dart compile-time environment variables (`--dart-define`). No credentials are hardcoded in the codebase.

### Running and Building Securely

Pass your Supabase URL and Anon Key at compile time:

- **Run in Development**:
  ```bash
  flutter run --dart-define=SUPABASE_URL=https://your-project.supabase.co --dart-define=SUPABASE_ANON_KEY=your-anon-key
  ```

- **Build Release APK**:
  ```bash
  flutter build apk --release --dart-define=SUPABASE_URL=https://your-project.supabase.co --dart-define=SUPABASE_ANON_KEY=your-anon-key
  ```

If no `--dart-define` values are provided, the app presents a secure setup screen on first launch to connect.
