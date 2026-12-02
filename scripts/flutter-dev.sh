#!/usr/bin/env bash
set -euo pipefail

project_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd -- "$project_root"

# Chrome profiles and compiler outputs can exhaust a small RAM-backed /tmp.
export TMPDIR="$project_root/.dart_tool/flutter_tmp"
mkdir -p -- "$TMPDIR"

exec flutter run --dart-define=APP_ENV=development "$@"
