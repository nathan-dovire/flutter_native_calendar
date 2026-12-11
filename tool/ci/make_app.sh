#!/usr/bin/env bash
# Creates a fresh app with the current Flutter, so each Flutter line is tested
# with its own template defaults (Gradle, AGP, Kotlin, Podfile), as a user
# would get them.
set -euo pipefail

plugin_dir="$(cd "$(dirname "$0")/../.." && pwd)"
app_dir="${1:?usage: make_app.sh <app_dir>}"

flutter create --platforms=android,ios --org com.dovireinfotech.ci "$app_dir"
cd "$app_dir"
flutter pub add "flutter_native_calendar:{\"path\":\"$plugin_dir\"}" \
  'dev:integration_test:{"sdk":"flutter"}'
cp "$plugin_dir/tool/ci/smoke_main.dart" lib/main.dart
mkdir -p integration_test
cp "$plugin_dir/tool/ci/smoke_test.dart" integration_test/smoke_test.dart
rm -rf test
