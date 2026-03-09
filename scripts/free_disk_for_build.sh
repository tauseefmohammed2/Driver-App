#!/usr/bin/env bash
# Frees disk space so Android/Flutter build can complete.
# Run from project root: bash tracking_app/scripts/free_disk_for_build.sh

set -e
echo "=== Freeing disk space for build ==="

# 1. Stop Gradle daemons (releases locks and frees in-memory use)
echo "Stopping Gradle daemons..."
cd "$(dirname "$0")/.." && cd ../..
if [ -f tracking_app/android/gradlew ]; then
  (cd tracking_app/android && ./gradlew --stop 2>/dev/null) || true
fi
pkill -f "GradleDaemon" 2>/dev/null || true
sleep 2

# 2. Clear Gradle caches (safe; will re-download on next build)
GRADLE_HOME="${HOME}/.gradle"
if [ -d "$GRADLE_HOME/caches" ]; then
  echo "Removing Gradle caches (~2GB)..."
  rm -rf "$GRADLE_HOME/caches"
fi
if [ -d "$GRADLE_HOME/daemon" ]; then
  echo "Cleaning Gradle daemon logs..."
  rm -rf "$GRADLE_HOME/daemon"
fi

# 3. Flutter clean and project build dirs (removes .gradle to fix "Operation timed out" on last-build.bin)
echo "Running flutter clean..."
cd tracking_app && flutter clean
rm -rf android/.gradle android/build android/app/build .dart_tool/build 2>/dev/null || true
cd ..

echo "Done. Re-run the app (e.g. flutter run) and ensure you have at least 5–10 GB free for a full build."
df -h /System/Volumes/Data 2>/dev/null || df -h .
