#!/usr/bin/env bash
set -euo pipefail

swift test

if command -v swiftformat >/dev/null 2>&1; then
  swiftformat --lint Sources Tests
fi

if command -v swiftlint >/dev/null 2>&1; then
  swiftlint --strict
fi
