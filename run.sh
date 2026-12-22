#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
if ! command -v flutter >/dev/null 2>&1; then
  echo "Flutter is required. Install Flutter and add it to PATH." >&2
  exit 1
fi

flutter pub get
exec flutter run "$@"
