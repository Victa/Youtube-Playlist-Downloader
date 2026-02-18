#!/usr/bin/env bash
set -euo pipefail

swift test --parallel

if command -v swiftformat >/dev/null 2>&1; then
  swiftformat --lint Sources Tests
elif [[ "${CI:-}" == "true" ]]; then
  echo "swiftformat is required in CI" >&2
  exit 1
fi

if command -v swiftlint >/dev/null 2>&1; then
  swiftlint --strict
elif [[ "${CI:-}" == "true" ]]; then
  echo "swiftlint is required in CI" >&2
  exit 1
fi
