#!/usr/bin/env bash
set -e

echo "=========================================="
echo "Building Hugas Turn Release APK for Android"
echo "=========================================="

FLUTTER="/home/chachie/development/flutter/bin/flutter"

# Supabase Credentials (baked securely via dart-define)
SUPABASE_URL="https://qrxqawyjnuhrkywghfjn.supabase.co"
SUPABASE_ANON_KEY="eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InFyeHFhd3lqbnVocmt5d2doZmpuIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTc5ODc2NDIsImV4cCI6MjExMzU2MzY0Mn0.2wtB6dYkYPjPeUkwjlZT2GnE5yJeCaVtmlOnhLOGt1g"

echo "1. Fetching Flutter dependencies (including shared_preferences)..."
"$FLUTTER" pub get

echo "2. Building release APK with Supabase configuration & Internet permission..."
"$FLUTTER" build apk --release \
  --dart-define=SUPABASE_URL="$SUPABASE_URL" \
  --dart-define=SUPABASE_ANON_KEY="$SUPABASE_ANON_KEY"

echo "=========================================="
echo "Build Successful!"
echo "Your APK is located at:"
echo "build/app/outputs/flutter-apk/app-release.apk"
echo "=========================================="
