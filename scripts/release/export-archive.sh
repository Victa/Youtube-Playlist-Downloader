#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 3 ]]; then
  echo "Usage: $0 <XCODEPROJ> <SCHEME> <ARCHIVE_PATH> [EXPORT_PATH]" >&2
  exit 1
fi

PROJECT_PATH="$1"
SCHEME="$2"
ARCHIVE_PATH="$3"
EXPORT_PATH="${4:-$(dirname "$ARCHIVE_PATH")/export}"
EXPORT_OPTIONS_PLIST="$(cd "$(dirname "$0")/../.." && pwd)/Config/ExportOptions.plist"

xcodebuild -project "$PROJECT_PATH" \
  -scheme "$SCHEME" \
  -configuration Release \
  -archivePath "$ARCHIVE_PATH" \
  archive

xcodebuild -exportArchive \
  -archivePath "$ARCHIVE_PATH" \
  -exportPath "$EXPORT_PATH" \
  -exportOptionsPlist "$EXPORT_OPTIONS_PLIST"

echo "Exported app to: $EXPORT_PATH"
