#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 /path/to/App.zip" >&2
  exit 1
fi

ARCHIVE_PATH="$1"

: "${NOTARYTOOL_PROFILE:?Set NOTARYTOOL_PROFILE (keychain profile for notarytool)}"

xcrun notarytool submit "$ARCHIVE_PATH" --keychain-profile "$NOTARYTOOL_PROFILE" --wait
xcrun stapler staple "$ARCHIVE_PATH"

echo "Notarization + staple complete for: $ARCHIVE_PATH"
