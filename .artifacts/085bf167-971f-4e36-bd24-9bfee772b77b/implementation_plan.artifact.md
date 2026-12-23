# Hugas Turn - Implementation Plan

Building the "Hugas Turn" Flutter & Supabase Android app one feature at a time.

## Proposed Changes

### Feature 1: Supabase Client Setup & Data Models
- Configure Supabase package (`supabase_flutter`) in `pubspec.yaml` and initialize in `main.dart`.
- Create data models for `Family`, `Sibling`, `Wash`, `Swap`, and `HistoryLog`.

### Feature 2: Setup & Family Join Screen
- Screen to enter family code or create a new family.
- Sibling profile setup: name, age order (eldest = 1), and starting total from old sheet.

### Feature 3: Today Screen & Wash Logging (Eldest Confirmation)
- "Next Sibling" calculation algorithm (fewest confirmed washes, tie-breaker: least recently washed).
- "Done" button to log a wash.
- Eldest available sibling confirmation workflow.

### Feature 4: Week View & Away Dates
- Monday to Sunday view showing who washed and when.
- Away status / away periods management.

### Feature 5: Scoreboard & History Screens
- Scoreboard: weekly and all-time total washes per sibling.
- History: audit trail of washes, swaps, and corrections.

### Feature 6: Notifications & Offline Sync
- Local notifications or Supabase Realtime alerts for "Next" / pending confirmation / reminder.
- Supabase offline persistence (`Localstorage` / sync).

### Feature 7: APK Build Instructions
- Step-by-step instructions to build a release APK for installation.

## Verification Plan
- Test each feature locally with Flutter driver/widget tests or instructions for manual testing on emulator/device.
